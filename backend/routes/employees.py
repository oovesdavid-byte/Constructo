import secrets

from flask import Blueprint, request, jsonify, g

from models import db, Employee, Firm, WorkLog, Site
from ._util import json_body, text, choice, parse_date, number, password
from .auth import _auth_required

employees_bp = Blueprint("employees", __name__)

SALARY_TYPES = ("daily", "weekly", "monthly")
STATUSES = ("approved", "active", "inactive")   # 'pending'/'rejected' are managed through the Inbox


@employees_bp.get("/<int:firm_id>")
@_auth_required
def list_employees(firm_id):
    emps = Employee.query.filter_by(firm_id=firm_id).order_by(Employee.surname, Employee.first_name).all()
    # one grouped query instead of one query per employee
    days = dict(
        db.session.query(WorkLog.employee_id, db.func.count(db.func.distinct(WorkLog.work_date)))
        .join(Employee, Employee.id == WorkLog.employee_id)
        .filter(Employee.firm_id == firm_id)
        .group_by(WorkLog.employee_id).all()
    )
    out = []
    for e in emps:
        d = e.to_dict()
        d["total_days_worked"] = days.get(e.id, 0)
        out.append(d)
    return jsonify(out)


@employees_bp.post("/<int:firm_id>")
@_auth_required
def add_employee(firm_id):
    d = json_body()
    username = text(d, "username", max_len=100)
    if Employee.query.filter_by(username=username).first():
        return jsonify(error="Username already taken"), 409
    if Firm.query.filter_by(username=username).first():
        return jsonify(error="Username already taken"), 409

    salary_type = choice(d.get("salary_type", "daily"), SALARY_TYPES, "salary_type")
    generated = None
    if d.get("password"):
        pw = password(d)
    else:                       # no hard-coded default password: make a random one and show it once
        generated = pw = secrets.token_urlsafe(9)
    e = Employee(
        firm_id=firm_id,
        first_name=text(d, "first_name", max_len=100),
        surname=text(d, "surname", max_len=100),
        date_of_birth=parse_date(text(d, "date_of_birth", max_len=10), "date_of_birth"),
        username=username,
        salary_type=salary_type,
        salary_amount=number(d.get("salary_amount", 0), "salary_amount", lo=0, hi=10_000_000),
        email=text(d, "email", required=False),
        phone=text(d, "phone", required=False, max_len=50),
        status="active",
    )
    e.set_password(pw)
    db.session.add(e)
    db.session.commit()
    out = e.to_dict()
    if generated:
        out["temporary_password"] = generated
    return jsonify(out), 201


@employees_bp.put("/<int:eid>")
@_auth_required
def update_employee(eid):
    e = db.session.get(Employee, eid)          # ownership already verified by _auth_required
    d = json_body()
    if "first_name" in d:
        e.first_name = text(d, "first_name", max_len=100)
    if "surname" in d:
        e.surname = text(d, "surname", max_len=100)
    if "salary_type" in d:
        e.salary_type = choice(d["salary_type"], SALARY_TYPES, "salary_type")
    if "salary_amount" in d:
        e.salary_amount = number(d["salary_amount"], "salary_amount", lo=0, hi=10_000_000)
    if "email" in d:
        e.email = text(d, "email", required=False)
    if "phone" in d:
        e.phone = text(d, "phone", required=False, max_len=50)
    if "status" in d:
        e.status = choice(d["status"], STATUSES, "status")
    db.session.commit()
    return jsonify(e.to_dict())


@employees_bp.delete("/<int:eid>")
@_auth_required
def remove_employee(eid):
    db.session.delete(db.session.get(Employee, eid))
    db.session.commit()
    return jsonify(ok=True)


@employees_bp.post("/<int:eid>/worklog")
@_auth_required
def add_worklog(eid):
    d = json_body()
    site_id = d.get("site_id")
    if site_id is not None:
        site = db.session.get(Site, site_id)
        if site is None or site.firm_id != g.firm_id:
            return jsonify(error="Site not found"), 404
    wl = WorkLog(
        employee_id=eid,
        site_id=site_id,
        work_date=parse_date(d.get("work_date"), "work_date"),
        hours_worked=number(d.get("hours_worked", 8.0), "hours_worked", lo=0, hi=24),
        notes=text(d, "notes", required=False, max_len=5000),
    )
    db.session.add(wl)
    db.session.commit()
    return jsonify(id=wl.id), 201


@employees_bp.get("/<int:eid>/worklog")
@_auth_required
def get_worklog(eid):
    start = parse_date(request.args.get("from", "1900-01-01"), "from")
    end = parse_date(request.args.get("to", "2099-12-31"), "to")
    q = WorkLog.query.filter(WorkLog.employee_id == eid,
                             WorkLog.work_date >= start, WorkLog.work_date <= end)
    logs = q.order_by(WorkLog.work_date).all()
    return jsonify(days_worked=len({w.work_date for w in logs}),
                   logs=[{"date": w.work_date.isoformat(),
                          "hours": float(w.hours_worked),
                          "site_id": w.site_id, "notes": w.notes} for w in logs])
