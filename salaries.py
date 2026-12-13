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
        emp = Employee.query.filter_by(id=eid, firm_id=firm_id).first_or_404()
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
