from flask import Blueprint, jsonify

from models import db, Employee
from .auth import _auth_required

inbox_bp = Blueprint("inbox", __name__)


@inbox_bp.get("/<int:firm_id>/pending")
@_auth_required
def pending(firm_id):
    emps = Employee.query.filter_by(firm_id=firm_id, status="pending").order_by(Employee.created_at).all()
    return jsonify([e.to_dict() for e in emps])


def _decide(eid, new_status):
    e = db.session.get(Employee, eid)
    if e.status != "pending":      # only requests that are still waiting can be decided
        return jsonify(error=f"Employee is already {e.status}"), 409
    e.status = new_status
    db.session.commit()
    return jsonify(ok=True, status=new_status)


@inbox_bp.put("/<int:eid>/approve")
@_auth_required
def approve(eid):
    return _decide(eid, "active")


@inbox_bp.put("/<int:eid>/reject")
@_auth_required
def reject(eid):
    return _decide(eid, "rejected")
