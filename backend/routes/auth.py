from functools import wraps

from flask import Blueprint, request, jsonify, g, current_app
from itsdangerous import URLSafeTimedSerializer, BadData

from models import db, Firm, Employee, Site, Policy, Message, SalarySummary
from ._util import json_body, text, parse_date, password

auth_bp = Blueprint("auth", __name__)

TOKEN_MAX_AGE = 60 * 60 * 12  # 12 hours


def _signer():
    return URLSafeTimedSerializer(current_app.config["SECRET_KEY"], salt="auth")


def _make_token(obj):
    role = "firm" if isinstance(obj, Firm) else "employee"
    return _signer().dumps({"id": obj.id, "role": role})


# URL parameter -> (model, column that must equal the logged-in firm's id)
OWNED = {"eid": (Employee, "firm_id"), "sid": (Site, "firm_id"), "pid": (Policy, "firm_id"),
         "mid": (Message, "receiver_firm_id"), "sum_id": (SalarySummary, "firm_id")}


def _auth_required(fn):
    """Requires a valid firm token and checks that every id in the URL belongs to that firm."""
    @wraps(fn)
    def wrapper(*args, **kwargs):
        token = request.headers.get("Authorization", "").removeprefix("Bearer ").strip()
        try:
            data = _signer().loads(token, max_age=TOKEN_MAX_AGE)
        except BadData:
            return jsonify(error="Unauthorized"), 401
        if not isinstance(data, dict) or data.get("role") != "firm":
            return jsonify(error="Only firm accounts can do this"), 403
        # the firm must still exist and be active (deleted/disabled firms lose access at once)
        firm = db.session.get(Firm, data.get("id"))
        if firm is None or not firm.is_active:
            return jsonify(error="Unauthorized"), 401
        g.firm_id = firm.id
        for key, value in kwargs.items():
            if key in ("firm_id", "fid") and value != g.firm_id:
                return jsonify(error="Forbidden"), 403
            if key in OWNED:
                model, column = OWNED[key]
                row = db.session.get(model, value)
                if row is None or getattr(row, column) != g.firm_id:
                    return jsonify(error="Not found"), 404
        return fn(*args, **kwargs)
    return wrapper


def _username_taken(username: str) -> bool:
    # firms and employees log in through the same form, so names must be unique across both
    return (Firm.query.filter_by(username=username).first() is not None
            or Employee.query.filter_by(username=username).first() is not None)


@auth_bp.post("/register/firm")
def register_firm():
    d = json_body()
    name = text(d, "name")
    founded = parse_date(text(d, "date_of_founding", max_len=10), "date_of_founding")
    cui_cif = text(d, "cui_cif", max_len=50)
    username = text(d, "username", max_len=100)
    pw = password(d)
    if Firm.query.filter_by(cui_cif=cui_cif).first():
        return jsonify(error="CUI/CIF already registered"), 409
    if _username_taken(username):
        return jsonify(error="Username already taken"), 409
    firm = Firm(
        name=name, date_of_founding=founded, cui_cif=cui_cif, username=username,
        email=text(d, "email", required=False),
        phone=text(d, "phone", required=False, max_len=50),
        address=text(d, "address", required=False, max_len=2000),
    )
    firm.set_password(pw)
    db.session.add(firm)
    db.session.commit()
    return jsonify(role="firm", token=_make_token(firm), **firm.to_dict()), 201


@auth_bp.post("/register/employee")
def register_employee():
    d = json_body()
    first = text(d, "first_name", max_len=100)
    surname = text(d, "surname", max_len=100)
    dob = parse_date(text(d, "date_of_birth", max_len=10), "date_of_birth")
    firm_name = text(d, "firm_name")
    username = text(d, "username", max_len=100)
    pw = password(d)
    firm = Firm.query.filter_by(name=firm_name, is_active=True).first()
    if not firm:
        return jsonify(error="Firm not found"), 404
    if _username_taken(username):
        return jsonify(error="Username already taken"), 409
    emp = Employee(
        first_name=first, surname=surname, date_of_birth=dob, firm_id=firm.id,
        username=username,
        email=text(d, "email", required=False),
        phone=text(d, "phone", required=False, max_len=50),
        status="pending",
    )
    emp.set_password(pw)
    db.session.add(emp)
    db.session.commit()
    return jsonify(id=emp.id, status="pending",
                   message="Registration submitted. Awaiting firm approval."), 201


@auth_bp.post("/login")
def login():
    d = json_body()
    username = d.get("username")
    pw = d.get("password")
    if not isinstance(username, str) or not isinstance(pw, str) or not username or not pw:
        return jsonify(error="Invalid credentials"), 401
    firm = Firm.query.filter_by(username=username).first()
    if firm and firm.check_password(pw):
        if not firm.is_active:
            return jsonify(error="This firm account is disabled."), 403
        return jsonify(role="firm", token=_make_token(firm), **firm.to_dict())
    emp = Employee.query.filter_by(username=username).first()
    if emp and emp.check_password(pw):
        if emp.status == "pending":
            return jsonify(error="Account pending approval by firm."), 403
        if emp.status not in ("approved", "active"):
            return jsonify(error="This account is not active. Contact your firm."), 403
        firm_name = emp.firm.name if emp.firm else None
        return jsonify(role="employee", token=_make_token(emp), **emp.to_dict(),
                       firm_name=firm_name)
    return jsonify(error="Invalid credentials"), 401
