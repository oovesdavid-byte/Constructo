from flask import Blueprint, jsonify, g

from models import db, Firm, Message
from ._util import json_body, text
from .auth import _auth_required

messages_bp = Blueprint("messages", __name__)


@messages_bp.get("/<int:firm_id>/inbox")
@_auth_required
def inbox(firm_id):
    msgs = (Message.query.filter_by(receiver_firm_id=firm_id)
            .order_by(Message.created_at.desc(), Message.id.desc()).all())
    return jsonify([m.to_dict() for m in msgs])


@messages_bp.post("/")
@_auth_required
def send():
    d = json_body()
    receiver_id = d.get("receiver_firm_id")
    if not isinstance(receiver_id, int) or isinstance(receiver_id, bool):
        raise ValueError("receiver_firm_id must be a number")
    if receiver_id == g.firm_id:
        return jsonify(error="You cannot send a message to your own firm"), 400
    receiver = db.session.get(Firm, receiver_id)
    if receiver is None or not receiver.is_active:
        return jsonify(error="Receiving firm not found"), 404
    m = Message(sender_firm_id=g.firm_id, receiver_firm_id=receiver_id,
                subject=text(d, "subject"), body=text(d, "body", max_len=20000))
    db.session.add(m)
    db.session.commit()
    return jsonify(m.to_dict()), 201


@messages_bp.put("/<int:mid>/read")
@_auth_required
def mark_read(mid):
    m = db.session.get(Message, mid)
    m.is_read = True
    db.session.commit()
    return jsonify(ok=True)
