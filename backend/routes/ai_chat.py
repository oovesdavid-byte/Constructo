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
    return ("I'm Constructo AI. I can help with: adding employees, generating "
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
