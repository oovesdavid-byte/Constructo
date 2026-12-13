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
