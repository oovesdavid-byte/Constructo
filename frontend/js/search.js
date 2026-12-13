let firmDirectory=[];
let selectedFirmForMsg=null;

async function loadFirmDirectory(){
  try{ firmDirectory=await Api.listFirms(); renderSearchResults(firmDirectory);}catch(e){console.error(e)}
}
function searchFirms(q){
  q=(q||"").trim().toLowerCase();
  if(!q){renderSearchResults(firmDirectory);return}
  renderSearchResults(firmDirectory.filter(f=>
    f.name.toLowerCase().includes(q)||f.cui_cif.toLowerCase().includes(q)));
}
function renderSearchResults(list){
  const c=$("#search-results"); c.innerHTML="";
  if(!list.length){c.innerHTML="<p class='text-muted'>No firms found.</p>";return}
  list.forEach(f=>{
    const card=el("div","search-result-card");
    card.innerHTML=`
      <div>
        <div class="firm-name">${esc(f.name)}</div>
        <div class="firm-cui">CUI/CIF: ${esc(f.cui_cif)} &middot; ${esc(f.email||"--")} &middot; ${esc(f.phone||"--")}</div>
      </div>
      <button class="btn-primary btn-sm" onclick="openMessagePanel(${f.id})">Message</button>`;
    c.appendChild(card);
  });
}
function openMessagePanel(firmId){
  const name=firmDirectory.find(f=>f.id===firmId)?.name||"";
  selectedFirmForMsg=firmId; $("#msg-to").textContent=`Send to: ${name}`;
  showEl("message-panel"); $("#msg-subject").focus();
}
function closeMessagePanel(){hideEl("message-panel");selectedFirmForMsg=null}
async function sendMessage(){
  if(!selectedFirmForMsg)return;
  const subject=$("#msg-subject").value.trim();
  const body=$("#msg-body").value.trim();
  if(!subject||!body){toast("Subject and body required","error");return}
  try{
    await Api.sendMessage({sender_firm_id:currentUser.id,receiver_firm_id:selectedFirmForMsg,subject,body});
    toast("Message sent!");
    $("#msg-subject").value=""; $("#msg-body").value=""; closeMessagePanel();
  }catch(e){toast(e.message,"error")}
}
