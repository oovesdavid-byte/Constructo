let currentUser = null;

function showTab(role){
  $$(".tab-content").forEach(t=>t.classList.remove("active"));
  $(`#tab-${role}-login`).classList.add("active");
  $$(".tab").forEach(t=>t.classList.toggle("active",t.dataset.tab===role));
}
document.querySelectorAll(".login-tabs .tab").forEach(t=>
  t.addEventListener("click",()=>showTab(t.dataset.tab)));

function showRegister(role){
  $$(".tab-content").forEach(t=>t.classList.remove("active"));
  $(`#tab-${role}-register`).classList.add("active");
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
    setToken(d.token); currentUser=d; msg.textContent="Signed in. The employee view is not built yet.";msg.className="login-msg ok";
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

function logout(){clearToken();localStorage.removeItem("constructo_user");location.reload();showEl("login-screen");hideEl("dashboard-screen")}

async function enterDashboard(user){
  localStorage.setItem("constructo_user",JSON.stringify(user));
  hideEl("login-screen"); showEl("dashboard-screen");
  loadFirmDirectory();
  $("#sidebar-role").textContent = user.role==="firm"?"Firm Admin":"Employee";
  await loadSettings();
  loadInbox(); loadEmployees(); loadSites(); loadPaySummaries(); loadPolicies();
}
