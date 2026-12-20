from flask import Blueprint, jsonify

from models import db, Firm, FirmSetting, Policy
from ._util import json_body, text, choice, number
from .auth import _auth_required

firms_bp = Blueprint("firms", __name__)

POLICY_CATEGORIES = ("safety", "employment", "privacy", "general")


@firms_bp.get("/")
@_auth_required
def list_firms():
    firms = Firm.query.filter_by(is_active=True).order_by(Firm.name).all()
    return jsonify([{"id": f.id, "name": f.name, "cui_cif": f.cui_cif,
                     "email": f.email, "phone": f.phone, "address": f.address}
                    for f in firms])


@firms_bp.get("/<int:fid>")
@_auth_required
def get_firm(fid):
    return jsonify(db.session.get(Firm, fid).to_dict())


@firms_bp.put("/<int:fid>")
@_auth_required
def update_firm(fid):
    f = db.session.get(Firm, fid)
    d = json_body()
    if "name" in d:
        f.name = text(d, "name")
    for k, n in (("email", 255), ("phone", 50), ("address", 2000)):
        if k in d:
            setattr(f, k, text(d, k, required=False, max_len=n))
    db.session.commit()
    return jsonify(f.to_dict())


def _settings_for(fid):
    s = FirmSetting.query.filter_by(firm_id=fid).first()
    if not s:
        s = FirmSetting(firm_id=fid)
        db.session.add(s)
        db.session.commit()
    return s


@firms_bp.get("/<int:fid>/settings")
@_auth_required
def get_settings(fid):
    return jsonify(_settings_for(fid).to_dict())


@firms_bp.put("/<int:fid>/settings")
@_auth_required
def update_settings(fid):
    s = _settings_for(fid)
    d = json_body()
    if "tax_rate" in d:
        s.tax_rate = number(d["tax_rate"], "tax_rate", lo=0, hi=100)
    if "social_security_rate" in d:
        s.social_security_rate = number(d["social_security_rate"], "social_security_rate", lo=0, hi=100)
    if "currency" in d:
        cur = text(d, "currency", max_len=3).upper()
        if len(cur) != 3 or not cur.isalpha():
            raise ValueError("currency must be a 3-letter code such as EUR or RON")
        s.currency = cur
    if "working_hours_per_day" in d:
        s.working_hours_per_day = number(d["working_hours_per_day"], "working_hours_per_day", lo=1, hi=24)
    if "overtime_rate" in d:
        s.overtime_rate = number(d["overtime_rate"], "overtime_rate", lo=1, hi=10)
    if "theme" in d:
        s.theme = text(d, "theme", max_len=20)
    if "notifications_enabled" in d:
        if not isinstance(d["notifications_enabled"], bool):
            raise ValueError("notifications_enabled must be true or false")
        s.notifications_enabled = d["notifications_enabled"]
    if "data_retention_days" in d:
        s.data_retention_days = int(number(d["data_retention_days"], "data_retention_days", lo=1, hi=36500))
    db.session.commit()
    return jsonify(s.to_dict())


@firms_bp.get("/<int:fid>/policies")
@_auth_required
def list_policies(fid):
    return jsonify([p.to_dict() for p in Policy.query.filter_by(firm_id=fid).order_by(Policy.id).all()])


@firms_bp.post("/<int:fid>/policies")
@_auth_required
def add_policy(fid):
    d = json_body()
    p = Policy(firm_id=fid,
               title=text(d, "title"),
               body=text(d, "body", max_len=20000),
               category=choice(d.get("category", "general"), POLICY_CATEGORIES, "category"))
    db.session.add(p)
    db.session.commit()
    return jsonify(p.to_dict()), 201


@firms_bp.delete("/<int:fid>/policies/<int:pid>")
@_auth_required
def del_policy(fid, pid):
    db.session.delete(db.session.get(Policy, pid))
    db.session.commit()
    return jsonify(ok=True)
