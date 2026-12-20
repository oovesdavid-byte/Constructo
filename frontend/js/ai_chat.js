const AI_WELCOME="Welcome to Constructo AI - your construction management assistant. "
  + "Ask me about managing sites, employees, salaries, safety protocols, or how to use any feature of this app.";

function renderAIBubble(role,text,time){
  const b=el("div",`ai-bubble ${role}`,`${esc(text)}<div class="bubble-time">${time}</div>`);
  const c=$("#ai-messages"); c.appendChild(b); c.scrollTop=c.scrollHeight; return b;
}
async function sendAIMessage(){
  const input=$("#ai-input"); const msg=input.value.trim();
  if(!msg)return; input.value="";
  renderAIBubble("user",msg,new Date().toLocaleTimeString());
  const typing=renderAIBubble("assistant","Thinking...",""); typing.id="ai-typing";
  try{
    const r=await Api.aiChat(currentUser.id,msg);
    const t=document.getElementById("ai-typing"); if(t)t.remove();
    renderAIBubble("assistant",r.reply,new Date().toLocaleTimeString());
  }catch(e){
    const t=document.getElementById("ai-typing"); if(t)t.remove();
    renderAIBubble("assistant",e&&e.message?e.message:"AI service unavailable. Try again later.","");
  }
}
window.addEventListener("DOMContentLoaded",()=>{
  renderAIBubble("assistant",AI_WELCOME,new Date().toLocaleTimeString());
});
