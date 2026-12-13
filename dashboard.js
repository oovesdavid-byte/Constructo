function switchSection(name){
  $$(".content-section").forEach(s=>s.classList.remove("active"));
  $$(".nav-item").forEach(n=>n.classList.remove("active"));
  const sec=$(`#section-${name}`);
  if(sec) sec.classList.add("active");
  const nav=$(`.nav-item[data-section="${name}"]`);
  if(nav) nav.classList.add("active");
  if(name==="search")    loadFirmDirectory();
  if(name==="employees") loadEmployees();
  if(name==="pay")       loadPaySummaries();
  if(name==="sites")     loadSites();
  if(name==="inbox")     loadInbox();
  if(name==="settings")  loadSettings();
  if(name==="policies")  loadPolicies();
}
