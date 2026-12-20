from decimal import Decimal, ROUND_HALF_UP

from flask import Blueprint, jsonify

from models import db, Employee, WorkLog, SalarySummary, FirmSetting
from ._util import json_body, text, parse_date
from .auth import _auth_required

salaries_bp = Blueprint("salaries", __name__)

CENT = Decimal("0.01")
MAX_EMPLOYEES_PER_RUN = 500


def _money(x: Decimal) -> Decimal:
    return x.quantize(CENT, rounding=ROUND_HALF_UP)


def _calc_pay(emp, days_worked, firm_id):
    """Daily = rate x days;  Weekly = rate x days/7;  Monthly = rate x days/30.
    Decimal arithmetic so money never picks up float rounding errors."""
    settings = FirmSetting.query.filter_by(firm_id=firm_id).first()
    tax_rate = Decimal(settings.tax_rate) / 100 if settings else Decimal("0.19")
    ss_rate = Decimal(settings.social_security_rate) / 100 if settings else Decimal("0.06")
    rate = Decimal(emp.salary_amount or 0)
    days = Decimal(days_worked)
    if emp.salary_type == "daily":
        gross = rate * days
    elif emp.salary_type == "weekly":
        gross = rate * days / 7
    else:
        gross = rate * days / 30
    gross = _money(gross)
    deductions = _money(gross * (tax_rate + ss_rate))
    return gross, gross - deductions, deductions


@salaries_bp.post("/<int:firm_id>/generate")
@_auth_required
def generate_summary(firm_id):
    d = json_body()
    items = d.get("employees")
    if not isinstance(items, list) or not items:
        raise ValueError("employees must be a non-empty list")
    if len(items) > MAX_EMPLOYEES_PER_RUN:
        raise ValueError(f"Too many employees in one run (max {MAX_EMPLOYEES_PER_RUN})")

    results = []
    for item in items:
        if not isinstance(item, dict):
            raise ValueError("Each entry in employees must be an object")
        eid = item["employee_id"]
        p_start = parse_date(item.get("period_start"), "period_start")
        p_end = parse_date(item.get("period_end"), "period_end")
        if p_end < p_start:
            raise ValueError("period_end must not be before period_start")
        emp = Employee.query.filter_by(id=eid, firm_id=firm_id).first_or_404()
        days = db.session.query(db.func.count(db.func.distinct(WorkLog.work_date))).filter(
            WorkLog.employee_id == eid,
            WorkLog.work_date >= p_start,
            WorkLog.work_date <= p_end,
        ).scalar() or 0
        gross, net, ded = _calc_pay(emp, days, firm_id)
        s = SalarySummary(
            firm_id=firm_id, employee_id=eid,
            period_start=p_start, period_end=p_end,
            days_worked=days, salary_type=emp.salary_type,
            gross_pay=gross, net_pay=net, deductions=ded,
            notes=text(item, "notes", required=False, max_len=5000, default=""),
        )
        db.session.add(s)
        results.append(s)
    db.session.commit()
    return jsonify([s.to_dict() for s in results]), 201


@salaries_bp.get("/<int:firm_id>/summaries")
@_auth_required
def list_summaries(firm_id):
    summaries = (SalarySummary.query.filter_by(firm_id=firm_id)
                 .order_by(SalarySummary.period_start.desc(), SalarySummary.id).all())
    names = {e.id: e for e in Employee.query.filter_by(firm_id=firm_id).all()}  # one query, not one per row
    groups = {}
    for s in summaries:
        key = f"{s.period_start.isoformat()}->{s.period_end.isoformat()}"
        groups.setdefault(key, []).append(s)
    out = []
    for period, items in groups.items():
        rows = []
        for s in items:
            emp = names.get(s.employee_id)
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
    db.session.delete(db.session.get(SalarySummary, sum_id))
    db.session.commit()
    return jsonify(ok=True)
