from functools import wraps
from datetime import datetime
from flask import Blueprint, request, jsonify, g, current_app
from itsdangerous import URLSafeTimedSerializer, BadData
from models import db, Firm, Employee, Site, Policy, Message, SalarySummary

auth_bp = Blueprint("auth", __name__)

def _signer():
    return URLSafeTimedSerializer(current_app.config["SECRET_KEY"], salt="auth")

def _make_token(obj):
    role = "firm" if isinstance(obj, Firm) else "employee"
    return _signer().dumps({"id": obj.id, "role": role})

OWNED = {"eid": (Employee, "firm_id"), "sid": (Site, "firm_id"), "pid": (Policy, "firm_id"),
         "mid": (Message, "receiver_firm_id"), "sum_id": (SalarySummary, "firm_id")}

def _auth_required(fn):
    @wraps(fn)
    def wrapper(*args, **kwargs):
        token = request.headers.get("Authorization", "").removeprefix("Bearer ")
        try:
            data = _signer().loads(token, max_age=60 * 60 * 12)
        except BadData:
            return jsonify(error="Unauthorized"), 401
        if data["role"] != "firm":
            return jsonify(error="Only firm accounts can do this"), 403
        g.firm_id = data["id"]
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

@auth_bp.post("/register/firm")
def register_firm():
    d = request.get_json()
    for k in ("name","date_of_founding","cui_cif","username","password"):
        if k not in d:
            return jsonify(error=f"Missing field: {k}"), 400
    if Firm.query.filter_by(cui_cif=d["cui_cif"]).first():
        return jsonify(error="CUI/CIF already registered"), 409
    if Firm.query.filter_by(username=d["username"]).first():
        return jsonify(error="Username already taken"), 409
    firm = Firm(
        name=d["name"],
        date_of_founding=datetime.strptime(d["date_of_founding"], "%Y-%m-%d").date(),
        cui_cif=d["cui_cif"],
        username=d["username"],
        email=d.get("email"),
        phone=d.get("phone"),
        address=d.get("address"),
    )
    firm.set_password(d["password"])
    db.session.add(firm)
    db.session.commit()
    return jsonify(role="firm", token=_make_token(firm), **firm.to_dict()), 201

@auth_bp.post("/register/employee")
def register_employee():
    d = request.get_json()
    for k in ("first_name","surname","date_of_birth","firm_name","username","password"):
        if k not in d:
            return jsonify(error=f"Missing field: {k}"), 400
    firm = Firm.query.filter_by(name=d["firm_name"]).first()
    if not firm:
        return jsonify(error="Firm not found"), 404
    if Employee.query.filter_by(username=d["username"]).first():
        return jsonify(error="Username already taken"), 409
    emp = Employee(
        first_name=d["first_name"],
        surname=d["surname"],
        date_of_birth=datetime.strptime(d["date_of_birth"], "%Y-%m-%d").date(),
        firm_id=firm.id,
        username=d["username"],
        email=d.get("email"),
        phone=d.get("phone"),
        status="pending",
    )
    emp.set_password(d["password"])
    db.session.add(emp)
    db.session.commit()
    return jsonify(id=emp.id, status="pending",
                   message="Registration submitted. Awaiting firm approval."), 201

@auth_bp.post("/login")
def login():
    d = request.get_json()
    username = d.get("username", "")
    password = d.get("password", "")
    firm = Firm.query.filter_by(username=username).first()
    if firm and firm.check_password(password):
        return jsonify(role="firm", token=_make_token(firm), **firm.to_dict())
    emp = Employee.query.filter_by(username=username).first()
    if emp and emp.check_password(password):
        if emp.status == "pending":
            return jsonify(error="Account pending approval by firm."), 403
        firm_name = emp.firm.name if emp.firm else None
        return jsonify(role="employee", token=_make_token(emp), **emp.to_dict(),
                       firm_name=firm_name)
    return jsonify(error="Invalid credentials"), 401
