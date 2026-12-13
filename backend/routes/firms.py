from flask import Blueprint, request, jsonify, g
from models import db, Firm, FirmSetting, Policy
from .auth import _auth_required

firms_bp = Blueprint("firms", __name__)

@firms_bp.get("/")
@_auth_required
def list_firms():
    firms = Firm.query.filter_by(is_active=True).all()
    return jsonify([{"id":f.id,"name":f.name,"cui_cif":f.cui_cif,
                     "email":f.email,"phone":f.phone,"address":f.address}
                   for f in firms])

@firms_bp.get("/<int:fid>")
@_auth_required
def get_firm(fid):
    f = Firm.query.get_or_404(fid)
    return jsonify(f.to_dict())

@firms_bp.put("/<int:fid>")
@_auth_required
def update_firm(fid):
    f = Firm.query.get_or_404(fid)
    d = request.get_json()
    for k in ("name","email","phone","address"):
        if k in d:
            setattr(f, k, d[k])
    db.session.commit()
    return jsonify(f.to_dict())

@firms_bp.get("/<int:fid>/settings")
@_auth_required
def get_settings(fid):
    s = FirmSetting.query.filter_by(firm_id=fid).first()
    if not s:
        s = FirmSetting(firm_id=fid)
        db.session.add(s)
        db.session.commit()
    return jsonify(s.to_dict())

@firms_bp.put("/<int:fid>/settings")
@_auth_required
def update_settings(fid):
    s = FirmSetting.query.filter_by(firm_id=fid).first()
    if not s:
        s = FirmSetting(firm_id=fid)
        db.session.add(s)
    d = request.get_json()
    for k in ("tax_rate","social_security_rate","currency","working_hours_per_day",
              "overtime_rate","theme","notifications_enabled","data_retention_days"):
        if k in d:
            setattr(s, k, d[k])
    db.session.commit()
    return jsonify(s.to_dict())

@firms_bp.get("/<int:fid>/policies")
@_auth_required
def list_policies(fid):
    return jsonify([p.to_dict() for p in Policy.query.filter_by(firm_id=fid).all()])

@firms_bp.post("/<int:fid>/policies")
@_auth_required
def add_policy(fid):
    d = request.get_json()
    p = Policy(firm_id=fid, title=d["title"], body=d["body"],
               category=d.get("category","general"))
    db.session.add(p)
    db.session.commit()
    return jsonify(p.to_dict()), 201

@firms_bp.delete("/<int:fid>/policies/<int:pid>")
@_auth_required
def del_policy(fid, pid):
    p = Policy.query.get_or_404(pid)
    db.session.delete(p)
    db.session.commit()
    return jsonify(ok=True)
