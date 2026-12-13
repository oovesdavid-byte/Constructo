from flask import Blueprint, request, jsonify, g
from models import db, Employee, WorkLog
from .auth import _auth_required
from datetime import datetime

employees_bp = Blueprint("employees", __name__)

@employees_bp.get("/<int:firm_id>")
@_auth_required
def list_employees(firm_id):
    emps = Employee.query.filter_by(firm_id=firm_id).all()
    out = []
    for e in emps:
        d = e.to_dict()
        total = db.session.query(db.func.count(db.func.distinct(WorkLog.work_date))).filter(
            WorkLog.employee_id == e.id
        ).scalar()
        d["total_days_worked"] = total
        out.append(d)
    return jsonify(out)

@employees_bp.post("/<int:firm_id>")
@_auth_required
def add_employee(firm_id):
    d = request.get_json()
    e = Employee(
        firm_id=firm_id,
        first_name=d["first_name"],
        surname=d["surname"],
        date_of_birth=datetime.strptime(d["date_of_birth"], "%Y-%m-%d").date(),
        username=d["username"],
        salary_type=d.get("salary_type","daily"),
        salary_amount=d.get("salary_amount", 0),
        email=d.get("email"),
        phone=d.get("phone"),
        status="active",
    )
    e.set_password(d.get("password", "temp123"))
    db.session.add(e)
    db.session.commit()
    return jsonify(e.to_dict()), 201

@employees_bp.put("/<int:eid>")
@_auth_required
def update_employee(eid):
    e = Employee.query.get_or_404(eid)
    d = request.get_json()
    for k in ("first_name","surname","salary_type","salary_amount","email","phone","status"):
        if k in d:
            setattr(e, k, d[k])
    db.session.commit()
    return jsonify(e.to_dict())

@employees_bp.delete("/<int:eid>")
@_auth_required
def remove_employee(eid):
    e = Employee.query.get_or_404(eid)
    db.session.delete(e)
    db.session.commit()
    return jsonify(ok=True)

@employees_bp.post("/<int:eid>/worklog")
@_auth_required
def add_worklog(eid):
    d = request.get_json()
    wl = WorkLog(
        employee_id=eid,
        site_id=d.get("site_id"),
        work_date=datetime.strptime(d["work_date"], "%Y-%m-%d").date(),
        hours_worked=d.get("hours_worked", 8.0),
        notes=d.get("notes"),
    )
    db.session.add(wl)
    db.session.commit()
    return jsonify(id=wl.id), 201

@employees_bp.get("/<int:eid>/worklog")
@_auth_required
def get_worklog(eid):
    start = request.args.get("from", "1900-01-01")
    end   = request.args.get("to",   "2099-12-31")
    days = db.session.query(db.func.count(db.func.distinct(WorkLog.work_date))).filter(
        WorkLog.employee_id==eid,
        WorkLog.work_date>=datetime.strptime(start,"%Y-%m-%d").date(),
        WorkLog.work_date<=datetime.strptime(end,"%Y-%m-%d").date(),
    ).scalar()
    logs = WorkLog.query.filter(
        WorkLog.employee_id==eid,
        WorkLog.work_date>=datetime.strptime(start,"%Y-%m-%d").date(),
        WorkLog.work_date<=datetime.strptime(end,"%Y-%m-%d").date(),
    ).all()
    return jsonify(days_worked=days,
                   logs=[{"date":w.work_date.isoformat(),
                          "hours":float(w.hours_worked),
                          "site_id":w.site_id,"notes":w.notes} for w in logs])
