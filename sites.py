from flask import Blueprint, request, jsonify, g
from models import db, Site, SiteEmployee, Employee
from .auth import _auth_required
from datetime import datetime

sites_bp = Blueprint("sites", __name__)

@sites_bp.get("/<int:firm_id>")
@_auth_required
def list_sites(firm_id):
    sites = Site.query.filter_by(firm_id=firm_id).all()
    out = []
    for s in sites:
        d = s.to_dict()
        emp_ids = [se.employee_id for se in s.employees_rel.filter_by(removed_at=None).all()]
        d["employees"] = emp_ids
        out.append(d)
    return jsonify(out)

@sites_bp.post("/<int:firm_id>")
@_auth_required
def add_site(firm_id):
    d = request.get_json()
    s = Site(
        firm_id=firm_id, name=d["name"], location=d["location"],
        partners=d.get("partners",""), status=d.get("status","planned"),
        start_date=datetime.strptime(d["start_date"],"%Y-%m-%d").date() if d.get("start_date") else None,
        end_date=datetime.strptime(d["end_date"],"%Y-%m-%d").date() if d.get("end_date") else None,
        description=d.get("description"),
    )
    db.session.add(s)
    db.session.commit()
    return jsonify(s.to_dict()), 201

@sites_bp.put("/<int:sid>")
@_auth_required
def update_site(sid):
    s = Site.query.get_or_404(sid)
    d = request.get_json()
    for k in ("start_date","end_date"):
        if k in d:
            setattr(s, k, datetime.strptime(d[k], "%Y-%m-%d").date() if d[k] else None)
    for k in ("name","location","partners","status","description"):
        if k in d:
            setattr(s, k, d[k])
    db.session.commit()
    return jsonify(s.to_dict())

@sites_bp.delete("/<int:sid>")
@_auth_required
def delete_site(sid):
    s = Site.query.get_or_404(sid)
    db.session.delete(s)
    db.session.commit()
    return jsonify(ok=True)

@sites_bp.post("/<int:sid>/employees")
@_auth_required
def assign_emp(sid):
    d = request.get_json()
    Employee.query.filter_by(id=d["employee_id"], firm_id=g.firm_id).first_or_404()
    se = SiteEmployee(site_id=sid, employee_id=d["employee_id"],
                      role=d.get("role","Worker"))
    db.session.add(se)
    db.session.commit()
    return jsonify(id=se.id), 201

@sites_bp.delete("/<int:sid>/employees/<int:eid>")
@_auth_required
def remove_emp(sid, eid):
    se = SiteEmployee.query.filter_by(site_id=sid, employee_id=eid).first()
    if se:
        se.removed_at = datetime.utcnow()
        db.session.commit()
    return jsonify(ok=True)
