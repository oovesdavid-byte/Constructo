window.addEventListener("DOMContentLoaded",()=>{
  if(getToken()){
    currentUser=JSON.parse(localStorage.getItem("constructo_user")||"null");
    if(!currentUser)return;
    enterDashboard(currentUser);
  }
});
document.addEventListener("dragstart",e=>e.preventDefault());
