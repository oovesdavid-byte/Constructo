from flask import Blueprint, request, jsonify, g
from models import db, Employee
from .auth import _auth_required

inbox_bp = Blueprint("inbox", __name__)

@inbox_bp.get("/<int:firm_id>/pending")
@_auth_required
def pending(firm_id):
    emps = Employee.query.filter_by(firm_id=firm_id, status="pending").all()
    return jsonify([e.to_dict() for e in emps])

@inbox_bp.put("/<int:eid>/approve")
@_auth_required
def approve(eid):
    e = Employee.query.get_or_404(eid)
    e.status = "active"
    db.session.commit()
    return jsonify(ok=True, status="active")

@inbox_bp.put("/<int:eid>/reject")
@_auth_required
def reject(eid):
    e = Employee.query.get_or_404(eid)
    e.status = "rejected"
    db.session.commit()
    return jsonify(ok=True, status="rejected")
