import re,os,sys
if len(sys.argv)!=2: sys.exit("Usage: python3 build_constructo.py <your-setup-script>")
out=os.path.expanduser('~/Constructo/constructo')
if os.path.exists(out): sys.exit(out+" already exists. Rename or remove it first.")
t=open(sys.argv[1],encoding='utf-8-sig').read().replace('\r\n','\n')
F={p.replace('\\','/'):c+'\n' for p,c in re.findall(r'^Write-File "\$root\\([^"]+)" @\'\n(.*?)\n\'@$',t,re.M|re.S)}
F['backend/services/__init__.py']=''
if len(F)<35: sys.exit(f"Only found {len(F)} files. Is this the full setup script?")
def sub(f,a,b,n=1):
    assert a in F[f],(f,a); F[f]=F[f].replace(a,b) if n==0 else F[f].replace(a,b,n)
del F['start.bat']
# auth: signed tokens + ownership
s=F['backend/routes/auth.py']
a=s.index('def _make_token'); b=s.index('@auth_bp.post("/register/firm")')
s=s[:a]+'''def _signer():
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

'''+s[b:]
F['backend/routes/auth.py']=s
sub('backend/routes/auth.py','from flask import Blueprint, request, jsonify, g\nfrom models import db, Firm, Employee, AIChatLog\nfrom datetime import datetime\nimport uuid',
'from functools import wraps\nfrom datetime import datetime\nfrom flask import Blueprint, request, jsonify, g, current_app\nfrom itsdangerous import URLSafeTimedSerializer, BadData\nfrom models import db, Firm, Employee, Site, Policy, Message, SalarySummary')
sub('backend/routes/auth.py','return jsonify(id=firm.id, token=_make_token(firm), **firm.to_dict()), 201','return jsonify(role="firm", token=_make_token(firm), **firm.to_dict()), 201')
sub('backend/routes/auth.py','firm_name=firm_name, firm_id=emp.firm_id)','firm_name=firm_name)')
# get_or_404
for f in [k for k in F if k.startswith('backend/routes/')]:
    F[f]=re.sub(r'\b(Firm|Employee|Site|Message)\.get_or_404\(',r'\1.query.get_or_404(',F[f])
# body ids must belong to the firm
sub('backend/routes/messages.py','from flask import Blueprint, request, jsonify','from flask import Blueprint, request, jsonify, g')
sub('backend/routes/messages.py','sender_firm_id=d["sender_firm_id"]','sender_firm_id=g.firm_id')
sub('backend/routes/salaries.py','emp = Employee.query.get_or_404(eid)\n','emp = Employee.query.filter_by(id=eid, firm_id=firm_id).first_or_404()\n')
sub('backend/routes/sites.py','    se = SiteEmployee(site_id','    Employee.query.filter_by(id=d["employee_id"], firm_id=g.firm_id).first_or_404()\n    se = SiteEmployee(site_id')
sub('backend/routes/sites.py','    for k in ("name","location","partners","status","description"):\n','''    for k in ("start_date","end_date"):
        if k in d:
            setattr(s, k, datetime.strptime(d[k], "%Y-%m-%d").date() if d[k] else None)
    for k in ("name","location","partners","status","description"):
''')
sub('backend/models.py','backref="site", lazy="dynamic")','backref="site", lazy="dynamic", cascade="all, delete-orphan")')
sub('backend/routes/employees.py','db.func.count(WorkLog.id)','db.func.count(db.func.distinct(WorkLog.work_date))')
# database / server
F['backend/init_db.py']=F['backend/init_db.py'].replace('        database=os.getenv("DB_NAME","buildcraft_db"),\n','')
sub('backend/requirements.txt','mysql-connector-python==9.0.0\n','cryptography\n')
sub('backend/.env','mysql+mysqlconnector','mysql+pymysql')
sub('backend/app.py','port=5000, debug=True','port=5001, debug=False')
sub('backend/app.py','host="0.0.0.0"','host="127.0.0.1"')
F['frontend/js/api.js']=F['frontend/js/api.js'].replace(':5000',':5001')
# frontend
sub('frontend/js/auth.js','if(role==="firm") showEl("tab-firm-login"); else showEl("tab-employee-login");','$(`#tab-${role}-login`).classList.add("active");')
sub('frontend/js/auth.js','showEl(`tab-${role}-register`);','$(`#tab-${role}-register`).classList.add("active");')
sub('frontend/js/auth.js','toast("Employee logged in")','msg.textContent="Signed in. The employee view is not built yet.";msg.className="login-msg ok"')
sub('frontend/js/auth.js','clearToken();currentUser=null;','clearToken();localStorage.removeItem("constructo_user");location.reload();')
sub('frontend/js/auth.js','hideEl("login-screen"); showEl("dashboard-screen");','localStorage.setItem("constructo_user",JSON.stringify(user));\n  hideEl("login-screen"); showEl("dashboard-screen");\n  loadFirmDirectory();')
sub('frontend/js/app.js','currentUser={role:"firm",id:1};','currentUser=JSON.parse(localStorage.getItem("constructo_user")||"null");\n    if(!currentUser)return;')
sub('frontend/js/api.js','  if (!res.ok)','  if (res.status === 401 && token) logout();\n  if (!res.ok)')
sub('frontend/js/search.js',"openMessagePanel(${f.id},\\'${esc(f.name)}\\')",'openMessagePanel(${f.id})')
sub('frontend/js/search.js','function openMessagePanel(firmId,name){','function openMessagePanel(firmId){\n  const name=firmDirectory.find(f=>f.id===firmId)?.name||"";')
# Electron has no prompt()
F['frontend/js/utils.js']+='''
// Electron does not support window.prompt(), so this replaces it.
function ask(label, value="") {
  return new Promise(resolve => {
    const box = el("div", "modal", `<div class="modal-content"><h3></h3><input>
      <button class="btn-primary">OK</button><button class="btn-close">Cancel</button></div>`);
    box.querySelector("h3").textContent = label;
    const input = box.querySelector("input");
    input.value = value;
    const done = result => { box.remove(); resolve(result); };
    box.querySelector(".btn-primary").onclick = () => done(input.value);
    box.querySelector(".btn-close").onclick = () => done(null);
    input.onkeydown = e => { if (e.key === "Enter") done(input.value); if (e.key === "Escape") done(null); };
    document.body.appendChild(box);
    input.focus();
  });
}
'''
for f in ('frontend/js/employees.js','frontend/js/sites.js'):
    F[f]=re.sub(r'\bprompt\(',"await ask(",F[f])
sub('frontend/js/employees.js','function openAddEmployee','async function openAddEmployee')
sub('frontend/js/employees.js','const d=new Date(to),d1','const d=new Date(to),d1')
sub('frontend/js/employees.js','ds.setDate(d1.getDate()+i)','ds.setUTCDate(d1.getUTCDate()+i)')
sub('frontend/js/employees.js','value="2025-01-01"','value="${new Date().toISOString().slice(0,10)}"')
sub('frontend/js/employees.js','value="2025-12-31"','value="${new Date().toISOString().slice(0,10)}"')
del F['start.sh']
F['start.sh']='''#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/backend"
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python init_db.py
python app.py &
trap "kill $!" EXIT
cd ../frontend
npm install
npm start
'''
F['.gitignore']='.env\n.venv/\nnode_modules/\n__pycache__/\ndist/\n'
F['README.md']='''# Constructo

Construction company management: Electron desktop app, Flask API, MySQL.

## Run on macOS
1. Install Python 3.10+, Node.js and MySQL 8+, and start MySQL.
2. The app expects the MySQL `root` password to be `1234` (see `backend/.env`).
3. In Terminal: `cd /Users/david/Constructo/constructo && bash start.sh`

The API runs on http://127.0.0.1:5001.

## Not built yet
- Employee dashboard (employees can register and sign in only)
- Screen for reading messages received from other firms
- White theme (the setting is saved but has no effect)
'''
# MySQL password + random secret key
import secrets
sub('backend/.env','DB_PASS=root','DB_PASS=1234')
sub('backend/.env','root:root@','root:1234@')
sub('backend/.env','buildcraft-david-2025-change-me',secrets.token_hex(32))
sub('backend/config.py','root:root@','root:1234@')
# name + colour
reps=[('BUILD<span>RAFT</span>','CONSTRUC<span>TO</span>'),('BuildCraft','Constructo'),('buildcraft','constructo'),('bc_token','constructo_token'),
('#C0392B','#7d2020'),('#A93226','#681a1a'),('#8B0000','#7d2020'),('#5C0000','#4f1414'),('#1a0000','#240909'),('#E74C3C','#e9a5a5'),('rgba(139,0,0','rgba(125,32,32'),('rgba(26,0,0','rgba(36,9,9')]
for f in F:
    for a,b in reps: F[f]=F[f].replace(a,b)
F['frontend/assets/logo.svg']='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="12" fill="#7d2020"/><text x="32" y="44" text-anchor="middle" font-size="34" font-weight="900" fill="#fff" font-family="sans-serif">C</text></svg>\n'
F['frontend/css/main.css']+='.badge{background:#b83232}\n'
for f,c in F.items():
    p=os.path.join(out,f); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(c)
print(f"Created {len(F)} files in {out}")
