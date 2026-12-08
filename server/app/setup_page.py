"""A one-page setup screen served by the API itself.

The shop owner should not have to type curl commands on a black screen. Open
https://api.digitalduniya.site/setup and:
  * if the server is new  -> create the owner login,
  * otherwise             -> sign in and add shops / staff logins, see devices.
It uses the same API endpoints as the app, so nothing here can do more than a
login could.
"""

SETUP_HTML = """<!DOCTYPE html>
<html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>The Ainak — server setup</title>
<style>
  :root{--bg:#0d0d14;--card:#15151f;--line:#2a2a3a;--brand:#f5b921;--cyan:#4fd1c5;
        --green:#38a169;--red:#e53e3e;--text:#eceaf3;--muted:#9a97ad}
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Arial,sans-serif}
  .wrap{max-width:720px;margin:0 auto;padding:22px 16px 60px}
  .mark{display:flex;align-items:center;gap:10px;margin-bottom:16px}
  .eye{width:36px;height:36px;border-radius:50%;
    background:radial-gradient(circle at 50% 50%,#0d0d14 0 22%,var(--brand) 23% 55%,#0d0d14 56% 70%,var(--cyan) 71%)}
  h1{font-size:19px;margin:0}
  .sub{color:var(--muted);font-size:12.5px}
  .card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:16px;margin:12px 0}
  h2{font-size:13px;text-transform:uppercase;letter-spacing:.6px;color:var(--cyan);margin:0 0 10px}
  label{display:block;font-size:12px;color:var(--muted);margin:10px 0 4px}
  input,select{width:100%;padding:11px 12px;border-radius:10px;border:1px solid var(--line);
    background:#101018;color:var(--text);font-size:14px}
  button{margin-top:14px;width:100%;padding:13px;border:0;border-radius:10px;
    background:var(--brand);color:#101018;font-weight:800;font-size:14.5px;cursor:pointer}
  button.ghost{background:#22222f;color:var(--text);font-weight:600}
  button:disabled{opacity:.5}
  .row{display:flex;gap:10px}.row>*{flex:1}
  .msg{margin-top:12px;font-size:13px;padding:10px 12px;border-radius:10px;display:none}
  .ok{background:rgba(56,161,105,.15);color:#68d391;display:block}
  .err{background:rgba(229,62,62,.15);color:#ff8f8f;display:block}
  table{width:100%;border-collapse:collapse;font-size:12.5px}
  th,td{border-bottom:1px solid var(--line);padding:7px 6px;text-align:left}
  th{color:var(--muted);font-size:11px;text-transform:uppercase;letter-spacing:.4px}
  .pill{display:inline-block;background:#22222f;border:1px solid var(--line);border-radius:20px;
    padding:2px 8px;font-size:11px;color:var(--muted);margin-right:4px}
  .hide{display:none}
  code{background:#22222f;padding:1px 5px;border-radius:4px;font-size:12px;color:#ffd97a}
</style></head><body><div class="wrap">
<div class="mark"><div class="eye"></div><div>
  <h1>The Ainak — central server</h1>
  <div class="sub" id="health">checking server…</div></div></div>

<!-- 1. first run -->
<div class="card" id="bootstrapCard" style="display:none">
  <h2>First run · create the owner login</h2>
  <p class="sub">This is the only time this form appears. Use the owner's own id and a strong
     password (6+ characters). Nothing is written down here afterwards.</p>
  <label>Owner name</label><input id="bName" placeholder="Abhishek">
  <label>Login id (email)</label><input id="bEmail" placeholder="owner@theainak.in">
  <label>Password</label><input id="bPass" type="password">
  <button id="bBtn">Create the owner login</button>
  <div class="msg" id="bMsg"></div>
</div>

<!-- 2. sign in -->
<div class="card" id="loginCard" style="display:none">
  <h2>Sign in</h2>
  <label>Login id</label><input id="lEmail" placeholder="owner@theainak.in">
  <label>Password</label><input id="lPass" type="password">
  <button id="lBtn">Sign in</button>
  <div class="msg" id="lMsg"></div>
</div>

<!-- 3. dashboard -->
<div id="dash" class="hide">
  <div class="card">
    <h2>Add a staff login</h2>
    <div class="row">
      <div><label>Name</label><input id="uName" placeholder="Sigra Manager"></div>
      <div><label>Login id</label><input id="uEmail" placeholder="sig@theainak.in"></div>
    </div>
    <div class="row">
      <div><label>Password</label><input id="uPass" type="password"></div>
      <div><label>Role</label><select id="uRole">
        <option value="manager">manager (branch / HO)</option>
        <option value="billing">billing (counter)</option>
        <option value="accountant">accountant (read only)</option>
        <option value="owner">owner</option>
      </select></div>
    </div>
    <label>Shop</label><select id="uShop"></select>
    <button id="uBtn">Add this login</button>
    <div class="msg" id="uMsg"></div>
  </div>

  <div class="card">
    <h2>Logins on this server</h2>
    <table id="usersTable"><thead><tr><th>Name</th><th>Login id</th><th>Role</th><th>Shop</th></tr></thead><tbody></tbody></table>
  </div>

  <div class="card">
    <h2>Shops</h2>
    <table id="shopsTable"><thead><tr><th>Code</th><th>Name</th><th>GSTIN</th></tr></thead><tbody></tbody></table>
  </div>

  <div class="card">
    <h2>Phones that have connected</h2>
    <table id="devTable"><thead><tr><th>Device</th><th>Shop</th><th>Last seen</th></tr></thead><tbody></tbody></table>
  </div>

  <button class="ghost" id="outBtn">Sign out</button>
</div>

<p class="sub" style="margin-top:18px">
  Next: open the app → <b>Setup → Server</b> → <code>https://api.digitalduniya.site</code> → Connect,
  then sign in on each phone with its own login.
</p>
</div>
<script>
const API = location.origin;
let token = localStorage.getItem('ainak_token') || '';
const $ = id => document.getElementById(id);
const show = (el, on = true) => el.style.display = on ? '' : 'none';
function msg(el, text, ok) { el.textContent = text; el.className = 'msg ' + (ok ? 'ok' : 'err'); }

async function api(path, opts = {}) {
  const r = await fetch(API + path, {
    ...opts,
    headers: { 'content-type': 'application/json',
               ...(token ? { authorization: 'Bearer ' + token } : {}), ...(opts.headers || {}) },
  });
  const body = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(body.detail || ('HTTP ' + r.status));
  return body;
}

async function boot() {
  try {
    const h = await api('/health');
    $('health').textContent = `online · ${h.shops} shops · ${h.users} logins · ${h.sales} bills · ${h.server_time}`;
    if (h.users === 0) { show($('bootstrapCard')); return; }
    if (!token) { show($('loginCard')); return; }
    await enterDash();
  } catch (e) {
    $('health').textContent = 'server error: ' + e.message;
  }
}

$('bBtn').onclick = async () => {
  try {
    $('bBtn').disabled = true;
    await api('/auth/bootstrap', { method: 'POST', body: JSON.stringify({
      name: $('bName').value, email: $('bEmail').value, password: $('bPass').value }) });
    msg($('bMsg'), 'Owner login created — signing in…', true);
    const r = await api('/auth/login', { method: 'POST', body: JSON.stringify({
      email: $('bEmail').value, password: $('bPass').value }) });
    token = r.token; localStorage.setItem('ainak_token', token);
    setTimeout(boot, 700);
  } catch (e) { msg($('bMsg'), e.message, false); $('bBtn').disabled = false; }
};

$('lBtn').onclick = async () => {
  try {
    $('lBtn').disabled = true;
    const r = await api('/auth/login', { method: 'POST', body: JSON.stringify({
      email: $('lEmail').value, password: $('lPass').value }) });
    token = r.token; localStorage.setItem('ainak_token', token);
    await enterDash();
  } catch (e) { msg($('lMsg'), e.message, false); $('lBtn').disabled = false; }
};

$('outBtn').onclick = () => { token = ''; localStorage.removeItem('ainak_token'); location.reload(); };

async function enterDash() {
  show($('loginCard'), false); show($('bootstrapCard'), false); $('dash').classList.remove('hide');
  const shops = await api('/shops');
  const sel = $('uShop');
  sel.innerHTML = '<option value="">— works across all shops —</option>' +
    shops.map(s => `<option value="${s.id}">${s.code} · ${s.name.replace('The Ainak — ','')}</option>`).join('');
  $('shopsTable').querySelector('tbody').innerHTML = shops.map(s =>
    `<tr><td>${s.code}</td><td>${s.name}</td><td>${s.gstin || '—'}</td></tr>`).join('');
  try {
    const users = await api('/users');
    $('usersTable').querySelector('tbody').innerHTML = users.map(u =>
      `<tr><td>${u.name}</td><td>${u.email}</td><td><span class="pill">${u.role}</span></td>
       <td>${u.shop_code || 'ALL'}</td></tr>`).join('');
  } catch (e) { $('usersTable').querySelector('tbody').innerHTML = `<tr><td colspan="4">${e.message}</td></tr>`; }
  try {
    const devs = await api('/devices');
    $('devTable').querySelector('tbody').innerHTML = devs.length ? devs.map(d =>
      `<tr><td>${d.label || d.id.slice(0, 12)}</td><td>${d.shop_code || '—'}</td>
       <td>${(d.last_seen || '').replace('T', ' ').slice(0, 16)}</td></tr>`).join('')
      : '<tr><td colspan="3">No phone has connected yet.</td></tr>';
  } catch (e) { $('devTable').querySelector('tbody').innerHTML = `<tr><td colspan="3">${e.message}</td></tr>`; }
}

$('uBtn').onclick = async () => {
  try {
    $('uBtn').disabled = true;
    await api('/users', { method: 'POST', body: JSON.stringify({
      name: $('uName').value, email: $('uEmail').value, password: $('uPass').value,
      role: $('uRole').value, shop_id: $('uShop').value ? Number($('uShop').value) : null }) });
    msg($('uMsg'), 'Login added — hand this id and password to that person on paper.', true);
    $('uName').value = $('uEmail').value = $('uPass').value = '';
    $('uBtn').disabled = false;
    enterDash();
  } catch (e) { msg($('uMsg'), e.message, false); $('uBtn').disabled = false; }
};

boot();
</script>
</body></html>
"""
