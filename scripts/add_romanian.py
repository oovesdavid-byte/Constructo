import os, sys
root = os.path.expanduser("~/Constructo/constructo/frontend")
JS = r'''const LANG = localStorage.getItem("constructo_lang") || "ro";
document.documentElement.lang = LANG;
(() => {
const list = `Construction Company Management|Administrarea firmelor de construcții
Firm|Firmă
Employee|Angajat
Firm Login|Autentificare firmă
Employee Login|Autentificare angajat
Sign In|Conectează-te
New firm?|Firmă nouă?
New employee?|Angajat nou?
Register|Înregistrează-te
Register Firm|Înregistrare firmă
Register Employee|Înregistrare angajat
Username / CUI-CIF|Nume de utilizator
Username|Nume de utilizator
Username *|Nume de utilizator *
Password|Parolă
Password *|Parolă *
Firm Name *|Denumirea firmei *
CUI / CIF *|CUI / CIF *
Email|E-mail
Email:|E-mail:
Phone|Telefon
Phone:|Telefon:
Address|Adresă
First Name *|Prenume *
Surname *|Nume de familie *
Firm Name Working At *|Firma la care lucrezi *
Search|Căutare
AI Chat|Asistent AI
Employees|Angajați
Employees Pay|Salarii
Sites|Șantiere
Inbox|Cereri
Settings|Setări
Policies|Regulamente
Logout|Deconectare
Firm Admin|Administrator firmă
Firm Directory & Messaging|Lista firmelor și mesaje
Search firms by name or CUI/CIF...|Caută firme după nume sau CUI/CIF...
Subject|Subiect
Message...|Mesajul tău...
Message|Trimite mesaj
Send|Trimite
No firms found.|Nu am găsit nicio firmă.
Constructo AI Assistant|Asistentul AI Constructo
Ask about construction, employees, sites, salaries...|Întreabă despre angajați, șantiere, salarii...
Thinking...|Se gândește...
AI service unavailable. Try again later.|Asistentul nu este disponibil. Încearcă mai târziu.
+ Add Employee|+ Adaugă angajat
Salary Summary|Stat de plată
Generate Salary Summary|Generează statul de plată
From|De la
To|Până la
Generate & Save|Generează și salvează
Cancel|Anulează
No employees yet. Click '+ Add Employee' to create one.|Nu există angajați. Apasă „+ Adaugă angajat”.
DOB:|Data nașterii:
Salary Type:|Tip salariu:
Salary Type|Tip salariu
Total Days Worked:|Total zile lucrate:
Amount (daily)|Sumă (pe zi)
Amount (weekly)|Sumă (pe săptămână)
Amount (monthly)|Sumă (pe lună)
Daily|Zilnic
Weekly|Săptămânal
Monthly|Lunar
daily|zilnic
weekly|săptămânal
monthly|lunar
Days From|Zile de la
+ Log Days|+ Pontează zilele
Edit|Editează
Remove|Elimină
Delete|Șterge
All generated salary summaries appear here as expandable accordions.|Aici apar toate statele de plată generate.
No salary summaries yet. Generate one from the Employees section.|Nu există state de plată. Generează unul din secțiunea Angajați.
Type|Tip
Days|Zile
Gross|Brut
Deductions|Rețineri
Net|Net
Construction Sites|Șantiere
+ New Site|+ Șantier nou
New Site|Șantier nou
Edit Site|Editează șantierul
Site Name *|Numele șantierului *
Location *|Locația *
Location:|Locație:
Partners (comma-separated)|Parteneri (separați prin virgulă)
Partners:|Parteneri:
Planned|Planificat
Active|În lucru
Completed|Finalizat
On Hold|Suspendat
planned|planificat
active|activ
completed|finalizat
on_hold|suspendat
pending|în așteptare
approved|aprobat
rejected|respins
inactive|inactiv
Description / Notes|Descriere / Observații
Save Site|Salvează șantierul
No sites yet. Click '+ New Site' to add one.|Nu există șantiere. Apasă „+ Șantier nou”.
Assigned Employees:|Angajați alocați:
None|Niciunul
Assign employee:|Alocă un angajat:
-- Select --|-- Alege --
Inbox - Pending Employee Approvals|Cereri de înscriere de la angajați
No pending employee requests.|Nu există cereri în așteptare.
Pending Approval|În așteptarea aprobării
Approve|Aprobă
Reject|Respinge
Tax Rate (%)|Impozit (%)
Social Security (%)|Contribuții sociale (%)
Currency|Monedă
Working Hours / Day|Ore de lucru pe zi
Overtime Rate x|Coeficient ore suplimentare
Data Retention (days)|Păstrarea datelor (zile)
Theme|Temă
Red / Dark|Roșu / Închis
White|Alb
Notifications|Notificări
Save Settings|Salvează setările
+ Add Policy|+ Adaugă regulament
New Policy|Regulament nou
Title|Titlu
Policy text...|Textul regulamentului...
Safety|Siguranță
Employment|Angajare
Privacy|Confidențialitate
General|General
safety|siguranță
employment|angajare
privacy|confidențialitate
general|general
Save|Salvează
No policies yet.|Nu există regulamente.
OK|OK
First name:|Prenume:
Surname:|Nume de familie:
Date of birth (YYYY-MM-DD):|Data nașterii (AAAA-LL-ZZ):
Username:|Nume de utilizator:
Temporary password:|Parolă temporară:
Salary type (daily/weekly/monthly):|Tip salariu (daily = zilnic, weekly = săptămânal, monthly = lunar):
Salary amount:|Suma salariului:
Role on this site:|Funcția pe acest șantier:
Remove this employee?|Elimini acest angajat?
Delete this summary entry?|Ștergi această înregistrare?
Delete this site?|Ștergi acest șantier?
Remove employee from site?|Elimini angajatul de pe șantier?
Delete this policy?|Ștergi acest regulament?
All * fields are required.|Completează toate câmpurile marcate cu *.
Login failed|Autentificarea a eșuat
Invalid credentials|Nume de utilizator sau parolă greșită
Account pending approval by firm.|Contul așteaptă aprobarea firmei.
This account is an employee, not a firm.|Acesta este un cont de angajat, nu de firmă.
Not an employee account.|Acesta nu este un cont de angajat.
Signed in. The employee view is not built yet.|Te-ai conectat. Zona pentru angajați nu este încă disponibilă.
Registration submitted. Awaiting firm approval.|Cererea a fost trimisă. Așteaptă aprobarea firmei.
CUI/CIF already registered|Acest CUI/CIF este deja înregistrat
Username already taken|Numele de utilizator este deja folosit
Firm not found|Firma nu a fost găsită
Failed to fetch|Nu se poate contacta serverul
Unauthorized|Sesiune expirată
Firm registered!|Firmă înregistrată!
Message sent!|Mesaj trimis!
Subject and body required|Completează subiectul și mesajul
Employee added|Angajat adăugat
Employee updated|Angajat actualizat
Employee removed|Angajat eliminat
Salary type updated|Tip salariu actualizat
Amount updated|Sumă actualizată
Set date range first|Alege mai întâi perioada
Add employees first|Adaugă mai întâi angajați
Select date range|Alege perioada
Select at least one employee|Alege cel puțin un angajat
Summary deleted|Înregistrare ștearsă
Site updated|Șantier actualizat
Site created|Șantier creat
Site deleted|Șantier șters
Name and Location required|Completează numele și locația
Employee assigned|Angajat alocat
Employee removed from site|Angajat eliminat de pe șantier
Employee approved|Angajat aprobat
Employee rejected|Angajat respins
Settings saved|Setări salvate
Policy saved|Regulament salvat
Policy deleted|Regulament șters
Title and body required|Completează titlul și textul`;
const D = Object.fromEntries(list.split("\n").map(l => l.split("|")));
const long = {
"Welcome to Constructo AI":"Bun venit la Constructo AI! Întreabă-mă despre șantiere, angajați, salarii, protecția muncii sau folosirea aplicației.",
"Go to the Employees":"Intră la Angajați și apasă „+ Adaugă angajat”. Completează datele, alege tipul de salariu și suma.",
"Salary summaries are":"Statele de plată se generează din Angajați, cu butonul „Stat de plată”. Calcul: zilnic = sumă × zile; săptămânal = sumă × zile / 7; lunar = sumă × zile / 30.",
"Open the Sites":"Intră la Șantiere și apasă „+ Șantier nou”. După salvare poți aloca angajați.",
"The Inbox section":"În secțiunea Cereri aprobi sau respingi angajații care s-au înscris la firma ta.",
"The Search section":"În secțiunea Căutare găsești alte firme după nume sau CUI/CIF și le poți trimite mesaje.",
"On any construction":"Echipamentul de protecție (cască, bocanci, mănuși, vestă reflectorizantă) este obligatoriu. Fă instructaje zilnice, verifică schela înainte de fiecare tură și raportează imediat incidentele.",
"Overtime =":"Plata orelor suplimentare = tariful orar × coeficientul din Setări (implicit 1,5).",
"Firms register":"Firmele se înregistrează cu denumirea, data înființării, CUI/CIF și un cont. Angajații se înregistrează și așteaptă aprobarea firmei.",
"The Settings section":"În Setări configurezi impozitul, contribuțiile, moneda, programul de lucru, limba și notificările.",
"I'm Constructo AI":"Te pot ajuta cu angajați, salarii, șantiere, cereri, căutarea firmelor, protecția muncii, ore suplimentare, autentificare și setări. Poți reformula întrebarea?"
};
const parts = [[/employee\(s\)/g,"angajat(i)"],[/Total Net:/g,"Total net:"],[/DOB:/g,"Data nașterii:"],[/Start:/g,"Început:"],[/End:/g,"Sfârșit:"],[/^Send to:/,"Către:"],[/^Generated (\d+).*/,"State de plată generate: $1."],[/^Logged (\d+).*/,"Zile pontate: $1."],[/^Missing field:/,"Câmp lipsă:"]];
window.tr = text => {
  if (LANG !== "ro" || !text) return text;
  const [, pre, core, post] = text.match(/^([\s✓✕↩]*)([\s\S]*?)(\s*)$/);
  const key = Object.keys(long).find(k => core.startsWith(k));
  const out = D[core] || (key && long[key]) || parts.reduce((s, [a, b]) => s.replace(a, b), core);
  return pre + out + post;
};
if (LANG !== "ro") return;
const skip = ".card-title,.firm-name,.site-emp-chip,.ai-bubble.user,.policy-card strong,.policy-card p";
function walk(node) {
  if (node.nodeType === 3) {
    if (node.parentElement?.closest(skip)) return;
    const v = tr(node.nodeValue);
    if (v !== node.nodeValue) node.nodeValue = v;
  } else if (node.nodeType === 1 && !/^(SCRIPT|STYLE|TEXTAREA)$/.test(node.tagName) || node.tagName === "TEXTAREA") {
    if (node.placeholder) node.placeholder = tr(node.placeholder);
    node.childNodes.forEach(c => node.tagName !== "TEXTAREA" && walk(c));
  }
}
walk(document.body);
new MutationObserver(ms => ms.forEach(m => m.addedNodes.forEach(walk))).observe(document.body, {childList:true, subtree:true});
const ask0 = window.confirm.bind(window);
window.confirm = m => ask0(tr(m));
})();
// Romanian questions are mapped to the assistant's English topics
function aiQuery(q) {
  const map = [[/adaug.*angajat/i,"how to add employee"],[/salari|stat de plat/i,"salary"],[/[șs]antier/i,"site"],[/cerer/i,"inbox"],[/caut/i,"search"],[/siguran|protec/i,"safety"],[/suplimentar/i,"overtime"],[/autentific|conect|[îi]nregistr/i,"login"],[/set[ăa]ri|limb/i,"settings"]];
  return (map.find(([r]) => r.test(q)) || [0, q])[1];
}
'''
def read(p): return open(os.path.join(root, p), encoding="utf-8").read()
def write(p, s): open(os.path.join(root, p), "w", encoding="utf-8").write(s)
html, utils, chat = read("index.html"), read("js/utils.js"), read("js/ai_chat.js")
picker = '''<div class="form-row"><label>Limbă / Language
<select onchange="localStorage.setItem('constructo_lang',this.value);location.reload()" id="lang-select">
<option value="ro">Română</option><option value="en">English</option></select></label></div>
<script>document.getElementById("lang-select").value=localStorage.getItem("constructo_lang")||"ro"</script>
      '''
if "js/i18n.js" not in html:
    a, b = '<script src="js/utils.js"></script>', '<form id="settings-form"'
    if a not in html or b not in html: sys.exit("index.html is not as expected; nothing changed.")
    html = html.replace(a, '<script src="js/i18n.js"></script>\n' + a).replace(b, picker + b)
utils = utils.replace('toLocaleDateString("en-GB"', 'toLocaleDateString(LANG==="ro"?"ro-RO":"en-GB"')
utils = utils.replace('NumberFormat("en",', 'NumberFormat(LANG==="ro"?"ro-RO":"en",')
chat = chat.replace("Api.aiChat(currentUser.id,msg)", "Api.aiChat(currentUser.id,aiQuery(msg))")
write("js/i18n.js", JS); write("index.html", html); write("js/utils.js", utils); write("js/ai_chat.js", chat)
print("Romanian added")
