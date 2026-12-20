from flask import Blueprint, jsonify, g

from models import db, Site, SiteEmployee, Employee, utcnow
from ._util import json_body, text, choice, parse_date
from .auth import _auth_required

sites_bp = Blueprint("sites", __name__)

SITE_STATUSES = ("planned", "active", "completed", "on_hold")


def _opt_date(d, key):
    return parse_date(d[key], key) if d.get(key) else None


def _check_dates(start, end):
    if start and end and end < start:
        raise ValueError("end_date must not be before start_date")


@sites_bp.get("/<int:firm_id>")
@_auth_required
def list_sites(firm_id):
    sites = Site.query.filter_by(firm_id=firm_id).order_by(Site.id).all()
    assigned = {}
    rows = (db.session.query(SiteEmployee.site_id, SiteEmployee.employee_id)
            .join(Site, Site.id == SiteEmployee.site_id)
            .filter(Site.firm_id == firm_id, SiteEmployee.removed_at.is_(None)).all())
    for site_id, emp_id in rows:                 # one query for all sites
        assigned.setdefault(site_id, []).append(emp_id)
    out = []
    for s in sites:
        d = s.to_dict()
        d["employees"] = assigned.get(s.id, [])
        out.append(d)
    return jsonify(out)


@sites_bp.post("/<int:firm_id>")
@_auth_required
def add_site(firm_id):
    d = json_body()
    start, end = _opt_date(d, "start_date"), _opt_date(d, "end_date")
    _check_dates(start, end)
    s = Site(
        firm_id=firm_id, name=text(d, "name"), location=text(d, "location", max_len=500),
        partners=text(d, "partners", required=False, max_len=5000, default=""),
        status=choice(d.get("status", "planned"), SITE_STATUSES, "status"),
        start_date=start, end_date=end,
        description=text(d, "description", required=False, max_len=10000),
    )
    db.session.add(s)
    db.session.commit()
    return jsonify(s.to_dict()), 201


@sites_bp.put("/<int:sid>")
@_auth_required
def update_site(sid):
    s = db.session.get(Site, sid)
    d = json_body()
    start = _opt_date(d, "start_date") if "start_date" in d else s.start_date
    end = _opt_date(d, "end_date") if "end_date" in d else s.end_date
    _check_dates(start, end)
    s.start_date, s.end_date = start, end
    if "name" in d:
        s.name = text(d, "name")
    if "location" in d:
        s.location = text(d, "location", max_len=500)
    if "partners" in d:
        s.partners = text(d, "partners", required=False, max_len=5000, default="")
    if "description" in d:
        s.description = text(d, "description", required=False, max_len=10000)
    if "status" in d:
        s.status = choice(d["status"], SITE_STATUSES, "status")
    db.session.commit()
    return jsonify(s.to_dict())


@sites_bp.delete("/<int:sid>")
@_auth_required
def delete_site(sid):
    db.session.delete(db.session.get(Site, sid))
    db.session.commit()
    return jsonify(ok=True)


@sites_bp.post("/<int:sid>/employees")
@_auth_required
def assign_emp(sid):
    d = json_body()
    emp_id = d.get("employee_id")
    Employee.query.filter_by(id=emp_id, firm_id=g.firm_id).first_or_404()
    if SiteEmployee.query.filter_by(site_id=sid, employee_id=emp_id, removed_at=None).first():
        return jsonify(error="Employee is already assigned to this site"), 409
    se = SiteEmployee(site_id=sid, employee_id=emp_id,
                      role=text(d, "role", required=False, max_len=100, default="Worker"))
    db.session.add(se)
    db.session.commit()
    return jsonify(id=se.id), 201


@sites_bp.delete("/<int:sid>/employees/<int:eid>")
@_auth_required
def remove_emp(sid, eid):
    for se in SiteEmployee.query.filter_by(site_id=sid, employee_id=eid, removed_at=None).all():
        se.removed_at = utcnow()
    db.session.commit()
    return jsonify(ok=True)
