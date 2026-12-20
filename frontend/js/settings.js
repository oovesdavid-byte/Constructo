async function loadSettings(){
  try{
    const s=await Api.getSettings(currentUser.id);
    const f=$("#settings-form");
    currentCurrency=s.currency||"EUR";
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
  try{
    const saved=await Api.saveSettings(currentUser.id,d);
    currentCurrency=saved.currency;
    renderEmployeeCards(allEmployees);
    loadPaySummaries();
    toast("Settings saved");
  }catch(e){toast(e.message,"error")}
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
