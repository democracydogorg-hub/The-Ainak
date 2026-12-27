import { businessRoute } from './business.js';
const now = () => new Date().toISOString();
const json = (body, status=200, extra={}) => new Response(JSON.stringify(body), {
  status, headers:{'content-type':'application/json; charset=utf-8','cache-control':'no-store',...extra}
});
const err = (message,status=400) => json({detail:message},status);
const hex = bytes => [...new Uint8Array(bytes)].map(x=>x.toString(16).padStart(2,'0')).join('');
const randomHex = n => hex(crypto.getRandomValues(new Uint8Array(n)));
function bytesHex(s){return Uint8Array.from(s.match(/.{2}/g)||[],x=>parseInt(x,16));}
function token(n=32){const a=crypto.getRandomValues(new Uint8Array(n));return btoa(String.fromCharCode(...a)).replaceAll('+','-').replaceAll('/','_').replaceAll('=','')}
async function passwordHash(password,saltHex){const salt=bytesHex(saltHex);const key=await crypto.subtle.importKey('raw',new TextEncoder().encode(password),'PBKDF2',false,['deriveBits']);const bits=await crypto.subtle.deriveBits({name:'PBKDF2',salt,iterations:100000,hash:'SHA-256'},key,256);return hex(bits)}
async function auth(req,env){const h=req.headers.get('authorization')||'';if(!h.startsWith('Bearer '))return null;return await env.DB.prepare(`SELECT u.*,s.code shop_code,s.is_hq FROM sessions t JOIN users u ON u.id=t.user_id LEFT JOIN shops s ON s.id=u.shop_id WHERE t.token=? AND t.revoked=0 AND u.active=1`).bind(h.slice(7).trim()).first()}
const allShops = async env => (await env.DB.prepare('SELECT * FROM shops WHERE active=1 ORDER BY is_hq DESC,id').all()).results;
function canSeeAll(u){return ['owner','accountant'].includes(u.role)||(u.role==='manager'&&!!u.is_hq)}
async function route(req,env){
  const url=new URL(req.url),path=url.pathname,method=req.method;
  if(method==='GET'&&path==='/health')return json({ok:true,shops:(await env.DB.prepare('SELECT COUNT(*) c FROM shops').first()).c,users:(await env.DB.prepare('SELECT COUNT(*) c FROM users').first()).c,platform:'cloudflare-d1'});
  if(method==='GET'&&path==='/version')return json({version:env.APP_VERSION||'dev',client:'pwa'});
  if(method==='POST'&&path==='/auth/bootstrap'){
    if(!env.BOOTSTRAP_SECRET||req.headers.get('x-bootstrap-secret')!==env.BOOTSTRAP_SECRET)return err('bootstrap authorization failed',403);
    const b=await req.json().catch(()=>null);if(!b)return err('invalid JSON');
    const email=String(b.email||'').trim().toLowerCase(),password=String(b.password||'');
    if(!email.includes('@')||password.length<8||!String(b.name||'').trim())return err('name, valid email and an 8+ character password are required');
    const count=await env.DB.prepare('SELECT COUNT(*) c FROM users').first();if(count.c)return err('the server already has accounts',409);
    const salt=randomHex(16),hash=await passwordHash(password,salt);
    const result=await env.DB.prepare(`INSERT INTO users(shop_id,name,email,role,pass_hash,salt,updated_at) SELECT NULL,?,?,'owner',?,?,? WHERE NOT EXISTS(SELECT 1 FROM users)`).bind(String(b.name).trim(),email,hash,salt,now()).run();
    if(!result.meta.changes)return err('the server already has accounts',409);
    await env.DB.prepare('INSERT INTO audit_log(at,device_id,user_email,action,ref,detail) VALUES(?,?,?,?,?,?)').bind(now(),b.device_id||null,email,'bootstrap','user','first owner created').run();
    return json({ok:true,user_id:result.meta.last_row_id||null});
  }
  if(method==='POST'&&path==='/auth/login'){
    const b=await req.json().catch(()=>null);if(!b)return err('invalid JSON');
    const email=String(b.email||'').trim().toLowerCase(),password=String(b.password||'');
    const u=await env.DB.prepare('SELECT * FROM users WHERE email=? AND active=1').bind(email).first();
    if(!u||await passwordHash(password,u.salt)!==u.pass_hash)return err('wrong login id or password',401);
    const session=token(32),t=now();
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO sessions(token,user_id,device_id,created_at,last_used,revoked) VALUES(?,?,?,?,?,0)`).bind(session,u.id,b.device_id||null,t,t),
      env.DB.prepare(`INSERT INTO audit_log(at,device_id,user_email,action,ref,detail) VALUES(?,?,?,?,?,?)`).bind(t,b.device_id||null,email,'login','device',b.platform||'web-pwa')
    ]);
    if(b.device_id)await env.DB.prepare(`INSERT INTO devices(id,shop_id,platform,app_version,last_seen,created_at) VALUES(?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET shop_id=excluded.shop_id,platform=excluded.platform,app_version=excluded.app_version,last_seen=excluded.last_seen`).bind(b.device_id,u.shop_id,b.platform||'web-pwa',b.app_version||'',t,t).run();
    const shops=(await allShops(env)).filter(s=>canSeeAll(u)||s.id===u.shop_id);
    return json({token:session,user:{id:u.id,name:u.name,email:u.email,role:u.role,shop_id:u.shop_id},shops,sees_all_shops:canSeeAll(u)});
  }
  const u=await auth(req,env);
  if(method==='POST'&&path==='/auth/logout'){
    if(!u)return err('sign in first',401);const bearer=(req.headers.get('authorization')||'').slice(7).trim();await env.DB.prepare('UPDATE sessions SET revoked=1 WHERE token=?').bind(bearer).run();return json({ok:true});
  }
  if(method==='GET'&&path==='/auth/me'){
    if(!u)return err('sign in first',401);return json({id:u.id,name:u.name,email:u.email,role:u.role,shop_id:u.shop_id,sees_all_shops:canSeeAll(u)});
  }
  if(method==='GET'&&path==='/shops'){
    if(!u)return err('sign in first',401);return json((await allShops(env)).filter(s=>canSeeAll(u)||s.id===u.shop_id));
  }
  const business=await businessRoute(req,env,u,url);if(business)return business;
  // Fail closed for all remaining application APIs until they have been ported and tested.
  const apiRoots=['/users','/suppliers','/products','/stock','/sales','/sync','/purchases','/transfers','/payments','/receivables','/expenses','/reports','/audit','/devices','/admin','/settings'];
  if(path.startsWith('/auth/')||path==='/auth'||path.startsWith('/api/')||apiRoots.some(p=>path===p||path.startsWith(p+'/')))return err('Cloudflare API migration is incomplete; this endpoint is not enabled.',501);
  if(path==='/pwa'||path.startsWith('/pwa/')){
    const assetPath=path==='/pwa'||path==='/pwa/'?'/index.html':path.slice('/pwa'.length);
    return env.ASSETS.fetch(new Request(new URL(assetPath+url.search,url.origin),req));
  }
  return env.ASSETS.fetch(req);
}
export default {async fetch(req,env){
  if(req.method==='OPTIONS')return new Response(null,{status:204,headers:{'access-control-allow-origin':new URL(req.url).origin,'access-control-allow-methods':'GET,POST,PATCH,DELETE,OPTIONS','access-control-allow-headers':'authorization,content-type,x-bootstrap-secret','access-control-max-age':'86400'}});
  try{return await route(req,env)}catch(e){console.error('Worker request failed',e);return err('internal server error',500)}
}};
