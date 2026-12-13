# ================================================================
#  BuildCraft  –  one-shot setup  (Windows / PowerShell)
#  Run:  powershell -ExecutionPolicy Bypass -File build-setup.ps1
# ================================================================
$ErrorActionPreference = "Stop"

# ---- root ----
$root = "David"
New-Item -ItemType Directory -Force -Path "$root"           | Out-Null
New-Item -ItemType Directory -Force -Path "$root\backend\routes"   | Out-Null
New-Item -ItemType Directory -Force -Path "$root\backend\services" | Out-Null
New-Item -ItemType Directory -Force -Path "$root\frontend\css"     | Out-Null
New-Item -ItemType Directory -Force -Path "$root\frontend\js"      | Out-Null
New-Item -ItemType Directory -Force -Path "$root\frontend\assets"  | Out-Null
New-Item -ItemType Directory -Force -Path "$root\database"         | Out-Null

Write-Host "[1/12] folders created" -ForegroundColor Green

# ---- helper ----
function Write-File($path, $content) {
    [System.IO.File]::WriteAllText($path, $content, [System.Text.UTF8Encoding]::new($false))
    Write-Host "  ✓ $path" -ForegroundColor Cyan
}

# ================================================================
# 1  database/schema.sql
# ================================================================
Write-File "$root\database\schema.sql" @'
CREATE DATABASE IF NOT EXISTS buildcraft_db
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE buildcraft_db;

CREATE TABLE IF NOT EXISTS firms (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    date_of_founding DATE NOT NULL,
    cui_cif VARCHAR(50) NOT NULL UNIQUE,
    username VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(255) DEFAULT NULL,
    phone VARCHAR(50) DEFAULT NULL,
    address TEXT DEFAULT NULL,
    logo_path VARCHAR(500) DEFAULT NULL,
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS employees (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    surname VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    firm_id INT NOT NULL,
    username VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(255) DEFAULT NULL,
    phone VARCHAR(50) DEFAULT NULL,
    salary_type ENUM('daily','weekly','monthly') NOT NULL DEFAULT 'daily',
    salary_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    status ENUM('pending','approved','rejected','active','inactive') DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (firm_id) REFERENCES firms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS sites (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firm_id INT NOT NULL,
    name VARCHAR(255) NOT NULL,
    location VARCHAR(500) NOT NULL,
    partners TEXT DEFAULT NULL,
    status ENUM('planned','active','completed','on_hold') DEFAULT 'planned',
    start_date DATE DEFAULT NULL,
    end_date DATE DEFAULT NULL,
    description TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (firm_id) REFERENCES firms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS site_employees (
    id INT AUTO_INCREMENT PRIMARY KEY,
    site_id INT NOT NULL,
    employee_id INT NOT NULL,
    role VARCHAR(100) DEFAULT 'Worker',
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    removed_at TIMESTAMP NULL DEFAULT NULL,
    FOREIGN KEY (site_id) REFERENCES sites(id) ON DELETE CASCADE,
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS employee_work_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    site_id INT DEFAULT NULL,
    work_date DATE NOT NULL,
    hours_worked DECIMAL(4,1) DEFAULT 8.0,
    notes TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (site_id) REFERENCES sites(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS salary_summaries (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firm_id INT NOT NULL,
    employee_id INT NOT NULL,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    days_worked INT NOT NULL DEFAULT 0,
    salary_type ENUM('daily','weekly','monthly') NOT NULL,
    gross_pay DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    net_pay DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    deductions DECIMAL(12,2) DEFAULT 0.00,
    notes TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (firm_id) REFERENCES firms(id) ON DELETE CASCADE,
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    sender_firm_id INT NOT NULL,
    receiver_firm_id INT NOT NULL,
    subject VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    is_read TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (sender_firm_id) REFERENCES firms(id) ON DELETE CASCADE,
    FOREIGN KEY (receiver_firm_id) REFERENCES firms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ai_chat_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firm_id INT NOT NULL,
    role ENUM('user','assistant') NOT NULL,
    message TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (firm_id) REFERENCES firms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS firm_settings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firm_id INT NOT NULL UNIQUE,
    tax_rate DECIMAL(5,2) DEFAULT 19.00,
    social_security_rate DECIMAL(5,2) DEFAULT 6.00,
    currency VARCHAR(3) DEFAULT 'EUR',
    working_hours_per_day DECIMAL(4,1) DEFAULT 8.0,
    overtime_rate DECIMAL(5,2) DEFAULT 1.50,
    theme VARCHAR(20) DEFAULT 'red_dark',
    notifications_enabled TINYINT(1) DEFAULT 1,
    data_retention_days INT DEFAULT 365,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (firm_id) REFERENCES firms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS policies (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firm_id INT NOT NULL,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    category ENUM('safety','employment','privacy','general') DEFAULT 'general',
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (firm_id) REFERENCES firms(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS audit_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firm_id INT DEFAULT NULL,
    action VARCHAR(255) NOT NULL,
    details TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
'@

# ================================================================
# 2  backend/.env
# ================================================================
Write-File "$root\backend\.env" @'
SECRET_KEY=buildcraft-david-2025-change-me
DATABASE_URI=mysql+mysqlconnector://root:root@127.0.0.1:3306/buildcraft_db
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=root
DB_PASS=root
DB_NAME=buildcraft_db
'@

# ================================================================
# 3  backend/requirements.txt
# ================================================================
Write-File "$root\backend\requirements.txt" @'
flask==3.1.0
flask-cors==4.0.1
flask-sqlalchemy==3.1.1
mysql-connector-python==9.0.0
PyMySQL==1.1.1
bcrypt==4.2.0
python-dotenv==1.0.1
gunicorn==23.0.0
'@

# ================================================================
# 4  backend/config.py
# ================================================================
Write-File "$root\backend\config.py" @'
import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    SECRET_KEY = os.getenv("SECRET_KEY", "buildcraft-secret")
    SQLALCHEMY_DATABASE_URI = os.getenv(
        "DATABASE_URI",
        "mysql+pymysql://root:root@127.0.0.1:3306/buildcraft_db"
    )
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    BCRYPT_ROUNDS = 12
    UPLOAD_FOLDER = os.path.join(os.path.dirname(__file__), "uploads")
    MAX_CONTENT_LENGTH = 16 * 1024 * 1024
'@

# ================================================================
# 5  backend/models.py
# ================================================================
Write-File "$root\backend\models.py" @'
from flask_sqlalchemy import SQLAlchemy
from datetime import datetime
import bcrypt

db = SQLAlchemy()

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
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    employees = db.relationship("Employee", backref="firm", lazy="dynamic")
    sites = db.relationship("Site", backref="firm", lazy="dynamic")

    def set_password(self, pw):
        self.password_hash = bcrypt.hashpw(pw.encode(), bcrypt.gensalt(rounds=12)).decode()

    def check_password(self, pw):
        return bcrypt.checkpw(pw.encode(), self.password_hash.encode())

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
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    username = db.Column(db.String(100), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)
    email = db.Column(db.String(255))
    phone = db.Column(db.String(50))
    salary_type = db.Column(db.Enum("daily","weekly","monthly"), default="daily")
    salary_amount = db.Column(db.Numeric(12,2), default=0)
    status = db.Column(db.Enum("pending","approved","rejected","active","inactive"), default="pending")
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    def set_password(self, pw):
        self.password_hash = bcrypt.hashpw(pw.encode(), bcrypt.gensalt(rounds=12)).decode()

    def check_password(self, pw):
        return bcrypt.checkpw(pw.encode(), self.password_hash.encode())

    def to_dict(self):
        return {
            "id": self.id, "first_name": self.first_name, "surname": self.surname,
            "date_of_birth": self.date_of_birth.isoformat() if self.date_of_birth else None,
            "firm_id": self.firm_id, "username": self.username,
            "salary_type": self.salary_type, "salary_amount": float(self.salary_amount),
            "email": self.email, "phone": self.phone, "status": self.status,
        }

class WorkLog(db.Model):
    __tablename__ = "employee_work_log"
    id = db.Column(db.Integer, primary_key=True)
    employee_id = db.Column(db.Integer, db.ForeignKey("employees.id"), nullable=False)
    site_id = db.Column(db.Integer, db.ForeignKey("sites.id"))
    work_date = db.Column(db.Date, nullable=False)
    hours_worked = db.Column(db.Numeric(4,1), default=8.0)
    notes = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

class Site(db.Model):
    __tablename__ = "sites"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    name = db.Column(db.String(255), nullable=False)
    location = db.Column(db.String(500), nullable=False)
    partners = db.Column(db.Text)
    status = db.Column(db.Enum("planned","active","completed","on_hold"), default="planned")
    start_date = db.Column(db.Date)
    end_date = db.Column(db.Date)
    description = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    employees_rel = db.relationship("SiteEmployee", backref="site", lazy="dynamic")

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
    site_id = db.Column(db.Integer, db.ForeignKey("sites.id"), nullable=False)
    employee_id = db.Column(db.Integer, db.ForeignKey("employees.id"), nullable=False)
    role = db.Column(db.String(100), default="Worker")
    assigned_at = db.Column(db.DateTime, default=datetime.utcnow)
    removed_at = db.Column(db.DateTime, nullable=True)

class SalarySummary(db.Model):
    __tablename__ = "salary_summaries"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    employee_id = db.Column(db.Integer, db.ForeignKey("employees.id"), nullable=False)
    period_start = db.Column(db.Date, nullable=False)
    period_end = db.Column(db.Date, nullable=False)
    days_worked = db.Column(db.Integer, default=0)
    salary_type = db.Column(db.Enum("daily","weekly","monthly"), nullable=False)
    gross_pay = db.Column(db.Numeric(12,2), default=0)
    net_pay = db.Column(db.Numeric(12,2), default=0)
    deductions = db.Column(db.Numeric(12,2), default=0)
    notes = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

    def to_dict(self):
        return {
            "id": self.id, "firm_id": self.firm_id, "employee_id": self.employee_id,
            "period_start": self.period_start.isoformat(),
            "period_end": self.period_end.isoformat(),
            "days_worked": self.days_worked, "salary_type": self.salary_type,
            "gross_pay": float(self.gross_pay), "net_pay": float(self.net_pay),
            "deductions": float(self.deductions), "notes": self.notes,
        }

class Message(db.Model):
    __tablename__ = "messages"
    id = db.Column(db.Integer, primary_key=True)
    sender_firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    receiver_firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    subject = db.Column(db.String(255), nullable=False)
    body = db.Column(db.Text, nullable=False)
    is_read = db.Column(db.Boolean, default=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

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
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False, unique=True)
    tax_rate = db.Column(db.Numeric(5,2), default=19.00)
    social_security_rate = db.Column(db.Numeric(5,2), default=6.00)
    currency = db.Column(db.String(3), default="EUR")
    working_hours_per_day = db.Column(db.Numeric(4,1), default=8.0)
    overtime_rate = db.Column(db.Numeric(5,2), default=1.50)
    theme = db.Column(db.String(20), default="red_dark")
    notifications_enabled = db.Column(db.Boolean, default=True)
    data_retention_days = db.Column(db.Integer, default=365)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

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
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    title = db.Column(db.String(255), nullable=False)
    body = db.Column(db.Text, nullable=False)
    category = db.Column(db.Enum("safety","employment","privacy","general"), default="general")
    is_active = db.Column(db.Boolean, default=True)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    def to_dict(self):
        return {
            "id": self.id, "title": self.title, "body": self.body,
            "category": self.category, "is_active": self.is_active,
        }

class AIChatLog(db.Model):
    __tablename__ = "ai_chat_logs"
    id = db.Column(db.Integer, primary_key=True)
    firm_id = db.Column(db.Integer, db.ForeignKey("firms.id"), nullable=False)
    role = db.Column(db.Enum("user","assistant"), nullable=False)
    message = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
'@

# ================================================================
# 6  backend/routes/__init__.py
# ================================================================
Write-File "$root\backend\routes\__init__.py" @'
from flask import Flask
from .auth import auth_bp
from .firms import firms_bp
from .employees import employees_bp
from .sites import sites_bp
from .messages import messages_bp
from .salaries import salaries_bp
from .ai_chat import ai_bp
from .inbox import inbox_bp

def register_blueprints(app: Flask):
    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(firms_bp, url_prefix="/api/firms")
    app.register_blueprint(employees_bp, url_prefix="/api/employees")
    app.register_blueprint(sites_bp, url_prefix="/api/sites")
    app.register_blueprint(messages_bp, url_prefix="/api/messages")
    app.register_blueprint(salaries_bp, url_prefix="/api/salaries")
    app.register_blueprint(ai_bp, url_prefix="/api/ai")
    app.register_blueprint(inbox_bp, url_prefix="/api/inbox")
'@

# ================================================================
# 7  backend/routes/auth.py
# ================================================================
Write-File "$root\backend\routes\auth.py" @'
from flask import Blueprint, request, jsonify, g
from models import db, Firm, Employee, AIChatLog
from datetime import datetime
import uuid

auth_bp = Blueprint("auth", __name__)

def _make_token(obj):
    return f"{obj.id}:{obj.username}:{uuid.uuid4().hex}"

def _verify_token(token):
    try:
        parts = token.split(":")
        if len(parts) != 3:
            return None
        uid = int(parts[0])
        if uid < 1:
            return None
        return uid
    except Exception:
        return None

def _auth_required(fn):
    def wrapper(*args, **kwargs):
        h = request.headers.get("Authorization", "")
        token = h.replace("Bearer ", "") if h.startswith("Bearer ") else h
        uid = _verify_token(token)
        if uid is None:
            return jsonify(error="Unauthorized"), 401
        g.uid = uid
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
    return jsonify(id=firm.id, token=_make_token(firm), **firm.to_dict()), 201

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
                       firm_name=firm_name, firm_id=emp.firm_id)
    return jsonify(error="Invalid credentials"), 401
'@

# ================================================================
# 8  backend/routes/firms.py
# ================================================================
Write-File "$root\backend\routes\firms.py" @'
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
    f = Firm.get_or_404(fid)
    return jsonify(f.to_dict())

@firms_bp.put("/<int:fid>")
@_auth_required
def update_firm(fid):
    f = Firm.get_or_404(fid)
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
'@

# ================================================================
# 9  backend/routes/employees.py
# ================================================================
Write-File "$root\backend\routes\employees.py" @'
from flask import Blueprint, request, jsonify, g
from models import db, Employee, WorkLog
from .auth import _auth_required
from datetime import datetime

employees_bp = Blueprint("employees", __name__)

@employees_bp.get("/<int:firm_id>")
@_auth_required
def list_employees(firm_id):
    emps = Employee.query.filter_by(firm_id=firm_id).all()
    out = []
    for e in emps:
        d = e.to_dict()
        total = db.session.query(db.func.count(WorkLog.id)).filter(
            WorkLog.employee_id == e.id
        ).scalar()
        d["total_days_worked"] = total
        out.append(d)
    return jsonify(out)

@employees_bp.post("/<int:firm_id>")
@_auth_required
def add_employee(firm_id):
    d = request.get_json()
    e = Employee(
        firm_id=firm_id,
        first_name=d["first_name"],
        surname=d["surname"],
        date_of_birth=datetime.strptime(d["date_of_birth"], "%Y-%m-%d").date(),
        username=d["username"],
        salary_type=d.get("salary_type","daily"),
        salary_amount=d.get("salary_amount", 0),
        email=d.get("email"),
        phone=d.get("phone"),
        status="active",
    )
    e.set_password(d.get("password", "temp123"))
    db.session.add(e)
    db.session.commit()
    return jsonify(e.to_dict()), 201

@employees_bp.put("/<int:eid>")
@_auth_required
def update_employee(eid):
    e = Employee.get_or_404(eid)
    d = request.get_json()
    for k in ("first_name","surname","salary_type","salary_amount","email","phone","status"):
        if k in d:
            setattr(e, k, d[k])
    db.session.commit()
    return jsonify(e.to_dict())

@employees_bp.delete("/<int:eid>")
@_auth_required
def remove_employee(eid):
    e = Employee.get_or_404(eid)
    db.session.delete(e)
    db.session.commit()
    return jsonify(ok=True)

@employees_bp.post("/<int:eid>/worklog")
@_auth_required
def add_worklog(eid):
    d = request.get_json()
    wl = WorkLog(
        employee_id=eid,
        site_id=d.get("site_id"),
        work_date=datetime.strptime(d["work_date"], "%Y-%m-%d").date(),
        hours_worked=d.get("hours_worked", 8.0),
        notes=d.get("notes"),
    )
    db.session.add(wl)
    db.session.commit()
    return jsonify(id=wl.id), 201

@employees_bp.get("/<int:eid>/worklog")
@_auth_required
def get_worklog(eid):
    start = request.args.get("from", "1900-01-01")
    end   = request.args.get("to",   "2099-12-31")
    days = db.session.query(db.func.count(db.func.distinct(WorkLog.work_date))).filter(
        WorkLog.employee_id==eid,
        WorkLog.work_date>=datetime.strptime(start,"%Y-%m-%d").date(),
        WorkLog.work_date<=datetime.strptime(end,"%Y-%m-%d").date(),
    ).scalar()
    logs = WorkLog.query.filter(
        WorkLog.employee_id==eid,
        WorkLog.work_date>=datetime.strptime(start,"%Y-%m-%d").date(),
        WorkLog.work_date<=datetime.strptime(end,"%Y-%m-%d").date(),
    ).all()
    return jsonify(days_worked=days,
                   logs=[{"date":w.work_date.isoformat(),
                          "hours":float(w.hours_worked),
                          "site_id":w.site_id,"notes":w.notes} for w in logs])
'@

# ================================================================
# 10  backend/routes/sites.py
# ================================================================
Write-File "$root\backend\routes\sites.py" @'
from flask import Blueprint, request, jsonify, g
from models import db, Site, SiteEmployee, Employee
from .auth import _auth_required
from datetime import datetime

sites_bp = Blueprint("sites", __name__)

@sites_bp.get("/<int:firm_id>")
@_auth_required
def list_sites(firm_id):
    sites = Site.query.filter_by(firm_id=firm_id).all()
    out = []
    for s in sites:
        d = s.to_dict()
        emp_ids = [se.employee_id for se in s.employees_rel.filter_by(removed_at=None).all()]
        d["employees"] = emp_ids
        out.append(d)
    return jsonify(out)

@sites_bp.post("/<int:firm_id>")
@_auth_required
def add_site(firm_id):
    d = request.get_json()
    s = Site(
        firm_id=firm_id, name=d["name"], location=d["location"],
        partners=d.get("partners",""), status=d.get("status","planned"),
        start_date=datetime.strptime(d["start_date"],"%Y-%m-%d").date() if d.get("start_date") else None,
        end_date=datetime.strptime(d["end_date"],"%Y-%m-%d").date() if d.get("end_date") else None,
        description=d.get("description"),
    )
    db.session.add(s)
    db.session.commit()
    return jsonify(s.to_dict()), 201

@sites_bp.put("/<int:sid>")
@_auth_required
def update_site(sid):
    s = Site.get_or_404(sid)
    d = request.get_json()
    for k in ("name","location","partners","status","description"):
        if k in d:
            setattr(s, k, d[k])
    db.session.commit()
    return jsonify(s.to_dict())

@sites_bp.delete("/<int:sid>")
@_auth_required
def delete_site(sid):
    s = Site.get_or_404(sid)
    db.session.delete(s)
    db.session.commit()
    return jsonify(ok=True)

@sites_bp.post("/<int:sid>/employees")
@_auth_required
def assign_emp(sid):
    d = request.get_json()
    se = SiteEmployee(site_id=sid, employee_id=d["employee_id"],
                      role=d.get("role","Worker"))
    db.session.add(se)
    db.session.commit()
    return jsonify(id=se.id), 201

@sites_bp.delete("/<int:sid>/employees/<int:eid>")
@_auth_required
def remove_emp(sid, eid):
    se = SiteEmployee.query.filter_by(site_id=sid, employee_id=eid).first()
    if se:
        se.removed_at = datetime.utcnow()
        db.session.commit()
    return jsonify(ok=True)
'@

# ================================================================
# 11  backend/routes/messages.py
# ================================================================
Write-File "$root\backend\routes\messages.py" @'
from flask import Blueprint, request, jsonify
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
    m = Message(sender_firm_id=d["sender_firm_id"],
                receiver_firm_id=d["receiver_firm_id"],
                subject=d["subject"], body=d["body"])
    db.session.add(m)
    db.session.commit()
    return jsonify(m.to_dict()), 201

@messages_bp.put("/<int:mid>/read")
@_auth_required
def mark_read(mid):
    m = Message.get_or_404(mid)
    m.is_read = True
    db.session.commit()
    return jsonify(ok=True)
'@

# ================================================================
# 12  backend/routes/salaries.py
# ================================================================
Write-File "$root\backend\routes\salaries.py" @'
from flask import Blueprint, request, jsonify
from models import db, Employee, WorkLog, SalarySummary, FirmSetting
from .auth import _auth_required
from datetime import datetime

salaries_bp = Blueprint("salaries", __name__)

def _calc_pay(emp, days_worked, firm_id):
    settings = FirmSetting.query.filter_by(firm_id=firm_id).first()
    tax_rate = float(settings.tax_rate)/100 if settings else 0.19
    ss_rate  = float(settings.social_security_rate)/100 if settings else 0.06
    rate = float(emp.salary_amount)
    if emp.salary_type == "daily":
        gross = rate * days_worked
    elif emp.salary_type == "weekly":
        gross = rate * (days_worked / 7.0)
    else:
        gross = rate * (days_worked / 30.0)
    deductions = round(gross * (tax_rate + ss_rate), 2)
    net = round(gross - deductions, 2)
    return round(gross, 2), net, deductions

@salaries_bp.post("/<int:firm_id>/generate")
@_auth_required
def generate_summary(firm_id):
    d = request.get_json()
    results = []
    for item in d.get("employees", []):
        eid = item["employee_id"]
        p_start = datetime.strptime(item["period_start"], "%Y-%m-%d").date()
        p_end   = datetime.strptime(item["period_end"],   "%Y-%m-%d").date()
        emp = Employee.query.get_or_404(eid)
        days = db.session.query(db.func.count(db.func.distinct(WorkLog.work_date))).filter(
            WorkLog.employee_id==eid,
            WorkLog.work_date>=p_start,
            WorkLog.work_date<=p_end,
        ).scalar()
        gross, net, ded = _calc_pay(emp, days, firm_id)
        s = SalarySummary(
            firm_id=firm_id, employee_id=eid,
            period_start=p_start, period_end=p_end,
            days_worked=days, salary_type=emp.salary_type,
            gross_pay=gross, net_pay=net, deductions=ded,
            notes=item.get("notes",""),
        )
        db.session.add(s)
        results.append(s)
    db.session.commit()
    return jsonify([s.to_dict() for s in results]), 201

@salaries_bp.get("/<int:firm_id>/summaries")
@_auth_required
def list_summaries(firm_id):
    summaries = SalarySummary.query.filter_by(firm_id=firm_id)\
                 .order_by(SalarySummary.period_start.desc()).all()
    groups = {}
    for s in summaries:
        key = f"{s.period_start.isoformat()}->{s.period_end.isoformat()}"
        groups.setdefault(key, []).append(s)
    out = []
    for period, items in groups.items():
        rows = []
        for s in items:
            emp = Employee.query.get(s.employee_id)
            rows.append({
                **s.to_dict(),
                "employee_name": f"{emp.first_name} {emp.surname}" if emp else "Unknown",
                "employee_first": emp.first_name if emp else "",
                "employee_surname": emp.surname if emp else "",
            })
        out.append({"period": period, "entries": rows})
    return jsonify(out)

@salaries_bp.delete("/<int:sum_id>")
@_auth_required
def delete_summary(sum_id):
    s = SalarySummary.query.get_or_404(sum_id)
    db.session.delete(s)
    db.session.commit()
    return jsonify(ok=True)
'@

# ================================================================
# 13  backend/routes/ai_chat.py
# ================================================================
Write-File "$root\backend\routes\ai_chat.py" @'
from flask import Blueprint, request, jsonify, g
from models import db, AIChatLog
from .auth import _auth_required
from datetime import datetime

ai_bp = Blueprint("ai", __name__)

KB = {
    "how to add employee":
        "Go to the Employees section in the left panel. Click '+ Add Employee', "
        "fill in first name, surname, date of birth, choose a salary type "
        "(Daily / Weekly / Monthly) and enter the amount. Click Save.",
    "salary":
        "Salary summaries are generated from the Employees section. Set the date "
        "range in each employee card, then click the 'Salary Summary' button "
        "(top-right). The result is saved to the Employees Pay section as an "
        "accordion. Daily: amount x days.  Weekly: amount x (days/7).  "
        "Monthly: amount x (days/30).",
    "site":
        "Open the Sites section. Click '+ New Site' and fill in name, location, "
        "partners, status, and dates. After saving you can assign or remove "
        "employees from each site card.",
    "inbox":
        "The Inbox section shows all employees who registered with your firm "
        "name but haven't been approved yet. Approve or reject them there.",
    "search":
        "The Search section lets you find other registered firms by name or "
        "CUI/CIF and send them messages directly.",
    "safety":
        "On any construction site PPE (helmet, boots, gloves, hi-vis vest) is "
        "mandatory. Daily toolbox talks are recommended. Report incidents "
        "immediately. Ensure scaffolding is inspected before each shift. Keep "
        "emergency exits clear and first-aid kits accessible.",
    "overtime":
        "Overtime = base hourly rate x overtime multiplier (default 1.5x, "
        "configurable in Settings). Log overtime in the work log with "
        "hours_worked greater than 8.",
    "login":
        "Firms register with name, founding date, CUI/CIF, username, password. "
        "Employees register with first name, surname, DOB, firm name, username, "
        "password. Employees stay pending until the firm approves them in the "
        "Inbox section.",
    "settings":
        "The Settings section lets you configure tax rate, social-security rate, "
        "currency, working hours per day, overtime rate, theme, notifications, "
        "and data-retention policy. The Policies sub-section lets you create "
        "and manage safety, employment, and privacy policies.",
}

def _match(q):
    ql = q.lower().strip()
    for key, ans in KB.items():
        if key in ql:
            return ans
    return ("I'm BuildCraft AI. I can help with: adding employees, generating "
            "salary summaries, managing sites, using the inbox, searching for "
            "firms, safety protocols, overtime rules, login/registration, and "
            "app settings. Could you rephrase your question?")

@ai_bp.post("/<int:firm_id>/chat")
@_auth_required
def chat(firm_id):
    d = request.get_json()
    user_msg = d.get("message","")
    reply = _match(user_msg)
    db.session.add(AIChatLog(firm_id=firm_id, role="user", message=user_msg))
    db.session.add(AIChatLog(firm_id=firm_id, role="assistant", message=reply))
    db.session.commit()
    return jsonify(reply=reply, timestamp=datetime.utcnow().isoformat())

@ai_bp.get("/<int:firm_id>/history")
@_auth_required
def history(firm_id):
    logs = AIChatLog.query.filter_by(firm_id=firm_id)\
            .order_by(AIChatLog.created_at).all()
    return jsonify(messages=[{"role":l.role,"message":l.message,
                              "time":l.created_at.isoformat()} for l in logs])
'@

# ================================================================
# 14  backend/routes/inbox.py
# ================================================================
Write-File "$root\backend\routes\inbox.py" @'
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
    e = Employee.get_or_404(eid)
    e.status = "active"
    db.session.commit()
    return jsonify(ok=True, status="active")

@inbox_bp.put("/<int:eid>/reject")
@_auth_required
def reject(eid):
    e = Employee.get_or_404(eid)
    e.status = "rejected"
    db.session.commit()
    return jsonify(ok=True, status="rejected")
'@

# ================================================================
# 15  backend/services/__init__.py
# ================================================================
Write-File "$root\backend\services\__init__.py" ""

# ================================================================
# 16  backend/services/salary_calculator.py
# ================================================================
Write-File "$root\backend\services\salary_calculator.py" @'
def daily_pay(amount, days_worked):
    return round(amount * days_worked, 2)

def weekly_pay(amount, days_worked):
    return round(amount * (days_worked / 7.0), 2)

def monthly_pay(amount, days_worked, total_days=30):
    return round(amount * (days_worked / total_days), 2)

def apply_deductions(gross, tax_rate=0.19, ss_rate=0.06):
    deductions = round(gross * (tax_rate + ss_rate), 2)
    net = round(gross - deductions, 2)
    return net, deductions

def calculate(salary_type, amount, days_worked, tax_rate=0.19, ss_rate=0.06):
    if salary_type == "daily":
        gross = daily_pay(amount, days_worked)
    elif salary_type == "weekly":
        gross = weekly_pay(amount, days_worked)
    else:
        gross = monthly_pay(amount, days_worked)
    net, ded = apply_deductions(gross, tax_rate, ss_rate)
    return {"gross": gross, "net": net, "deductions": ded, "days_worked": days_worked}
'@

# ================================================================
# 17  backend/services/ai_engine.py
# ================================================================
Write-File "$root\backend\services\ai_engine.py" @'
# Extend this module to plug in OpenAI / a local LLM.
# For now the rule-based KB in routes/ai_chat.py is used.
CONSTRUCTION_TAXONOMY = [
    "structural engineering", "concrete pouring", "reinforcement steel",
    "scaffolding", "crane operations", "excavation", "roofing",
    "electrical installation", "plumbing", "HVAC", "insulation",
    "quality inspection", "safety audits", "environmental compliance",
    "project scheduling", "material procurement", "subcontractor management",
]
'@

# ================================================================
# 18  backend/app.py
# ================================================================
Write-File "$root\backend\app.py" @'
import os, sys
from flask import Flask, jsonify
from flask_cors import CORS
from flask_sqlalchemy import SQLAlchemy
from config import Config
from models import db
from routes import register_blueprints

def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)
    db.init_app(app)
    CORS(app, resources={r"/api/*": {"origins": "*"}})
    register_blueprints(app)

    @app.route("/api/health")
    def health():
        return jsonify(status="ok", app="BuildCraft", version="1.0.0")

    with app.app_context():
        db.create_all()
    return app

app = create_app()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
'@

# ================================================================
# 19  backend/init_db.py
# ================================================================
Write-File "$root\backend\init_db.py" @'
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import pymysql
from dotenv import load_dotenv
load_dotenv()

def init():
    conn = pymysql.connect(
        host=os.getenv("DB_HOST","127.0.0.1"),
        port=int(os.getenv("DB_PORT",3306)),
        user=os.getenv("DB_USER","root"),
        password=os.getenv("DB_PASS","root"),
        database=os.getenv("DB_NAME","buildcraft_db"),
    )
    cur = conn.cursor()
    sql_path = os.path.join(os.path.dirname(__file__), "..", "database", "schema.sql")
    with open(sql_path, "r", encoding="utf-8") as f:
        sql = f.read()
    for stmt in sql.split(";"):
        stmt = stmt.strip()
        if not stmt or stmt.startswith("--"):
            continue
        try:
            cur.execute(stmt)
        except Exception as e:
            if "already exists" in str(e):
                continue
            print(f"  [skip] {e}")
    conn.commit()
    print("Database initialised successfully.")
    cur.close()
    conn.close()

if __name__ == "__main__":
    init()
'@

# ================================================================
# 20  frontend/package.json
# ================================================================
Write-File "$root\frontend\package.json" @'
{
  "name": "buildcraft",
  "version": "1.0.0",
  "description": "Construction Company Management",
  "main": "electron-main.js",
  "scripts": {
    "start": "electron .",
    "build": "electron-builder",
    "pack": "electron-packager . buildcraft --platform=win32 --arch=x64 --out=dist"
  },
  "dependencies": {
    "axios": "^1.7.0"
  },
  "devDependencies": {
    "electron": "^31.0.0",
    "electron-builder": "^24.13.3"
  }
}
'@

# ================================================================
# 21  frontend/electron-main.js
# ================================================================
Write-File "$root\frontend\electron-main.js" @'
const { app, BrowserWindow, ipcMain } = require("electron");
const path = require("path");

let win;

function createWindow() {
    win = new BrowserWindow({
        width: 1366,
        height: 768,
        minWidth: 1024,
        minHeight: 600,
        backgroundColor: "#1a0000",
        title: "BuildCraft - Construction Management",
        webPreferences: {
            preload: path.join(__dirname, "preload.js"),
            contextIsolation: true,
            nodeIntegration: false,
        },
    });
    win.loadFile(path.join(__dirname, "index.html"));
}

app.whenReady().then(createWindow);
app.on("window-all-closed", () => { if (process.platform !== "darwin") app.quit(); });
app.on("activate", () => { if (BrowserWindow.getAllWindows().length === 0) createWindow(); });

ipcMain.handle("get-app-version", () => "1.0.0");
'@

# ================================================================
# 22  frontend/preload.js
# ================================================================
Write-File "$root\frontend\preload.js" @'
const { contextBridge, ipcRenderer } = require("electron");
contextBridge.exposeInMainWorld("electronAPI", {
    getVersion: () => ipcRenderer.invoke("get-app-version"),
    isDesktop: true,
});
'@

# ================================================================
# 23  frontend/index.html
# ================================================================
Write-File "$root\frontend\index.html" @'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>BuildCraft</title>
  <link rel="stylesheet" href="css/main.css" />
  <link rel="stylesheet" href="css/components.css" />
  <link rel="stylesheet" href="css/responsive.css" />
</head>
<body>

<!-- =============== LOGIN / REGISTER =============== -->
<div id="login-screen" class="login-screen">
  <div class="login-container">
    <div class="login-brand">
      <h1 class="brand-title">BUILD<span>RAFT</span></h1>
      <p class="brand-sub">Construction Company Management</p>
    </div>
    <div class="login-tabs">
      <button class="tab active" data-tab="firm">Firm</button>
      <button class="tab" data-tab="employee">Employee</button>
    </div>

    <div class="tab-content active" id="tab-firm-login">
      <h2>Firm Login</h2>
      <input id="f-login-user" type="text" placeholder="Username / CUI-CIF" />
      <input id="f-login-pass" type="password" placeholder="Password" />
      <button class="btn-primary" onclick="handleFirmLogin()">Sign In</button>
      <p class="switch-link">New firm? <a onclick="showRegister('firm')">Register</a></p>
    </div>

    <div class="tab-content" id="tab-employee-login">
      <h2>Employee Login</h2>
      <input id="e-login-user" type="text" placeholder="Username" />
      <input id="e-login-pass" type="password" placeholder="Password" />
      <button class="btn-primary" onclick="handleEmployeeLogin()">Sign In</button>
      <p class="switch-link">New employee? <a onclick="showRegister('employee')">Register</a></p>
    </div>

    <div class="tab-content" id="tab-firm-register">
      <h2>Register Firm</h2>
      <input id="fr-name"  type="text" placeholder="Firm Name *" />
      <input id="fr-date"  type="date" />
      <input id="fr-cui"   type="text" placeholder="CUI / CIF *" />
      <input id="fr-user"  type="text" placeholder="Username *" />
      <input id="fr-pass"  type="password" placeholder="Password *" />
      <input id="fr-email" type="email" placeholder="Email" />
      <input id="fr-phone" type="tel" placeholder="Phone" />
      <textarea id="fr-addr" placeholder="Address"></textarea>
      <button class="btn-primary" onclick="handleFirmRegister()">Register</button>
    </div>

    <div class="tab-content" id="tab-employee-register">
      <h2>Register Employee</h2>
      <input id="er-first" type="text" placeholder="First Name *" />
      <input id="er-sure"  type="text" placeholder="Surname *" />
      <input id="er-dob"   type="date" />
      <input id="er-firm"  type="text" placeholder="Firm Name Working At *" />
      <input id="er-user"  type="text" placeholder="Username *" />
      <input id="er-pass"  type="password" placeholder="Password *" />
      <input id="er-email" type="email" placeholder="Email" />
      <button class="btn-primary" onclick="handleEmployeeRegister()">Register</button>
    </div>

    <p id="login-msg" class="login-msg"></p>
  </div>
</div>

<!-- =============== DASHBOARD =============== -->
<div id="dashboard-screen" class="dashboard-screen hidden">
  <aside class="sidebar">
    <div class="sidebar-brand">
      <h2 class="sidebar-logo">BUILD<span>RAFT</span></h2>
      <p class="sidebar-role" id="sidebar-role">Firm</p>
    </div>
    <nav class="sidebar-nav">
      <button class="nav-item active" data-section="search" onclick="switchSection('search')">
        <span class="nav-icon">&#x1F50D;</span> Search
      </button>
      <button class="nav-item" data-section="ai" onclick="switchSection('ai')">
        <span class="nav-icon">&#x1F916;</span> AI Chat
      </button>
      <button class="nav-item" data-section="employees" onclick="switchSection('employees')">
        <span class="nav-icon">&#x1F477;</span> Employees
      </button>
      <button class="nav-item" data-section="pay" onclick="switchSection('pay')">
        <span class="nav-icon">&#x1F4B0;</span> Employees Pay
      </button>
      <button class="nav-item" data-section="sites" onclick="switchSection('sites')">
        <span class="nav-icon">&#x1F3D7;</span> Sites
      </button>
      <button class="nav-item" data-section="inbox" onclick="switchSection('inbox')">
        <span class="nav-icon">&#x1F4E5;</span> Inbox
        <span class="badge" id="inbox-badge" style="display:none">0</span>
      </button>
      <hr class="nav-divider" />
      <button class="nav-item" data-section="settings" onclick="switchSection('settings')">
        <span class="nav-icon">&#x2699;</span> Settings
      </button>
      <button class="nav-item" data-section="policies" onclick="switchSection('policies')">
        <span class="nav-icon">&#x1F4CB;</span> Policies
      </button>
    </nav>
    <div class="sidebar-footer">
      <button class="btn-logout" onclick="logout()">&#x21A9; Logout</button>
    </div>
  </aside>

  <main class="main-content">
    <!-- SEARCH -->
    <section id="section-search" class="content-section active">
      <h1 class="section-title">Firm Directory &amp; Messaging</h1>
      <div class="search-bar-wrapper">
        <input id="search-input" type="text" placeholder="Search firms by name or CUI/CIF..."
               oninput="searchFirms(this.value)" />
        <button class="btn-search btn-primary" onclick="searchFirms(document.getElementById('search-input').value)">Search</button>
      </div>
      <div id="search-results" class="search-results"></div>
      <div id="message-panel" class="message-panel hidden">
        <div class="msg-header">
          <h3 id="msg-to">Send to: --</h3>
          <button class="btn-close" onclick="closeMessagePanel()">&#x2715;</button>
        </div>
        <input id="msg-subject" type="text" placeholder="Subject" />
        <textarea id="msg-body" placeholder="Message..."></textarea>
        <button class="btn-primary" onclick="sendMessage()">Send</button>
      </div>
    </section>

    <!-- AI CHAT -->
    <section id="section-ai" class="content-section">
      <h1 class="section-title">BuildCraft AI Assistant</h1>
      <div class="ai-chat-box">
        <div id="ai-messages" class="ai-messages"></div>
        <div class="ai-input-row">
          <input id="ai-input" type="text"
                 placeholder="Ask about construction, employees, sites, salaries..."
                 onkeydown="if(event.key==='Enter')sendAIMessage()" />
          <button class="btn-primary" onclick="sendAIMessage()">Send</button>
        </div>
      </div>
    </section>

    <!-- EMPLOYEES -->
    <section id="section-employees" class="content-section">
      <div class="section-header">
        <h1 class="section-title">Employees</h1>
        <div class="section-actions">
          <button class="btn-secondary" onclick="openAddEmployee()">+ Add Employee</button>
          <button class="btn-primary btn-summary" onclick="generateSalarySummary()">
            Salary Summary
          </button>
        </div>
      </div>
      <div id="summary-modal" class="modal hidden">
        <div class="modal-content">
          <h3>Generate Salary Summary</h3>
          <div class="summary-date-row">
            <label>From <input type="date" id="sum-from" /></label>
            <label>To   <input type="date" id="sum-to" /></label>
          </div>
          <div id="summary-employee-list"></div>
          <button class="btn-primary" onclick="confirmSummary()">Generate &amp; Save</button>
          <button class="btn-close" onclick="closeSummaryModal()">Cancel</button>
        </div>
      </div>
      <div id="employee-cards" class="employee-grid"></div>
    </section>

    <!-- EMPLOYEES PAY -->
    <section id="section-pay" class="content-section">
      <h1 class="section-title">Employees Pay</h1>
      <p class="section-desc">All generated salary summaries appear here as expandable accordions.</p>
      <div id="pay-accordions" class="accordion-container"></div>
    </section>

    <!-- SITES -->
    <section id="section-sites" class="content-section">
      <div class="section-header">
        <h1 class="section-title">Construction Sites</h1>
        <button class="btn-secondary" onclick="openAddSite()">+ New Site</button>
      </div>
      <div id="site-modal" class="modal hidden">
        <div class="modal-content">
          <h3 id="site-modal-title">New Site</h3>
          <input id="site-name"     type="text" placeholder="Site Name *" />
          <input id="site-location"  type="text" placeholder="Location *" />
          <textarea id="site-partners" placeholder="Partners (comma-separated)"></textarea>
          <input id="site-start"     type="date" />
          <input id="site-end"       type="date" />
          <select id="site-status">
            <option value="planned">Planned</option>
            <option value="active">Active</option>
            <option value="completed">Completed</option>
            <option value="on_hold">On Hold</option>
          </select>
          <textarea id="site-desc" placeholder="Description / Notes"></textarea>
          <button class="btn-primary" onclick="saveSite()">Save Site</button>
          <button class="btn-close" onclick="closeSiteModal()">Cancel</button>
        </div>
      </div>
      <div id="site-cards" class="site-grid"></div>
    </section>

    <!-- INBOX -->
    <section id="section-inbox" class="content-section">
      <h1 class="section-title">Inbox - Pending Employee Approvals</h1>
      <div id="inbox-list" class="inbox-list"></div>
    </section>

    <!-- SETTINGS -->
    <section id="section-settings" class="content-section">
      <h1 class="section-title">Settings</h1>
      <form id="settings-form" class="settings-form" onsubmit="saveSettings(event)">
        <div class="form-row">
          <label>Tax Rate (%) <input type="number" step="0.01" name="tax_rate" value="19.00" /></label>
          <label>Social Security (%) <input type="number" step="0.01" name="social_security_rate" value="6.00" /></label>
        </div>
        <div class="form-row">
          <label>Currency
            <select name="currency">
              <option>EUR</option><option>USD</option><option>GBP</option><option>RON</option>
            </select>
          </label>
          <label>Working Hours / Day <input type="number" step="0.5" name="working_hours_per_day" value="8.0" /></label>
        </div>
        <div class="form-row">
          <label>Overtime Rate x <input type="number" step="0.01" name="overtime_rate" value="1.50" /></label>
          <label>Data Retention (days) <input type="number" name="data_retention_days" value="365" /></label>
        </div>
        <div class="form-row">
          <label>Theme
            <select name="theme">
              <option value="red_dark">Red / Dark</option>
              <option value="white">White</option>
            </select>
          </label>
          <label class="checkbox">
            <input type="checkbox" name="notifications_enabled" checked /> Notifications
          </label>
        </div>
        <button type="submit" class="btn-primary">Save Settings</button>
      </form>
    </section>

    <!-- POLICIES -->
    <section id="section-policies" class="content-section">
      <div class="section-header">
        <h1 class="section-title">Policies</h1>
        <button class="btn-secondary" onclick="openAddPolicy()">+ Add Policy</button>
      </div>
      <div id="policy-modal" class="modal hidden">
        <div class="modal-content">
          <h3>New Policy</h3>
          <input id="pol-title" type="text" placeholder="Title" />
          <select id="pol-cat">
            <option value="safety">Safety</option>
            <option value="employment">Employment</option>
            <option value="privacy">Privacy</option>
            <option value="general">General</option>
          </select>
          <textarea id="pol-body" placeholder="Policy text..."></textarea>
          <button class="btn-primary" onclick="savePolicy()">Save</button>
          <button class="btn-close" onclick="closePolicyModal()">Cancel</button>
        </div>
      </div>
      <div id="policy-list" class="policy-list"></div>
    </section>
  </main>
</div>

<script src="js/utils.js"></script>
<script src="js/api.js"></script>
<script src="js/auth.js"></script>
<script src="js/dashboard.js"></script>
<script src="js/search.js"></script>
<script src="js/ai_chat.js"></script>
<script src="js/employees.js"></script>
<script src="js/salaries.js"></script>
<script src="js/sites.js"></script>
<script src="js/inbox.js"></script>
<script src="js/settings.js"></script>
<script src="js/app.js"></script>
</body>
</html>
'@

# ================================================================
# 24  frontend/css/main.css
# ================================================================
Write-File "$root\frontend\css\main.css" @'
:root{
  --red-500:#C0392B;--red-600:#A93226;--red-700:#8B0000;--red-800:#5C0000;
  --red-900:#1a0000;--white:#FFFFFF;--off-white:#F5F0F0;--gray-100:#E8E0E0;
  --gray-200:#D0C8C8;--gray-600:#6B5B5B;--gray-800:#2A1A1A;
  --sidebar-w:250px;--radius:10px;--shadow:0 4px 20px rgba(26,0,0,.35);
  --font:'Segoe UI','Inter',system-ui,sans-serif;
}
*,*::before,*::after{box-sizing:border-box;margin:0;padding:0}
body{font-family:var(--font);background:var(--red-900);color:var(--off-white);overflow:hidden;height:100vh}
.hidden{display:none!important}

/* ---- LOGIN ---- */
.login-screen{display:flex;align-items:center;justify-content:center;min-height:100vh;
  background:linear-gradient(135deg,var(--red-900) 0%,var(--red-800) 50%,var(--red-700) 100%)}
.login-container{background:var(--white);border-radius:16px;padding:48px 40px;width:440px;
  max-width:94vw;box-shadow:var(--shadow);color:var(--gray-800);position:relative}
.brand-title{font-size:2.4rem;font-weight:900;color:var(--red-700);letter-spacing:2px;text-align:center}
.brand-title span{color:var(--red-500)}
.brand-sub{text-align:center;color:var(--gray-600);margin-bottom:28px;font-size:.95rem}
.login-tabs{display:flex;margin-bottom:20px}
.login-tabs .tab{flex:1;padding:12px;border:none;cursor:pointer;background:var(--gray-100);
  color:var(--gray-600);font-weight:600;font-size:.95rem;border-radius:var(--radius) var(--radius) 0 0;transition:.2s}
.login-tabs .tab.active{background:var(--red-700);color:var(--white)}
.tab-content{display:none;flex-direction:column;gap:12px;animation:fadeIn .25s}
.tab-content.active{display:flex}
.tab-content h2{font-size:1.2rem;color:var(--red-800)}
.tab-content input,.tab-content textarea{padding:10px 14px;border:1.5px solid var(--gray-200);
  border-radius:8px;font-size:.95rem;outline:none;transition:border .2s}
.tab-content input:focus,.tab-content textarea:focus{border-color:var(--red-500)}
.tab-content textarea{resize:vertical;min-height:60px}
.switch-link{text-align:center;font-size:.85rem;color:var(--gray-600)}
.switch-link a{color:var(--red-500);cursor:pointer;text-decoration:underline}
.login-msg{text-align:center;margin-top:14px;font-size:.9rem;min-height:20px}
.login-msg.error{color:var(--red-500)}
.login-msg.ok{color:#27ae60}

/* ---- DASHBOARD LAYOUT ---- */
.dashboard-screen{display:flex;height:100vh;overflow:hidden}
.sidebar{width:var(--sidebar-w);background:linear-gradient(180deg,var(--red-800),var(--red-900));
  display:flex;flex-direction:column;flex-shrink:0;border-right:2px solid var(--red-700)}
.sidebar-brand{padding:24px 20px 16px;text-align:center;border-bottom:1px solid rgba(255,255,255,.08)}
.sidebar-logo{font-size:1.5rem;font-weight:900;color:var(--white);letter-spacing:2px}
.sidebar-logo span{color:#E74C3C}
.sidebar-role{font-size:.75rem;color:rgba(255,255,255,.5);margin-top:4px;text-transform:uppercase;letter-spacing:1px}
.sidebar-nav{flex:1;padding:16px 12px;display:flex;flex-direction:column;gap:4px}
.nav-item{display:flex;align-items:center;gap:12px;padding:12px 16px;border:none;background:transparent;
  color:rgba(255,255,255,.72);font-size:.92rem;font-weight:500;cursor:pointer;border-radius:8px;
  text-align:left;transition:.18s;position:relative}
.nav-item:hover{background:rgba(255,255,255,.07);color:var(--white)}
.nav-item.active{background:var(--red-500);color:var(--white);font-weight:700}
.nav-icon{font-size:1.15rem;width:24px;text-align:center}
.nav-divider{border:none;border-top:1px solid rgba(255,255,255,.08);margin:8px 0}
.badge{position:absolute;right:10px;top:8px;background:#E74C3C;color:#fff;font-size:.65rem;
  padding:2px 7px;border-radius:10px;font-weight:700}
.sidebar-footer{padding:16px;border-top:1px solid rgba(255,255,255,.08)}
.btn-logout{width:100%;padding:10px;border:1px solid rgba(255,255,255,.15);background:transparent;
  color:rgba(255,255,255,.6);border-radius:8px;cursor:pointer;font-size:.85rem;transition:.2s}
.btn-logout:hover{background:var(--red-500);color:#fff;border-color:var(--red-500)}

/* ---- MAIN CONTENT ---- */
.main-content{flex:1;overflow-y:auto;padding:32px 36px;background:var(--off-white)}
.content-section{display:none;animation:fadeIn .3s}
.content-section.active{display:block}
.section-title{font-size:1.6rem;color:var(--red-800);margin-bottom:6px}
.section-desc{color:var(--gray-600);font-size:.9rem;margin-bottom:20px}
.section-header{display:flex;justify-content:space-between;align-items:center;margin-bottom:20px}
.section-actions{display:flex;gap:10px}

/* ---- BUTTONS ---- */
.btn-primary{padding:10px 22px;background:var(--red-500);color:var(--white);border:none;
  border-radius:8px;font-size:.9rem;font-weight:600;cursor:pointer;transition:.2s}
.btn-primary:hover{background:var(--red-600);transform:translateY(-1px)}
.btn-secondary{padding:10px 18px;background:var(--white);color:var(--red-700);
  border:1.5px solid var(--red-500);border-radius:8px;font-size:.9rem;font-weight:600;cursor:pointer;transition:.2s}
.btn-secondary:hover{background:var(--red-500);color:var(--white)}
.btn-close{padding:6px 14px;background:transparent;border:1px solid var(--gray-200);
  border-radius:6px;cursor:pointer;color:var(--gray-600)}
.btn-close:hover{background:var(--gray-100)}
.btn-summary{background:var(--red-700)}
.btn-summary:hover{background:var(--red-800)}
.btn-sm{padding:6px 14px;font-size:.8rem}

/* ---- CARDS ---- */
.employee-grid,.site-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(320px,1fr));gap:20px}
.card{background:var(--white);border-radius:var(--radius);box-shadow:0 2px 12px rgba(139,0,0,.10);
  padding:20px;border:1px solid var(--gray-100);transition:.2s}
.card:hover{box-shadow:0 6px 24px rgba(139,0,0,.18);transform:translateY(-2px)}
.card-title{font-size:1.05rem;font-weight:700;color:var(--red-800);margin-bottom:8px}
.card-field{font-size:.85rem;color:var(--gray-600);margin:4px 0}
.card-field strong{color:var(--gray-800)}
.card-badge{display:inline-block;padding:3px 10px;border-radius:12px;font-size:.72rem;font-weight:700;text-transform:uppercase}
.badge-daily{background:#FDEBD0;color:#B9770E}
.badge-weekly{background:#D5F5E3;color:#1E8449}
.badge-monthly{background:#D6EAF8;color:#2471A3}
.badge-active{background:#D5F5E3;color:#1E8449}
.badge-pending{background:#FDEBD0;color:#B9770E}
.badge-rejected{background:#FADBD8;color:#C0392B}
.badge-planned{background:#D6EAF8;color:#2471A3}
.badge-site-active{background:#D5F5E3;color:#1E8449}

/* ---- SEARCH ---- */
.search-bar-wrapper{display:flex;gap:10px;margin-bottom:24px}
.search-bar-wrapper input{flex:1;padding:12px 18px;font-size:1rem;border:1.5px solid var(--gray-200);
  border-radius:8px;outline:none;background:var(--white);color:var(--gray-800)}
.search-bar-wrapper input:focus{border-color:var(--red-500)}
.search-results{display:grid;gap:12px}
.search-result-card{background:var(--white);padding:16px 20px;border-radius:8px;
  border:1px solid var(--gray-100);display:flex;justify-content:space-between;align-items:center}
.search-result-card .firm-name{font-weight:700;color:var(--red-800)}
.search-result-card .firm-cui{font-size:.8rem;color:var(--gray-600)}
.message-panel{background:var(--white);border-radius:var(--radius);padding:24px;margin-top:20px;
  box-shadow:var(--shadow);border:1.5px solid var(--red-500)}
.message-panel .msg-header{display:flex;justify-content:space-between;align-items:center;margin-bottom:12px}
.message-panel input,.message-panel textarea{width:100%;padding:10px 14px;margin:8px 0;
  border:1.5px solid var(--gray-200);border-radius:8px;font-size:.95rem;outline:none}
.message-panel textarea{min-height:100px;resize:vertical}

/* ---- AI CHAT ---- */
.ai-chat-box{background:var(--white);border-radius:var(--radius);box-shadow:var(--shadow);
  display:flex;flex-direction:column;height:calc(100vh - 160px);overflow:hidden;border:1px solid var(--gray-100)}
.ai-messages{flex:1;overflow-y:auto;padding:24px;display:flex;flex-direction:column;gap:14px}
.ai-bubble{max-width:75%;padding:12px 18px;border-radius:14px;font-size:.92rem;line-height:1.5}
.ai-bubble.user{align-self:flex-end;background:var(--red-500);color:var(--white);border-bottom-right-radius:4px}
.ai-bubble.assistant{align-self:flex-start;background:var(--gray-100);color:var(--gray-800);border-bottom-left-radius:4px}
.ai-bubble .bubble-time{font-size:.65rem;opacity:.6;margin-top:4px}
.ai-input-row{display:flex;gap:10px;padding:16px;border-top:1px solid var(--gray-100)}
.ai-input-row input{flex:1;padding:12px 16px;border:1.5px solid var(--gray-200);border-radius:8px;font-size:.95rem;outline:none}
.ai-input-row input:focus{border-color:var(--red-500)}

/* ---- EMPLOYEE CARD EXTRAS ---- */
.emp-salary-panel{margin-top:12px;padding-top:12px;border-top:1px dashed var(--gray-200)}
.emp-salary-panel label{font-size:.78rem;color:var(--gray-600)}
.emp-salary-panel select,.emp-salary-panel input{margin:4px 0;padding:6px 10px;
  border:1px solid var(--gray-200);border-radius:6px;font-size:.85rem;width:100%}
.emp-days-row{display:flex;gap:8px;align-items:center;margin-top:8px}
.emp-days-row input{width:110px}
.emp-days-row label{font-size:.78rem;color:var(--gray-600);white-space:nowrap}

/* ---- ACCORDION ---- */
.accordion-container{display:flex;flex-direction:column;gap:10px}
.accordion-item{background:var(--white);border-radius:var(--radius);border:1px solid var(--gray-100);overflow:hidden}
.accordion-header{display:flex;justify-content:space-between;align-items:center;padding:16px 20px;
  cursor:pointer;font-weight:700;color:var(--red-800);user-select:none;transition:background .15s}
.accordion-header:hover{background:var(--off-white)}
.accordion-header .arrow{transition:transform .25s;font-size:1rem}
.accordion-header.open .arrow{transform:rotate(90deg)}
.accordion-body{max-height:0;overflow:hidden;transition:max-height .3s ease;border-top:1px solid var(--gray-100)}
.accordion-body.open{max-height:2000px}
.pay-row{display:grid;grid-template-columns:2fr 1fr 1fr 1fr 1fr 1fr auto;padding:10px 20px;
  font-size:.85rem;border-bottom:1px solid var(--gray-100);align-items:center}
.pay-row:last-child{border-bottom:none}
.pay-row.header{background:var(--red-700);color:var(--white);font-weight:700}

/* ---- SITES ---- */
.site-card{min-width:300px}
.site-employees{margin-top:12px}
.site-emp-chip{display:inline-block;padding:4px 10px;border-radius:12px;background:var(--gray-100);
  font-size:.78rem;margin:3px;cursor:pointer;color:var(--gray-800)}
.site-emp-chip:hover{background:var(--red-500);color:var(--white)}

/* ---- INBOX ---- */
.inbox-list{display:flex;flex-direction:column;gap:10px}
.inbox-card{background:var(--white);border-radius:8px;padding:16px 20px;
  display:flex;justify-content:space-between;align-items:center;border:1px solid var(--gray-100)}

/* ---- MODAL ---- */
.modal{position:fixed;inset:0;background:rgba(26,0,0,.65);display:flex;align-items:center;
  justify-content:center;z-index:1000;backdrop-filter:blur(3px)}
.modal-content{background:var(--white);border-radius:14px;padding:32px;width:520px;max-width:92vw;
  box-shadow:0 12px 48px rgba(0,0,0,.35);color:var(--gray-800);display:flex;flex-direction:column;
  gap:12px;max-height:90vh;overflow-y:auto}
.modal-content h3{color:var(--red-800)}
.modal-content input,.modal-content textarea,.modal-content select{padding:10px 14px;
  border:1.5px solid var(--gray-200);border-radius:8px;font-size:.92rem;outline:none;color:var(--gray-800)}
.modal-content input:focus,.modal-content textarea:focus{border-color:var(--red-500)}
.summary-date-row{display:flex;gap:16px}
.summary-date-row label{font-size:.88rem;font-weight:600}
.summary-date-row input{margin-left:6px}

/* ---- SETTINGS ---- */
.settings-form{max-width:640px}
.form-row{display:flex;gap:24px;margin-bottom:16px;flex-wrap:wrap}
.form-row label{display:flex;flex-direction:column;gap:4px;font-size:.85rem;font-weight:600;color:var(--gray-800)}
.form-row input,.form-row select{padding:8px 12px;border:1.5px solid var(--gray-200);border-radius:6px;font-size:.9rem;width:200px}
.form-row .checkbox{flex-direction:row;align-items:center;gap:8px}

/* ---- POLICIES ---- */
.policy-list{display:flex;flex-direction:column;gap:12px}
.policy-card{background:var(--white);padding:18px 20px;border-radius:8px;border:1px solid var(--gray-100)}
.policy-card .pol-cat{display:inline-block;padding:2px 10px;border-radius:10px;font-size:.7rem;
  font-weight:700;text-transform:uppercase;background:var(--red-500);color:var(--white);margin-left:8px}

/* ---- ANIMATIONS / MISC ---- */
@keyframes fadeIn{from{opacity:0;transform:translateY(8px)}to{opacity:1;transform:none}}
.text-red{color:var(--red-500)}
.text-muted{color:var(--gray-600)}
.mt-12{margin-top:12px}
.flex-between{display:flex;justify-content:space-between;align-items:center}
'@

# ================================================================
# 25  frontend/css/components.css
# ================================================================
Write-File "$root\frontend\css\components.css" @'
.chip{display:inline-block;padding:3px 10px;border-radius:12px;font-size:.75rem;background:var(--gray-100)}
.toast{position:fixed;bottom:24px;right:24px;padding:12px 22px;border-radius:8px;color:#fff;
  font-size:.9rem;z-index:9999;box-shadow:0 4px 16px rgba(0,0,0,.3);animation:fadeIn .25s}
'@

# ================================================================
# 26  frontend/css/responsive.css
# ================================================================
Write-File "$root\frontend\css\responsive.css" @'
@media(max-width:1024px){
  .sidebar{width:64px}
  .sidebar .nav-item span:not(.nav-icon){display:none}
  .sidebar-brand .sidebar-logo,.sidebar-role{display:none}
  .employee-grid,.site-grid{grid-template-columns:1fr}
}
@media(max-width:768px){
  .form-row{flex-direction:column}
  .login-container{width:100%;padding:28px 20px}
}
'@

# ================================================================
# 27  frontend/js/utils.js
# ================================================================
Write-File "$root\frontend\js\utils.js" @'
const $  = (s) => document.querySelector(s);
const $$ = (s) => document.querySelectorAll(s);
const el = (tag, cls, html) => {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (html) e.innerHTML = html;
  return e;
};
const fmtDate = (iso) => {
  if (!iso) return "--";
  const d = new Date(iso);
  return d.toLocaleDateString("en-GB",{day:"2-digit",month:"short",year:"numeric"});
};
const fmtCurrency = (n, cur="EUR") =>
  new Intl.NumberFormat("en",{style:"currency",currency:cur}).format(n);

function toast(msg, type="info") {
  const t = el("div","toast",msg);
  t.style.cssText = `position:fixed;bottom:24px;right:24px;padding:12px 22px;border-radius:8px;
    color:#fff;font-size:.9rem;z-index:9999;
    background:${type==="error"?"#C0392B":"#27ae60"};box-shadow:0 4px 16px rgba(0,0,0,.3);animation:fadeIn .25s`;
  document.body.appendChild(t);
  setTimeout(()=>t.remove(),3200);
}
function showEl(id){document.getElementById(id).classList.remove("hidden")}
function hideEl(id){document.getElementById(id).classList.add("hidden")}
function esc(s){const d=document.createElement("div");d.textContent=s||"";return d.innerHTML}

const TOKEN_KEY="bc_token";
function getToken(){return localStorage.getItem(TOKEN_KEY)}
function setToken(t){localStorage.setItem(TOKEN_KEY,t)}
function clearToken(){localStorage.removeItem(TOKEN_KEY)}
'@

# ================================================================
# 28  frontend/js/api.js
# ================================================================
Write-File "$root\frontend\js\api.js" @'
const API_BASE = window.electronAPI
  ? "http://127.0.0.1:5000/api"
  : "http://127.0.0.1:5000/api";

async function api(path, opts={}) {
  const token = getToken();
  const headers = {"Content-Type":"application/json"};
  if (token) headers["Authorization"] = "Bearer "+token;
  const res = await fetch(API_BASE+path,{...opts,headers:{...headers,...(opts.headers||{})}});
  const text = await res.text();
  const data = text ? JSON.parse(text) : null;
  if (!res.ok) throw new Error((data&&data.error)||res.statusText);
  return data;
}

const Api = {
  firmLogin:    (u,p) => api("/auth/login",{method:"POST",body:JSON.stringify({username:u,password:p})}),
  firmRegister: (d)   => api("/auth/register/firm",{method:"POST",body:JSON.stringify(d)}),
  empRegister:  (d)   => api("/auth/register/employee",{method:"POST",body:JSON.stringify(d)}),
  listFirms:   ()     => api("/firms/"),
  getFirm:     (id)   => api(`/firms/${id}`),
  updateFirm:  (id,d) => api(`/firms/${id}`,{method:"PUT",body:JSON.stringify(d)}),
  listEmployees:(fid) => api(`/employees/${fid}`),
  addEmployee:  (fid,d)=>api(`/employees/${fid}`,{method:"POST",body:JSON.stringify(d)}),
  updateEmployee:(id,d)=>api(`/employees/${id}`,{method:"PUT",body:JSON.stringify(d)}),
  deleteEmployee:(id) =>api(`/employees/${id}`,{method:"DELETE"}),
  addWorkLog:   (eid,d)=>api(`/employees/${eid}/worklog`,{method:"POST",body:JSON.stringify(d)}),
  getWorkLog:   (eid,f,t)=>api(`/employees/${eid}/worklog?from=${f}&to=${t}`),
  listSites:    (fid) => api(`/sites/${fid}`),
  addSite:      (fid,d)=>api(`/sites/${fid}`,{method:"POST",body:JSON.stringify(d)}),
  updateSite:   (id,d) =>api(`/sites/${id}`,{method:"PUT",body:JSON.stringify(d)}),
  deleteSite:   (id)   =>api(`/sites/${id}`,{method:"DELETE"}),
  assignEmp:    (sid,d)=>api(`/sites/${sid}/employees`,{method:"POST",body:JSON.stringify(d)}),
  removeEmp:    (sid,eid)=>api(`/sites/${sid}/employees/${eid}`,{method:"DELETE"}),
  inbox:        (fid)  => api(`/messages/${fid}/inbox`),
  sendMessage:  (d)    => api("/messages/",{method:"POST",body:JSON.stringify(d)}),
  genSummary:   (fid,d)=>api(`/salaries/${fid}/generate`,{method:"POST",body:JSON.stringify(d)}),
  listSummaries:(fid)  => api(`/salaries/${fid}/summaries`),
  delSummary:   (id)   => api(`/salaries/${id}`,{method:"DELETE"}),
  pendingEmps:  (fid)  => api(`/inbox/${fid}/pending`),
  approveEmp:   (id)   => api(`/inbox/${id}/approve`,{method:"PUT"}),
  rejectEmp:    (id)   => api(`/inbox/${id}/reject`,{method:"PUT"}),
  getSettings:  (fid)  => api(`/firms/${fid}/settings`),
  saveSettings: (fid,d)=>api(`/firms/${fid}/settings`,{method:"PUT",body:JSON.stringify(d)}),
  listPolicies: (fid)  => api(`/firms/${fid}/policies`),
  addPolicy:    (fid,d)=>api(`/firms/${fid}/policies`,{method:"POST",body:JSON.stringify(d)}),
  delPolicy:    (fid,id)=>api(`/firms/${fid}/policies/${id}`,{method:"DELETE"}),
  aiChat:       (fid,msg)=>api(`/ai/${fid}/chat`,{method:"POST",body:JSON.stringify({message:msg})}),
};
'@

# ================================================================
# 29  frontend/js/auth.js
# ================================================================
Write-File "$root\frontend\js\auth.js" @'
let currentUser = null;

function showTab(role){
  $$(".tab-content").forEach(t=>t.classList.remove("active"));
  if(role==="firm") showEl("tab-firm-login"); else showEl("tab-employee-login");
  $$(".tab").forEach(t=>t.classList.toggle("active",t.dataset.tab===role));
}
document.querySelectorAll(".login-tabs .tab").forEach(t=>
  t.addEventListener("click",()=>showTab(t.dataset.tab)));

function showRegister(role){
  $$(".tab-content").forEach(t=>t.classList.remove("active"));
  showEl(`tab-${role}-register`);
}

async function handleFirmLogin(){
  const u=$("#f-login-user").value.trim();
  const p=$("#f-login-pass").value;
  const msg=$("#login-msg"); msg.textContent="";
  try{
    const d=await Api.firmLogin(u,p);
    if(d.role!=="firm"){msg.textContent="This account is an employee, not a firm.";msg.className="login-msg error";return}
    setToken(d.token); currentUser=d; enterDashboard(d);
  }catch(e){msg.textContent=e.message||"Login failed";msg.className="login-msg error"}
}

async function handleEmployeeLogin(){
  const u=$("#e-login-user").value.trim();
  const p=$("#e-login-pass").value;
  const msg=$("#login-msg"); msg.textContent="";
  try{
    const d=await Api.firmLogin(u,p);
    if(d.role!=="employee"){msg.textContent="Not an employee account.";msg.className="login-msg error";return}
    setToken(d.token); currentUser=d; toast("Employee logged in");
  }catch(e){msg.textContent=e.message||"Login failed";msg.className="login-msg error"}
}

async function handleFirmRegister(){
  const msg=$("#login-msg"); msg.textContent="";
  const d={
    name:$("#fr-name").value.trim(),
    date_of_founding:$("#fr-date").value,
    cui_cif:$("#fr-cui").value.trim(),
    username:$("#fr-user").value.trim(),
    password:$("#fr-pass").value,
    email:$("#fr-email").value.trim()||null,
    phone:$("#fr-phone").value.trim()||null,
    address:$("#fr-addr").value.trim()||null,
  };
  if(!d.name||!d.date_of_founding||!d.cui_cif||!d.username||!d.password){
    msg.textContent="All * fields are required.";msg.className="login-msg error";return}
  try{
    const r=await Api.firmRegister(d);
    setToken(r.token); currentUser=r; enterDashboard(r); toast("Firm registered!");
  }catch(e){msg.textContent=e.message;msg.className="login-msg error"}
}

async function handleEmployeeRegister(){
  const msg=$("#login-msg"); msg.textContent="";
  const d={
    first_name:$("#er-first").value.trim(),
    surname:$("#er-sure").value.trim(),
    date_of_birth:$("#er-dob").value,
    firm_name:$("#er-firm").value.trim(),
    username:$("#er-user").value.trim(),
    password:$("#er-pass").value,
    email:$("#er-email").value.trim()||null,
  };
  if(!d.first_name||!d.surname||!d.date_of_birth||!d.firm_name||!d.username||!d.password){
    msg.textContent="All * fields are required.";msg.className="login-msg error";return}
  try{
    await Api.empRegister(d);
    msg.textContent="Registration submitted. Awaiting firm approval.";msg.className="login-msg ok";
  }catch(e){msg.textContent=e.message;msg.className="login-msg error"}
}

function logout(){clearToken();currentUser=null;showEl("login-screen");hideEl("dashboard-screen")}

function enterDashboard(user){
  hideEl("login-screen"); showEl("dashboard-screen");
  $("#sidebar-role").textContent = user.role==="firm"?"Firm Admin":"Employee";
  loadInbox(); loadEmployees(); loadSites(); loadPaySummaries(); loadSettings(); loadPolicies();
}
'@

# ================================================================
# 30  frontend/js/dashboard.js
# ================================================================
Write-File "$root\frontend\js\dashboard.js" @'
function switchSection(name){
  $$(".content-section").forEach(s=>s.classList.remove("active"));
  $$(".nav-item").forEach(n=>n.classList.remove("active"));
  const sec=$(`#section-${name}`);
  if(sec) sec.classList.add("active");
  const nav=$(`.nav-item[data-section="${name}"]`);
  if(nav) nav.classList.add("active");
  if(name==="search")    loadFirmDirectory();
  if(name==="employees") loadEmployees();
  if(name==="pay")       loadPaySummaries();
  if(name==="sites")     loadSites();
  if(name==="inbox")     loadInbox();
  if(name==="settings")  loadSettings();
  if(name==="policies")  loadPolicies();
}
'@

# ================================================================
# 31  frontend/js/search.js
# ================================================================
Write-File "$root\frontend\js\search.js" @'
let firmDirectory=[];
let selectedFirmForMsg=null;

async function loadFirmDirectory(){
  try{ firmDirectory=await Api.listFirms(); renderSearchResults(firmDirectory);}catch(e){console.error(e)}
}
function searchFirms(q){
  q=(q||"").trim().toLowerCase();
  if(!q){renderSearchResults(firmDirectory);return}
  renderSearchResults(firmDirectory.filter(f=>
    f.name.toLowerCase().includes(q)||f.cui_cif.toLowerCase().includes(q)));
}
function renderSearchResults(list){
  const c=$("#search-results"); c.innerHTML="";
  if(!list.length){c.innerHTML="<p class='text-muted'>No firms found.</p>";return}
  list.forEach(f=>{
    const card=el("div","search-result-card");
    card.innerHTML=`
      <div>
        <div class="firm-name">${esc(f.name)}</div>
        <div class="firm-cui">CUI/CIF: ${esc(f.cui_cif)} &middot; ${esc(f.email||"--")} &middot; ${esc(f.phone||"--")}</div>
      </div>
      <button class="btn-primary btn-sm" onclick="openMessagePanel(${f.id},\'${esc(f.name)}\')">Message</button>`;
    c.appendChild(card);
  });
}
function openMessagePanel(firmId,name){
  selectedFirmForMsg=firmId; $("#msg-to").textContent=`Send to: ${name}`;
  showEl("message-panel"); $("#msg-subject").focus();
}
function closeMessagePanel(){hideEl("message-panel");selectedFirmForMsg=null}
async function sendMessage(){
  if(!selectedFirmForMsg)return;
  const subject=$("#msg-subject").value.trim();
  const body=$("#msg-body").value.trim();
  if(!subject||!body){toast("Subject and body required","error");return}
  try{
    await Api.sendMessage({sender_firm_id:currentUser.id,receiver_firm_id:selectedFirmForMsg,subject,body});
    toast("Message sent!");
    $("#msg-subject").value=""; $("#msg-body").value=""; closeMessagePanel();
  }catch(e){toast(e.message,"error")}
}
'@

# ================================================================
# 32  frontend/js/ai_chat.js
# ================================================================
Write-File "$root\frontend\js\ai_chat.js" @'
const AI_WELCOME="Welcome to BuildCraft AI - your construction management assistant. "
  + "Ask me about managing sites, employees, salaries, safety protocols, or how to use any feature of this app.";

function renderAIBubble(role,text,time){
  const b=el("div",`ai-bubble ${role}`,`${esc(text)}<div class="bubble-time">${time}</div>`);
  const c=$("#ai-messages"); c.appendChild(b); c.scrollTop=c.scrollHeight; return b;
}
async function sendAIMessage(){
  const input=$("#ai-input"); const msg=input.value.trim();
  if(!msg)return; input.value="";
  renderAIBubble("user",msg,new Date().toLocaleTimeString());
  const typing=renderAIBubble("assistant","Thinking...",""); typing.id="ai-typing";
  try{
    const r=await Api.aiChat(currentUser.id,msg);
    const t=document.getElementById("ai-typing"); if(t)t.remove();
    renderAIBubble("assistant",r.reply,new Date().toLocaleTimeString());
  }catch(e){
    const t=document.getElementById("ai-typing"); if(t)t.remove();
    renderAIBubble("assistant","AI service unavailable. Try again later.","");
  }
}
window.addEventListener("DOMContentLoaded",()=>{
  renderAIBubble("assistant",AI_WELCOME,new Date().toLocaleTimeString());
});
'@

# ================================================================
# 33  frontend/js/employees.js
# ================================================================
Write-File "$root\frontend\js\employees.js" @'
let allEmployees=[];

async function loadEmployees(){
  try{
    allEmployees=await Api.listEmployees(currentUser.id);
    renderEmployeeCards(allEmployees);
  }catch(e){console.error(e)}
}

function renderEmployeeCards(list){
  const grid=$("#employee-cards"); grid.innerHTML="";
  if(!list.length){
    grid.innerHTML="<p class='text-muted'>No employees yet. Click '+ Add Employee' to create one.</p>";
    return;
  }
  list.forEach(emp=>{
    const card=el("div","card"); card.dataset.empId=emp.id;
    card.innerHTML=`
      <div class="flex-between">
        <div class="card-title">${esc(emp.first_name)} ${esc(emp.surname)}</div>
        <span class="card-badge badge-${emp.status}">${emp.status}</span>
      </div>
      <div class="card-field">DOB: <strong>${fmtDate(emp.date_of_birth)}</strong></div>
      <div class="card-field">Email: <strong>${esc(emp.email||"--")}</strong></div>
      <div class="card-field">Phone: <strong>${esc(emp.phone||"--")}</strong></div>
      <div class="card-field">
        Salary Type:
        <span class="card-badge badge-${emp.salary_type}">${emp.salary_type}</span>
        <strong>${fmtCurrency(emp.salary_amount)}</strong>
      </div>
      <div class="card-field">Total Days Worked: <strong>${emp.total_days_worked||0}</strong></div>
      <div class="emp-salary-panel">
        <label>Salary Type</label>
        <select onchange="updateSalaryType(${emp.id},this.value)">
          <option value="daily"   ${emp.salary_type==="daily"  ?"selected":""}>Daily</option>
          <option value="weekly"  ${emp.salary_type==="weekly" ?"selected":""}>Weekly</option>
          <option value="monthly" ${emp.salary_type==="monthly"?"selected":""}>Monthly</option>
        </select>
        <label>Amount (${emp.salary_type})</label>
        <input type="number" step="0.01" value="${emp.salary_amount}" onchange="updateSalaryAmount(${emp.id},this.value)" />
        <div class="emp-days-row">
          <label>Days From</label>
          <input type="date" id="dw-from-${emp.id}" value="2025-01-01" />
          <label>To</label>
          <input type="date" id="dw-to-${emp.id}" value="2025-12-31" />
        </div>
        <button class="btn-secondary btn-sm" onclick="logDays(${emp.id})" style="margin-top:6px">+ Log Days</button>
      </div>
      <div class="flex-between mt-12">
        <button class="btn-secondary btn-sm" onclick="editEmployee(${emp.id})">Edit</button>
        <button class="btn-close btn-sm" onclick="deleteEmployee(${emp.id})">Remove</button>
      </div>`;
    grid.appendChild(card);
  });
}

function openAddEmployee(){
  const first=prompt("First name:");if(!first)return;
  const sure=prompt("Surname:");if(!sure)return;
  const dob=prompt("Date of birth (YYYY-MM-DD):");if(!dob)return;
  const user=prompt("Username:");if(!user)return;
  const pw=prompt("Temporary password:");if(!pw)return;
  const type=prompt("Salary type (daily/weekly/monthly):","daily");
  const amt=parseFloat(prompt("Salary amount:","15.00"))||15;
  Api.addEmployee(currentUser.id,{
    first_name:first,surname:sure,date_of_birth:dob,
    username:user,password:pw,salary_type:type,salary_amount:amt,
  }).then(()=>{toast("Employee added");loadEmployees()}).catch(e=>toast(e.message,"error"));
}

async function updateSalaryType(id,type){
  try{await Api.updateEmployee(id,{salary_type:type});toast("Salary type updated")}catch(e){toast(e.message,"error")}
}
async function updateSalaryAmount(id,amt){
  try{await Api.updateEmployee(id,{salary_amount:parseFloat(amt)});toast("Amount updated")}catch(e){toast(e.message,"error")}
}
async function editEmployee(id){
  const emp=allEmployees.find(e=>e.id===id);if(!emp)return;
  const first=prompt("First name:",emp.first_name);if(first===null)return;
  const sure=prompt("Surname:",emp.surname);
  const email=prompt("Email:",emp.email||"");
  const phone=prompt("Phone:",emp.phone||"");
  try{
    await Api.updateEmployee(id,{first_name:first,surname:sure||emp.surname,
      email:email||null,phone:phone||null});
    toast("Employee updated");loadEmployees();
  }catch(e){toast(e.message,"error")}
}
async function deleteEmployee(id){
  if(!confirm("Remove this employee?"))return;
  try{await Api.deleteEmployee(id);toast("Employee removed");loadEmployees()}catch(e){toast(e.message,"error")}
}
async function logDays(empId){
  const from=$(`#dw-from-${empId}`).value;
  const to=$(`#dw-to-${empId}`).value;
  if(!from||!to){toast("Set date range first","error");return}
  const d=new Date(to),d1=new Date(from);
  const days=Math.round((d-d1)/86400000)+1;
  const promises=[];
  for(let i=0;i<days;i++){
    const ds=new Date(d1);ds.setDate(d1.getDate()+i);
    promises.push(Api.addWorkLog(empId,{work_date:ds.toISOString().slice(0,10),hours_worked:8}));
  }
  await Promise.allSettled(promises);
  toast(`Logged ${days} day(s)`);loadEmployees();
}
'@

# ================================================================
# 34  frontend/js/salaries.js
# ================================================================
Write-File "$root\frontend\js\salaries.js" @'
function openSummaryModal(){
  showEl("summary-modal");
  const list=$("#summary-employee-list");list.innerHTML="";
  allEmployees.forEach(emp=>{
    const row=el("div","card-field");
    row.innerHTML=`<label>
      <input type="checkbox" class="sum-emp" data-id="${emp.id}" checked />
      <strong>${esc(emp.first_name)} ${esc(emp.surname)}</strong>
      <span class="text-muted">(${emp.salary_type}, ${fmtCurrency(emp.salary_amount)})</span>
    </label>`;
    list.appendChild(row);
  });
}
function generateSalarySummary(){
  if(!allEmployees.length){toast("Add employees first","error");return}
  openSummaryModal();
}
function closeSummaryModal(){hideEl("summary-modal")}

async function confirmSummary(){
  const from=$("#sum-from").value;
  const to=$("#sum-to").value;
  if(!from||!to){toast("Select date range","error");return}
  const checked=[...document.querySelectorAll(".sum-emp:checked")];
  if(!checked.length){toast("Select at least one employee","error");return}
  const payload={employees:checked.map(c=>({
    employee_id:parseInt(c.dataset.id),period_start:from,period_end:to}))};
  try{
    const results=await Api.genSummary(currentUser.id,payload);
    toast(`Generated ${results.length} summary(ies). Saved to Employees Pay.`);
    closeSummaryModal();loadPaySummaries();loadEmployees();
  }catch(e){toast(e.message,"error")}
}

async function loadPaySummaries(){
  try{
    const groups=await Api.listSummaries(currentUser.id);
    renderPayAccordions(groups);
  }catch(e){console.error(e)}
}

function renderPayAccordions(groups){
  const c=$("#pay-accordions");c.innerHTML="";
  if(!groups.length){
    c.innerHTML="<p class='text-muted'>No salary summaries yet. Generate one from the Employees section.</p>";
    return;
  }
  groups.forEach(g=>{
    const item=el("div","accordion-item");
    const [ps,pe]=g.period.split("->");
    const totalNet=g.entries.reduce((s,e)=>s+e.net_pay,0);
    item.innerHTML=`
      <div class="accordion-header" onclick="toggleAccordion(this)">
        <span>&#128197; ${fmtDate(ps)} &rarr; ${fmtDate(pe)}
          &nbsp;|&nbsp; ${g.entries.length} employee(s)
          &nbsp;|&nbsp; Total Net: <strong>${fmtCurrency(totalNet)}</strong>
        </span>
        <span class="arrow">&#9654;</span>
      </div>
      <div class="accordion-body">
        <div class="pay-row header">
          <span>Employee</span><span>Type</span>
          <span>Days</span><span>Gross</span>
          <span>Deductions</span><span>Net</span><span></span>
        </div>
        ${g.entries.map(e=>`
          <div class="pay-row">
            <span>${esc(e.employee_name)}</span>
            <span><span class="card-badge badge-${e.salary_type}">${e.salary_type}</span></span>
            <span>${e.days_worked}</span>
            <span>${fmtCurrency(e.gross_pay)}</span>
            <span class="text-red">-${fmtCurrency(e.deductions)}</span>
            <span><strong>${fmtCurrency(e.net_pay)}</strong></span>
            <button class="btn-close btn-sm" onclick="deleteSummaryFn(${e.id})">&#x2715;</button>
          </div>`).join("")}
      </div>`;
    c.appendChild(item);
  });
}
function toggleAccordion(h){
  h.classList.toggle("open");
  h.nextElementSibling.classList.toggle("open");
}
async function deleteSummaryFn(id){
  if(!confirm("Delete this summary entry?"))return;
  try{await Api.delSummary(id);toast("Summary deleted");loadPaySummaries()}catch(e){toast(e.message,"error")}
}
'@

# ================================================================
# 35  frontend/js/sites.js
# ================================================================
Write-File "$root\frontend\js\sites.js" @'
let allSites=[];
let editingSiteId=null;

async function loadSites(){
  try{allSites=await Api.listSites(currentUser.id);renderSiteCards(allSites)}catch(e){console.error(e)}
}

function renderSiteCards(list){
  const g=$("#site-cards");g.innerHTML="";
  if(!list.length){g.innerHTML="<p class='text-muted'>No sites yet. Click '+ New Site' to add one.</p>";return}
  list.forEach(s=>{
    const card=el("div","card site-card");
    card.innerHTML=`
      <div class="flex-between">
        <div class="card-title">&#127959; ${esc(s.name)}</div>
        <span class="card-badge badge-${s.status}">${s.status}</span>
      </div>
      <div class="card-field">&#128205; Location: <strong>${esc(s.location)}</strong></div>
      <div class="card-field">Partners: <strong>${esc(s.partners||"--")}</strong></div>
      <div class="card-field">Start: ${fmtDate(s.start_date)} &middot; End: ${fmtDate(s.end_date)}</div>
      ${s.description?`<div class="card-field">${esc(s.description)}</div>`:""}
      <div class="site-employees">
        <strong>Assigned Employees:</strong>
        <div>
          ${(s.employees||[]).map(eid=>{
            const emp=allEmployees.find(e=>e.id===eid);
            return emp
              ?`<span class="site-emp-chip" onclick="removeEmpFromSite(${s.id},${eid})" title="Click to remove">${esc(emp.first_name)} ${esc(emp.surname)}</span>`
              :"";
          }).join("")||"<span class='text-muted'>None</span>"}
        </div>
        <div class="mt-12">
          <label class="text-muted" style="font-size:.8rem">Assign employee:</label>
          <select id="assign-sel-${s.id}" onchange="assignEmpToSite(${s.id},this.value)">
            <option value="">-- Select --</option>
            ${allEmployees.filter(e=>!s.employees?.includes(e.id)).map(e=>
              `<option value="${e.id}">${esc(e.first_name)} ${esc(e.surname)}</option>`).join("")}
          </select>
        </div>
      </div>
      <div class="flex-between mt-12">
        <button class="btn-secondary btn-sm" onclick="openEditSite(${s.id})">Edit</button>
        <button class="btn-close btn-sm" onclick="deleteSiteFn(${s.id})">Delete</button>
      </div>`;
    g.appendChild(card);
  });
}

function openAddSite(){
  editingSiteId=null;
  $("#site-modal-title").textContent="New Site";
  $("#site-name").value="";$("#site-location").value="";
  $("#site-partners").value="";$("#site-start").value="";
  $("#site-end").value="";$("#site-status").value="planned";$("#site-desc").value="";
  showEl("site-modal");
}
function openEditSite(id){
  const s=allSites.find(x=>x.id===id);if(!s)return;
  editingSiteId=id;
  $("#site-modal-title").textContent="Edit Site";
  $("#site-name").value=s.name;$("#site-location").value=s.location;
  $("#site-partners").value=s.partners||"";$("#site-start").value=s.start_date||"";
  $("#site-end").value=s.end_date||"";$("#site-status").value=s.status;
  $("#site-desc").value=s.description||"";showEl("site-modal");
}
function closeSiteModal(){hideEl("site-modal")}

async function saveSite(){
  const d={
    name:$("#site-name").value.trim(),location:$("#site-location").value.trim(),
    partners:$("#site-partners").value.trim(),
    start_date:$("#site-start").value||null,end_date:$("#site-end").value||null,
    status:$("#site-status").value,description:$("#site-desc").value.trim(),
  };
  if(!d.name||!d.location){toast("Name and Location required","error");return}
  try{
    if(editingSiteId){await Api.updateSite(editingSiteId,d);toast("Site updated")}
    else{await Api.addSite(currentUser.id,d);toast("Site created")}
    closeSiteModal();loadSites();
  }catch(e){toast(e.message,"error")}
}
async function deleteSiteFn(id){
  if(!confirm("Delete this site?"))return;
  try{await Api.deleteSite(id);toast("Site deleted");loadSites()}catch(e){toast(e.message,"error")}
}
async function assignEmpToSite(siteId,empId){
  if(!empId)return;
  const role=prompt("Role on this site:","Worker");
  try{await Api.assignEmp(siteId,{employee_id:parseInt(empId),role:role||"Worker"});
    toast("Employee assigned");loadSites()}catch(e){toast(e.message,"error")}
}
async function removeEmpFromSite(siteId,empId){
  if(!confirm("Remove employee from site?"))return;
  try{await Api.removeEmp(siteId,empId);toast("Employee removed from site");loadSites()}catch(e){toast(e.message,"error")}
}
'@

# ================================================================
# 36  frontend/js/inbox.js
# ================================================================
Write-File "$root\frontend\js\inbox.js" @'
async function loadInbox(){
  try{
    const pending=await Api.pendingEmps(currentUser.id);
    const badge=$("#inbox-badge");
    if(pending.length){badge.textContent=pending.length;badge.style.display="inline-block"}
    else{badge.style.display="none"}
    renderInbox(pending);
  }catch(e){console.error(e)}
}
function renderInbox(list){
  const c=$("#inbox-list");c.innerHTML="";
  if(!list.length){c.innerHTML="<p class='text-muted'>No pending employee requests.</p>";return}
  list.forEach(e=>{
    const card=el("div","inbox-card");
    card.innerHTML=`
      <div>
        <strong>${esc(e.first_name)} ${esc(e.surname)}</strong>
        <div class="text-muted" style="font-size:.82rem">
          DOB: ${fmtDate(e.date_of_birth)} &middot; ${esc(e.email||"--")} &middot; ${esc(e.phone||"--")}
        </div>
        <span class="card-badge badge-pending">Pending Approval</span>
      </div>
      <div style="display:flex;gap:8px">
        <button class="btn-primary btn-sm" onclick="approveEmp(${e.id})">&#10003; Approve</button>
        <button class="btn-close btn-sm" onclick="rejectEmp(${e.id})">&#x2715; Reject</button>
      </div>`;
    c.appendChild(card);
  });
}
async function approveEmp(id){
  try{await Api.approveEmp(id);toast("Employee approved");loadInbox()}catch(e){toast(e.message,"error")}
}
async function rejectEmp(id){
  try{await Api.rejectEmp(id);toast("Employee rejected");loadInbox()}catch(e){toast(e.message,"error")}
}
'@

# ================================================================
# 37  frontend/js/settings.js
# ================================================================
Write-File "$root\frontend\js\settings.js" @'
async function loadSettings(){
  try{
    const s=await Api.getSettings(currentUser.id);
    const f=$("#settings-form");
    f.tax_rate.value=s.tax_rate||19;
    f.social_security_rate.value=s.social_security_rate||6;
    f.currency.value=s.currency||"EUR";
    f.working_hours_per_day.value=s.working_hours_per_day||8;
    f.overtime_rate.value=s.overtime_rate||1.5;
    f.data_retention_days.value=s.data_retention_days||365;
    f.theme.value=s.theme||"red_dark";
    f.notifications_enabled.checked=s.notifications_enabled!==false;
  }catch(e){console.error(e)}
}
async function saveSettings(ev){
  ev.preventDefault();
  const f=ev.target;
  const d={
    tax_rate:parseFloat(f.tax_rate.value),
    social_security_rate:parseFloat(f.social_security_rate.value),
    currency:f.currency.value,
    working_hours_per_day:parseFloat(f.working_hours_per_day.value),
    overtime_rate:parseFloat(f.overtime_rate.value),
    data_retention_days:parseInt(f.data_retention_days.value),
    theme:f.theme.value,
    notifications_enabled:f.notifications_enabled.checked,
  };
  try{await Api.saveSettings(currentUser.id,d);toast("Settings saved")}catch(e){toast(e.message,"error")}
}

async function openAddPolicy(){
  showEl("policy-modal");
  $("#pol-title").value="";$("#pol-body").value="";$("#pol-cat").value="safety";
}
function closePolicyModal(){hideEl("policy-modal")}
async function savePolicy(){
  const d={
    title:$("#pol-title").value.trim(),
    body:$("#pol-body").value.trim(),
    category:$("#pol-cat").value,
  };
  if(!d.title||!d.body){toast("Title and body required","error");return}
  try{await Api.addPolicy(currentUser.id,d);toast("Policy saved");closePolicyModal();loadPolicies()}
  catch(e){toast(e.message,"error")}
}
async function loadPolicies(){
  try{
    const list=await Api.listPolicies(currentUser.id);
    const c=$("#policy-list");c.innerHTML="";
    if(!list.length){c.innerHTML="<p class='text-muted'>No policies yet.</p>";return}
    list.forEach(p=>{
      const card=el("div","policy-card");
      card.innerHTML=`
        <strong>${esc(p.title)}</strong>
        <span class="pol-cat">${esc(p.category)}</span>
        <p style="margin-top:8px;font-size:.88rem;color:var(--gray-600)">${esc(p.body)}</p>
        <button class="btn-close btn-sm" style="margin-top:10px" onclick="delPolicyFn(${p.id})">Delete</button>`;
      c.appendChild(card);
    });
  }catch(e){console.error(e)}
}
async function delPolicyFn(id){
  if(!confirm("Delete this policy?"))return;
  try{await Api.delPolicy(currentUser.id,id);toast("Policy deleted");loadPolicies()}catch(e){toast(e.message,"error")}
}
'@

# ================================================================
# 38  frontend/js/app.js
# ================================================================
Write-File "$root\frontend\js\app.js" @'
window.addEventListener("DOMContentLoaded",()=>{
  if(getToken()){
    currentUser={role:"firm",id:1};
    enterDashboard(currentUser);
  }
});
document.addEventListener("dragstart",e=>e.preventDefault());
'@

# ================================================================
# 39  frontend/assets/logo.svg
# ================================================================
Write-File "$root\frontend\assets\logo.svg" @'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <rect width="64" height="64" rx="12" fill="#8B0000"/>
  <text x="32" y="28" text-anchor="middle" font-size="22" font-weight="900" fill="#fff" font-family="sans-serif">B</text>
  <text x="32" y="52" text-anchor="middle" font-size="12" font-weight="700" fill="#E74C3C" font-family="sans-serif">RAFT</text>
</svg>
'@

# ================================================================
# 40  README.md
# ================================================================
Write-File "$root\README.md" @'
# BuildCraft - Construction Company Management

## Setup

### 1. Database
Install MySQL 8+, then:
    cd database
    mysql -u root -p < schema.sql

### 2. Backend (Python)
    cd backend
    pip install -r requirements.txt
    # edit .env with your MySQL credentials
    python init_db.py
    python app.py
    -> API on http://127.0.0.1:5000

### 3. Frontend (Electron desktop)
    cd frontend
    npm install
    npm start

### 4. Web access
Open http://127.0.0.1:5000 or serve the frontend folder with any static server.

## Features
- Firm & employee auth with approval workflow
- Search & inter-firm messaging
- AI construction assistant
- Employee cards with salary type + work logging
- Salary summary generation -> Employees Pay accordions
- Site management with employee assignment
- Inbox for pending approvals
- Settings (tax, SS, currency, overtime, theme)
- Policies (safety, employment, privacy, general)
- Red / dark-red / white theme
- Cross-platform: Windows, macOS, Linux (Electron + Web)
'@

# ================================================================
# 41  start.sh  (Linux / macOS)
# ================================================================
Write-File "$root\start.sh" @'
#!/usr/bin/env bash
set -e
echo "=== BuildCraft - starting ==="

# 1. backend
cd David/backend
pip install -r requirements.txt
python init_db.py
echo "Starting Flask API on port 5000..."
python app.py &
BACKEND_PID=$!

# 2. frontend
cd ../frontend
npm install
npm start

wait $BACKEND_PID
'@

# ================================================================
# 42  start.bat  (Windows)
# ================================================================
Write-File "$root\start.bat" @'
@echo off
echo === BuildCraft - starting ===

cd David\backend
pip install -r requirements.txt
python init_db.py
start "BuildCraft-API" python app.py
timeout /t 3 /nobreak >nul

cd ..\frontend
call npm install
call npm start
'@

# ================================================================
Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  David/ folder is ready."                    -ForegroundColor Green
Write-Host "  Next steps:"                                 -ForegroundColor Green
Write-Host "" -ForegroundColor Green
Write-Host "  1. Install MySQL 8+ and run:"               -ForegroundColor Cyan
Write-Host "     mysql -u root -p < David/database/schema.sql" -ForegroundColor Cyan
Write-Host ""
Write-Host "  2. Start the backend:"                       -ForegroundColor Cyan
Write-Host "     cd David/backend"                         -ForegroundColor Cyan
Write-Host "     pip install -r requirements.txt"          -ForegroundColor Cyan
Write-Host "     python init_db.py"                        -ForegroundColor Cyan
Write-Host "     python app.py"                            -ForegroundColor Cyan
Write-Host ""
Write-Host "  3. Start the desktop app:"                   -ForegroundColor Cyan
Write-Host "     cd David/frontend"                        -ForegroundColor Cyan
Write-Host "     npm install"                              -ForegroundColor Cyan
Write-Host "     npm start"                                -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Green
'@

# End of PowerShell script
'@
'@

# ── (The last two single-quotes close the outer heredoc if any.)
# ──

</script>

