"""Small request-validation helpers shared by all route modules.

Every helper raises ValueError with a readable message; app.py turns that into
a clean `400 {"error": "..."}` JSON reply.
"""
from datetime import date, datetime
from decimal import Decimal, InvalidOperation

from flask import request

MIN_PASSWORD = 8
MAX_PASSWORD_BYTES = 72


def json_body() -> dict:
    d = request.get_json(silent=True)
    if not isinstance(d, dict):
        raise ValueError("Request body must be a JSON object")
    return d


def text(d: dict, key: str, required: bool = True, max_len: int = 255, default=None):
    v = d.get(key)
    if v is None or (isinstance(v, str) and not v.strip()):
        if required:
            raise ValueError(f"Missing field: {key}")
        return default
    if not isinstance(v, str):
        raise ValueError(f"{key} must be text")
    v = v.strip()
    if len(v) > max_len:
        raise ValueError(f"{key} is too long (max {max_len} characters)")
    return v


def choice(value, allowed, name: str):
    if value not in allowed:
        raise ValueError(f"{name} must be one of: {', '.join(allowed)}")
    return value


def parse_date(value, name: str = "date") -> date:
    try:
        return datetime.strptime(str(value), "%Y-%m-%d").date()
    except ValueError:
        raise ValueError(f"{name} must be a date in YYYY-MM-DD format")


def number(value, name: str, lo=None, hi=None) -> Decimal:
    if isinstance(value, bool):
        raise ValueError(f"{name} must be a number")
    try:
        n = Decimal(str(value))
    except InvalidOperation:
        raise ValueError(f"{name} must be a number")
    if not n.is_finite():
        raise ValueError(f"{name} must be a number")
    if lo is not None and n < lo:
        raise ValueError(f"{name} must be at least {lo}")
    if hi is not None and n > hi:
        raise ValueError(f"{name} must be at most {hi}")
    return n


def password(d: dict, key: str = "password") -> str:
    pw = d.get(key)
    if not isinstance(pw, str) or not pw:
        raise ValueError(f"Missing field: {key}")
    if len(pw) < MIN_PASSWORD:
        raise ValueError(f"Password must be at least {MIN_PASSWORD} characters")
    if len(pw.encode()) > MAX_PASSWORD_BYTES:
        raise ValueError(f"Password is too long (max {MAX_PASSWORD_BYTES} bytes)")
    return pw
