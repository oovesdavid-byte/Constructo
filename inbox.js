async function loadInbox(){
  try{
    const pending=await Api.pendingEmps(currentUser.id);
    const badge=$("#inbox-badge");
    if(pending.length){badge.textContent=pending.length;badge.style.display="inline-block"}
    else{badge.style.display="none"}
    renderInbox(pending);
  }catch(e){console.error(e)}
}
function renderInbox(list){
  const c=$("#inbox-list");c.innerHTML="";
  if(!list.length){c.innerHTML="<p class='text-muted'>No pending employee requests.</p>";return}
  list.forEach(e=>{
    const card=el("div","inbox-card");
    card.innerHTML=`
      <div>
        <strong>${esc(e.first_name)} ${esc(e.surname)}</strong>
        <div class="text-muted" style="font-size:.82rem">
          DOB: ${fmtDate(e.date_of_birth)} &middot; ${esc(e.email||"--")} &middot; ${esc(e.phone||"--")}
        </div>
        <span class="card-badge badge-pending">Pending Approval</span>
      </div>
      <div style="display:flex;gap:8px">
        <button class="btn-primary btn-sm" onclick="approveEmp(${e.id})">&#10003; Approve</button>
        <button class="btn-close btn-sm" onclick="rejectEmp(${e.id})">&#x2715; Reject</button>
      </div>`;
    c.appendChild(card);
  });
}
async function approveEmp(id){
  try{await Api.approveEmp(id);toast("Employee approved");loadInbox()}catch(e){toast(e.message,"error")}
}
async function rejectEmp(id){
  try{await Api.rejectEmp(id);toast("Employee rejected");loadInbox()}catch(e){toast(e.message,"error")}
}
