from flask import Blueprint, request, jsonify, g
from models import db, Message
from .auth import _auth_required

messages_bp = Blueprint("messages", __name__)

@messages_bp.get("/<int:firm_id>/inbox")
@_auth_required
def inbox(firm_id):
    msgs = Message.query.filter_by(receiver_firm_id=firm_id)\
           .order_by(Message.created_at.desc()).all()
    return jsonify([m.to_dict() for m in msgs])

@messages_bp.post("/")
@_auth_required
def send():
    d = request.get_json()
    m = Message(sender_firm_id=g.firm_id,
                receiver_firm_id=d["receiver_firm_id"],
                subject=d["subject"], body=d["body"])
    db.session.add(m)
    db.session.commit()
    return jsonify(m.to_dict()), 201

@messages_bp.put("/<int:mid>/read")
@_auth_required
def mark_read(mid):
    m = Message.query.get_or_404(mid)
    m.is_read = True
    db.session.commit()
    return jsonify(ok=True)
