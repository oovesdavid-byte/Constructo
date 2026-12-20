const $  = (s) => document.querySelector(s);
const $$ = (s) => document.querySelectorAll(s);
let currentCurrency = "EUR";
const el = (tag, cls, html) => {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (html) e.innerHTML = html;
  return e;
};
const fmtDate = (iso) => {
  if (!iso) return "--";
  const d = new Date(iso);
  return d.toLocaleDateString(LANG==="ro"?"ro-RO":"en-GB",{day:"2-digit",month:"short",year:"numeric"});
};
const fmtCurrency = (n, cur=currentCurrency) =>
  new Intl.NumberFormat(LANG==="ro"?"ro-RO":"en",{style:"currency",currency:cur}).format(n);

function toast(msg, type="info") {
  const t = el("div","toast",msg);
  t.style.cssText = `position:fixed;bottom:24px;right:24px;padding:12px 22px;border-radius:8px;
    color:#fff;font-size:.9rem;z-index:9999;
    background:${type==="error"?"#7d2020":"#27ae60"};box-shadow:0 4px 16px rgba(0,0,0,.3);animation:fadeIn .25s`;
  document.body.appendChild(t);
  setTimeout(()=>t.remove(),3200);
}
function showEl(id){document.getElementById(id).classList.remove("hidden")}
function hideEl(id){document.getElementById(id).classList.add("hidden")}
function esc(s){const d=document.createElement("div");d.textContent=s||"";return d.innerHTML}

const TOKEN_KEY="constructo_token";
function getToken(){return localStorage.getItem(TOKEN_KEY)}
function setToken(t){localStorage.setItem(TOKEN_KEY,t)}
function clearToken(){localStorage.removeItem(TOKEN_KEY)}

// Electron does not support window.prompt(), so this replaces it.
function ask(label, value="") {
  return new Promise(resolve => {
    const box = el("div", "modal", `<div class="modal-content"><h3></h3><input>
      <button class="btn-primary">OK</button><button class="btn-close">Cancel</button></div>`);
    box.querySelector("h3").textContent = label;
    const input = box.querySelector("input");
    input.value = value;
    const done = result => { box.remove(); resolve(result); };
    box.querySelector(".btn-primary").onclick = () => done(input.value);
    box.querySelector(".btn-close").onclick = () => done(null);
    input.onkeydown = e => { if (e.key === "Enter") done(input.value); if (e.key === "Escape") done(null); };
    document.body.appendChild(box);
    input.focus();
  });
}
