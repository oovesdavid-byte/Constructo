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
