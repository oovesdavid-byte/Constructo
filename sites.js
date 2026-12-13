let allSites=[];
let editingSiteId=null;

async function loadSites(){
  try{allSites=await Api.listSites(currentUser.id);renderSiteCards(allSites)}catch(e){console.error(e)}
}

function renderSiteCards(list){
  const g=$("#site-cards");g.innerHTML="";
  if(!list.length){g.innerHTML="<p class='text-muted'>No sites yet. Click '+ New Site' to add one.</p>";return}
  list.forEach(s=>{
    const card=el("div","card site-card");
    card.innerHTML=`
      <div class="flex-between">
        <div class="card-title">&#127959; ${esc(s.name)}</div>
        <span class="card-badge badge-${s.status}">${s.status}</span>
      </div>
      <div class="card-field">&#128205; Location: <strong>${esc(s.location)}</strong></div>
      <div class="card-field">Partners: <strong>${esc(s.partners||"--")}</strong></div>
      <div class="card-field">Start: ${fmtDate(s.start_date)} &middot; End: ${fmtDate(s.end_date)}</div>
      ${s.description?`<div class="card-field">${esc(s.description)}</div>`:""}
      <div class="site-employees">
        <strong>Assigned Employees:</strong>
        <div>
          ${(s.employees||[]).map(eid=>{
            const emp=allEmployees.find(e=>e.id===eid);
            return emp
              ?`<span class="site-emp-chip" onclick="removeEmpFromSite(${s.id},${eid})" title="Click to remove">${esc(emp.first_name)} ${esc(emp.surname)}</span>`
              :"";
          }).join("")||"<span class='text-muted'>None</span>"}
        </div>
        <div class="mt-12">
          <label class="text-muted" style="font-size:.8rem">Assign employee:</label>
          <select id="assign-sel-${s.id}" onchange="assignEmpToSite(${s.id},this.value)">
            <option value="">-- Select --</option>
            ${allEmployees.filter(e=>!s.employees?.includes(e.id)).map(e=>
              `<option value="${e.id}">${esc(e.first_name)} ${esc(e.surname)}</option>`).join("")}
          </select>
        </div>
      </div>
      <div class="flex-between mt-12">
        <button class="btn-secondary btn-sm" onclick="openEditSite(${s.id})">Edit</button>
        <button class="btn-close btn-sm" onclick="deleteSiteFn(${s.id})">Delete</button>
      </div>`;
    g.appendChild(card);
  });
}

function openAddSite(){
  editingSiteId=null;
  $("#site-modal-title").textContent="New Site";
  $("#site-name").value="";$("#site-location").value="";
  $("#site-partners").value="";$("#site-start").value="";
  $("#site-end").value="";$("#site-status").value="planned";$("#site-desc").value="";
  showEl("site-modal");
}
function openEditSite(id){
  const s=allSites.find(x=>x.id===id);if(!s)return;
  editingSiteId=id;
  $("#site-modal-title").textContent="Edit Site";
  $("#site-name").value=s.name;$("#site-location").value=s.location;
  $("#site-partners").value=s.partners||"";$("#site-start").value=s.start_date||"";
  $("#site-end").value=s.end_date||"";$("#site-status").value=s.status;
  $("#site-desc").value=s.description||"";showEl("site-modal");
}
function closeSiteModal(){hideEl("site-modal")}

async function saveSite(){
  const d={
    name:$("#site-name").value.trim(),location:$("#site-location").value.trim(),
    partners:$("#site-partners").value.trim(),
    start_date:$("#site-start").value||null,end_date:$("#site-end").value||null,
    status:$("#site-status").value,description:$("#site-desc").value.trim(),
  };
  if(!d.name||!d.location){toast("Name and Location required","error");return}
  try{
    if(editingSiteId){await Api.updateSite(editingSiteId,d);toast("Site updated")}
    else{await Api.addSite(currentUser.id,d);toast("Site created")}
    closeSiteModal();loadSites();
  }catch(e){toast(e.message,"error")}
}
async function deleteSiteFn(id){
  if(!confirm("Delete this site?"))return;
  try{await Api.deleteSite(id);toast("Site deleted");loadSites()}catch(e){toast(e.message,"error")}
}
async function assignEmpToSite(siteId,empId){
  if(!empId)return;
  const role=await ask("Role on this site:","Worker");
  try{await Api.assignEmp(siteId,{employee_id:parseInt(empId),role:role||"Worker"});
    toast("Employee assigned");loadSites()}catch(e){toast(e.message,"error")}
}
async function removeEmpFromSite(siteId,empId){
  if(!confirm("Remove employee from site?"))return;
  try{await Api.removeEmp(siteId,empId);toast("Employee removed from site");loadSites()}catch(e){toast(e.message,"error")}
}
