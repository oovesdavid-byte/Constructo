from flask_sqlalchemy import SQLAlchemy
from datetime import datetime, timezone
import bcrypt

db = SQLAlchemy()

MAX_PASSWORD_BYTES = 72   # bcrypt silently ignores (or, in bcrypt>=5, rejects) anything longer


def utcnow():
    """Naive UTC timestamp (utcnow() is deprecated)."""
    return datetime.now(timezone.utc).replace(tzinfo=None)


def _hash_password(pw):
    raw = (pw or "").encode()
    if len(raw) > MAX_PASSWORD_BYTES:
        raise ValueError(f"Password is too long (max {MAX_PASSWORD_BYTES} bytes)")
    return bcrypt.hashpw(raw, bcrypt.gensalt(rounds=12)).decode()


def _check_password(pw, hashed):
    raw = (pw or "").encode()
    if len(raw) > MAX_PASSWORD_BYTES or not hashed:
        return False
    try:
        return bcrypt.checkpw(raw, hashed.encode())
    except ValueError:
        return False

class Firm(db.Model):
    __tablename__ = "firms"
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(255), nullable=False)
    date_of_founding = db.Column(db.Date, nullable=False)
    cui_cif = db.Column(db.String(50), unique=True, nullable=False)
    username = db.Column(db.String(100), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)
    email = db.Column(db.String(255))
    phone = db.Column(db.String(50))
    address = db.Column(db.Text)
    logo_path = db.Column(db.String(500))
    is_active = db.Column(db.Boolean, default=True)
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)

    employees = db.relationship("Employee", backref="firm", lazy="dynamic")
    sites = db.relationship("Site", backref="firm", lazy="dynamic")

    def set_password(self, pw):
        self.password_hash = _hash_password(pw)

    def check_password(self, pw):
        return _check_password(pw, self.password_hash)

    def to_dict(self):
        return {
            "id": self.id, "name": self.name,
            "date_of_founding": self.date_of_founding.isoformat() if self.date_of_founding else None,
            "cui_cif": self.cui_cif, "username": self.username,
            "email": self.email, "phone": self.phone,
            "address": self.address, "logo_path": self.logo_path,
            "is_active": self.is_active,
        }

class Employee(db.Model):
    __tablename__ = "employees"
    id = db.Column(db.Integer, primary_key=True)
    first_name = db.Column(db.String(100), nullable=False)
    surname = db.Column(db.String(100), nullable=False)
    date_of_birth = db.Column(db.Date, nullable=False)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    username = db.Column(db.String(100), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)
    email = db.Column(db.String(255))
    phone = db.Column(db.String(50))
    salary_type = db.Column(db.Enum("daily","weekly","monthly"), default="daily")
    salary_amount = db.Column(db.Numeric(12,2), default=0)
    status = db.Column(db.Enum("pending","approved","rejected","active","inactive"), default="pending")
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)

    def set_password(self, pw):
        self.password_hash = _hash_password(pw)

    def check_password(self, pw):
        return _check_password(pw, self.password_hash)

    def to_dict(self):
        return {
            "id": self.id, "first_name": self.first_name, "surname": self.surname,
            "date_of_birth": self.date_of_birth.isoformat() if self.date_of_birth else None,
            "firm_id": self.firm_id, "username": self.username,
            "salary_type": self.salary_type, "salary_amount": float(self.salary_amount or 0),
            "email": self.email, "phone": self.phone, "status": self.status,
        }

class WorkLog(db.Model):
    __tablename__ = "employee_work_log"
    id = db.Column(db.Integer, primary_key=True)
    employee_id = db.Column(db.Integer, db.ForeignKey("employees.id", ondelete="CASCADE"), nullable=False)
    site_id = db.Column(db.Integer, db.ForeignKey("sites.id", ondelete="SET NULL"))
    work_date = db.Column(db.Date, nullable=False)
    hours_worked = db.Column(db.Numeric(4,1), default=8.0)
    notes = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=utcnow)

class Site(db.Model):
    __tablename__ = "sites"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    name = db.Column(db.String(255), nullable=False)
    location = db.Column(db.String(500), nullable=False)
    partners = db.Column(db.Text)
    status = db.Column(db.Enum("planned","active","completed","on_hold"), default="planned")
    start_date = db.Column(db.Date)
    end_date = db.Column(db.Date)
    description = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)

    employees_rel = db.relationship("SiteEmployee", backref="site", lazy="dynamic", cascade="all, delete-orphan")

    def to_dict(self):
        return {
            "id": self.id, "firm_id": self.firm_id, "name": self.name,
            "location": self.location, "partners": self.partners,
            "status": self.status,
            "start_date": self.start_date.isoformat() if self.start_date else None,
            "end_date": self.end_date.isoformat() if self.end_date else None,
            "description": self.description,
        }

class SiteEmployee(db.Model):
    __tablename__ = "site_employees"
    id = db.Column(db.Integer, primary_key=True)
    site_id = db.Column(db.Integer, db.ForeignKey("sites.id", ondelete="CASCADE"), nullable=False)
    employee_id = db.Column(db.Integer, db.ForeignKey("employees.id", ondelete="CASCADE"), nullable=False)
    role = db.Column(db.String(100), default="Worker")
    assigned_at = db.Column(db.DateTime, default=utcnow)
    removed_at = db.Column(db.DateTime, nullable=True)

class SalarySummary(db.Model):
    __tablename__ = "salary_summaries"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    employee_id = db.Column(db.Integer, db.ForeignKey("employees.id", ondelete="CASCADE"), nullable=False)
    period_start = db.Column(db.Date, nullable=False)
    period_end = db.Column(db.Date, nullable=False)
    days_worked = db.Column(db.Integer, default=0)
    salary_type = db.Column(db.Enum("daily","weekly","monthly"), nullable=False)
    gross_pay = db.Column(db.Numeric(12,2), default=0)
    net_pay = db.Column(db.Numeric(12,2), default=0)
    deductions = db.Column(db.Numeric(12,2), default=0)
    notes = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=utcnow)

    def to_dict(self):
        return {
            "id": self.id, "firm_id": self.firm_id, "employee_id": self.employee_id,
            "period_start": self.period_start.isoformat(),
            "period_end": self.period_end.isoformat(),
            "days_worked": self.days_worked, "salary_type": self.salary_type,
            "gross_pay": float(self.gross_pay or 0), "net_pay": float(self.net_pay or 0),
            "deductions": float(self.deductions or 0), "notes": self.notes,
        }

class Message(db.Model):
    __tablename__ = "messages"
    id = db.Column(db.Integer, primary_key=True)
    sender_firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    receiver_firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    subject = db.Column(db.String(255), nullable=False)
    body = db.Column(db.Text, nullable=False)
    is_read = db.Column(db.Boolean, default=False)
    created_at = db.Column(db.DateTime, default=utcnow)

    def to_dict(self):
        return {
            "id": self.id, "sender_firm_id": self.sender_firm_id,
            "receiver_firm_id": self.receiver_firm_id,
            "subject": self.subject, "body": self.body,
            "is_read": self.is_read,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

class FirmSetting(db.Model):
    __tablename__ = "firm_settings"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False, unique=True)
    tax_rate = db.Column(db.Numeric(5,2), default=19.00)
    social_security_rate = db.Column(db.Numeric(5,2), default=6.00)
    currency = db.Column(db.String(3), default="EUR")
    working_hours_per_day = db.Column(db.Numeric(4,1), default=8.0)
    overtime_rate = db.Column(db.Numeric(5,2), default=1.50)
    theme = db.Column(db.String(20), default="red_dark")
    notifications_enabled = db.Column(db.Boolean, default=True)
    data_retention_days = db.Column(db.Integer, default=365)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)

    def to_dict(self):
        return {
            "tax_rate": float(self.tax_rate),
            "social_security_rate": float(self.social_security_rate),
            "currency": self.currency,
            "working_hours_per_day": float(self.working_hours_per_day),
            "overtime_rate": float(self.overtime_rate),
            "theme": self.theme,
            "notifications_enabled": self.notifications_enabled,
            "data_retention_days": self.data_retention_days,
        }

class Policy(db.Model):
    __tablename__ = "policies"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    title = db.Column(db.String(255), nullable=False)
    body = db.Column(db.Text, nullable=False)
    category = db.Column(db.Enum("safety","employment","privacy","general"), default="general")
    is_active = db.Column(db.Boolean, default=True)
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)

    def to_dict(self):
        return {
            "id": self.id, "title": self.title, "body": self.body,
            "category": self.category, "is_active": self.is_active,
        }

class AIChatLog(db.Model):
    __tablename__ = "ai_chat_logs"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id", ondelete="CASCADE"), nullable=False)
    role = db.Column(db.Enum("user","assistant"), nullable=False)
    message = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime, default=utcnow)
