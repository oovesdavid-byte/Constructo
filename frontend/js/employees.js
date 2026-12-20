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
        <label>Amount (${emp.salary_type}, ${currentCurrency})</label>
        <input type="number" step="0.01" value="${emp.salary_amount}" onchange="updateSalaryAmount(${emp.id},this.value)" />
        <div class="emp-days-row">
          <label>Days From</label>
          <input type="date" id="dw-from-${emp.id}" value="${new Date().toISOString().slice(0,10)}" />
          <label>To</label>
          <input type="date" id="dw-to-${emp.id}" value="${new Date().toISOString().slice(0,10)}" />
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

async function openAddEmployee(){
  const first=await ask("First name:");if(!first)return;
  const sure=await ask("Surname:");if(!sure)return;
  const dob=await ask("Date of birth (YYYY-MM-DD):");if(!dob)return;
  const user=await ask("Username:");if(!user)return;
  const pw=await ask("Temporary password:");if(!pw)return;
  const type=await ask("Salary type (daily/weekly/monthly):","daily");
  const amt=parseFloat(await ask(`Salary amount (${currentCurrency}):`,"15.00"))||15;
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
  const first=await ask("First name:",emp.first_name);if(first===null)return;
  const sure=await ask("Surname:",emp.surname);
  const email=await ask("Email:",emp.email||"");
  const phone=await ask("Phone:",emp.phone||"");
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
    const ds=new Date(d1);ds.setUTCDate(d1.getUTCDate()+i);
    promises.push(Api.addWorkLog(empId,{work_date:ds.toISOString().slice(0,10),hours_worked:8}));
  }
  await Promise.allSettled(promises);
  toast(`Logged ${days} day(s)`);loadEmployees();
}
