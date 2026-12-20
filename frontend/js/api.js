const API_BASE = "http://127.0.0.1:5001/api";

async function api(path, opts={}) {
  const token = getToken();
  const headers = {"Content-Type":"application/json"};
  if (token) headers["Authorization"] = "Bearer "+token;
  let res;
  try {
    res = await fetch(API_BASE+path,{...opts,headers:{...headers,...(opts.headers||{})}});
  } catch (e) {
    throw new Error("Cannot reach the server. Is the backend running?");
  }
  const text = await res.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch (e) { /* non-JSON reply */ }
  if (res.status === 401 && token) logout();
  if (!res.ok) throw new Error((data&&data.error)||res.statusText||("Request failed ("+res.status+")"));
  return data;
}

const Api = {
  firmLogin:    (u,p) => api("/auth/login",{method:"POST",body:JSON.stringify({username:u,password:p})}),
  firmRegister: (d)   => api("/auth/register/firm",{method:"POST",body:JSON.stringify(d)}),
  empRegister:  (d)   => api("/auth/register/employee",{method:"POST",body:JSON.stringify(d)}),
  listFirms:   ()     => api("/firms/"),
  getFirm:     (id)   => api(`/firms/${id}`),
  updateFirm:  (id,d) => api(`/firms/${id}`,{method:"PUT",body:JSON.stringify(d)}),
  listEmployees:(fid) => api(`/employees/${fid}`),
  addEmployee:  (fid,d)=>api(`/employees/${fid}`,{method:"POST",body:JSON.stringify(d)}),
  updateEmployee:(id,d)=>api(`/employees/${id}`,{method:"PUT",body:JSON.stringify(d)}),
  deleteEmployee:(id) =>api(`/employees/${id}`,{method:"DELETE"}),
  addWorkLog:   (eid,d)=>api(`/employees/${eid}/worklog`,{method:"POST",body:JSON.stringify(d)}),
  getWorkLog:   (eid,f,t)=>api(`/employees/${eid}/worklog?from=${f}&to=${t}`),
  listSites:    (fid) => api(`/sites/${fid}`),
  addSite:      (fid,d)=>api(`/sites/${fid}`,{method:"POST",body:JSON.stringify(d)}),
  updateSite:   (id,d) =>api(`/sites/${id}`,{method:"PUT",body:JSON.stringify(d)}),
  deleteSite:   (id)   =>api(`/sites/${id}`,{method:"DELETE"}),
  assignEmp:    (sid,d)=>api(`/sites/${sid}/employees`,{method:"POST",body:JSON.stringify(d)}),
  removeEmp:    (sid,eid)=>api(`/sites/${sid}/employees/${eid}`,{method:"DELETE"}),
  inbox:        (fid)  => api(`/messages/${fid}/inbox`),
  sendMessage:  (d)    => api("/messages/",{method:"POST",body:JSON.stringify(d)}),
  genSummary:   (fid,d)=>api(`/salaries/${fid}/generate`,{method:"POST",body:JSON.stringify(d)}),
  listSummaries:(fid)  => api(`/salaries/${fid}/summaries`),
  delSummary:   (id)   => api(`/salaries/${id}`,{method:"DELETE"}),
  pendingEmps:  (fid)  => api(`/inbox/${fid}/pending`),
  approveEmp:   (id)   => api(`/inbox/${id}/approve`,{method:"PUT"}),
  rejectEmp:    (id)   => api(`/inbox/${id}/reject`,{method:"PUT"}),
  getSettings:  (fid)  => api(`/firms/${fid}/settings`),
  saveSettings: (fid,d)=>api(`/firms/${fid}/settings`,{method:"PUT",body:JSON.stringify(d)}),
  listPolicies: (fid)  => api(`/firms/${fid}/policies`),
  addPolicy:    (fid,d)=>api(`/firms/${fid}/policies`,{method:"POST",body:JSON.stringify(d)}),
  delPolicy:    (fid,id)=>api(`/firms/${fid}/policies/${id}`,{method:"DELETE"}),
  aiChat:       (fid,msg)=>api(`/ai/${fid}/chat`,{method:"POST",body:JSON.stringify({message:msg})}),
};
