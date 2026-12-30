import { extendedBusinessRoute } from './business-extra.js';
import { adminRoute } from './business-admin.js';
const stamp=()=>new Date().toISOString();
const out=(x,status=200)=>new Response(JSON.stringify(x),{status,headers:{'content-type':'application/json; charset=utf-8','cache-control':'no-store'}});
const bad=(s,c=400)=>out({detail:s},c);
const bytesHex=s=>Uint8Array.from(s.match(/.{2}/g)||[],x=>parseInt(x,16));
const hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join('');
async function passHash(pass,salt){const k=await crypto.subtle.importKey('raw',new TextEncoder().encode(pass),'PBKDF2',false,['deriveBits']);return hex(await crypto.subtle.deriveBits({name:'PBKDF2',salt:bytesHex(salt),iterations:100000,hash:'SHA-256'},k,256));}
const seesAll=u=>['owner','accountant'].includes(u.role)||(u.role==='manager'&&!!u.is_hq);
const validCustomer=(name,phone)=>String(name||'').trim().length>0&&/^[0-9]{10}$/.test(String(phone||''));
function rxValidationError(rx){
 const powerFields=[['r_sph',-2000,2000,'Right Eye (OD) SPH'],['l_sph',-2000,2000,'Left Eye (OS) SPH'],['r_cyl',-600,600,'Right Eye (OD) CYL'],['l_cyl',-600,600,'Left Eye (OS) CYL']];
 for(const [key,min,max,label] of powerFields){const raw=String(rx[key]??'').trim();if(!raw)continue;if(!/^[+-]?(?:\d+)(?:\.\d{1,2})?$/.test(raw))return `${label} must be a valid power value`;const value=Number(raw),scaled=Math.round(value*100);if(!Number.isFinite(value)||Math.abs(scaled-value*100)>1e-7||scaled<min||scaled>max||(scaled-min)%25!==0)return `${label} must use 0.25 steps within its allowed range`;}
 for(const [key,label] of [['r_axis','Right Eye (OD) AXIS'],['l_axis','Left Eye (OS) AXIS']]){const raw=String(rx[key]??'').trim();if(raw&&(!/^(?:[1-9]|[1-9]\d|1[0-7]\d|180)$/.test(raw)))return `${label} must be a whole number from 1 to 180`;}
 for(const [key,label] of [['r_near_add','Right Eye (OD) ADD'],['l_near_add','Left Eye (OS) ADD']]){const raw=String(rx[key]??'').trim();if(!raw)continue;if(!/^\+?\d+(?:\.\d{1,2})?$/.test(raw))return `${label} must be positive; minus values are not allowed`;const value=Number(raw),scaled=Math.round(value*100);if(!Number.isFinite(value)||scaled<100||scaled>350||Math.abs(value*100-scaled)>1e-7||(scaled-100)%25!==0)return `${label} must be from +1.00 to +3.50 in 0.25 steps`;}
 const pd=String(rx.pd??'').trim();if(pd&&(!/^(?:\d+)(?:\.\d{1,2})?$/.test(pd)||!Number.isFinite(Number(pd))||Number(pd)<=0))return 'PD must be a valid positive number in millimetres';
 if(pd.length>32||String(rx.lens_types??'').length>120)return 'PD or lens selection is too long';
 return '';
}

export async function businessRoute(req,env,u,url){
 const p=url.pathname,m=req.method;
 if(p==='/users'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(!['owner','accountant'].includes(u.role))return bad('not allowed',403);
  return out((await env.DB.prepare('SELECT u.id,u.name,u.email,u.role,u.shop_id,s.code shop_code,u.active FROM users u LEFT JOIN shops s ON s.id=u.shop_id ORDER BY u.id').all()).results);
 }
 if(p==='/users'&&m==='POST'){
  if(!u)return bad('sign in first',401);if(u.role!=='owner')return bad('only the owner can add a login',403);
  const b=await req.json().catch(()=>null);if(!b)return bad('invalid JSON');const name=String(b.name||'').trim(),email=String(b.email||'').trim().toLowerCase(),pass=String(b.password||''),role=String(b.role||'');
  if(!name||!email.includes('@')||pass.length<8||!['owner','manager','billing','accountant'].includes(role))return bad('name, valid email, role and 8+ character password required');
  if(['manager','billing'].includes(role)&&b.shop_id==null)return bad('manager and billing logins must be assigned to a branch');if(b.shop_id!=null&&!await env.DB.prepare('SELECT id FROM shops WHERE id=? AND active=1').bind(b.shop_id).first())return bad('no such branch',404);
  const salt=hex(crypto.getRandomValues(new Uint8Array(16))),hash=await passHash(pass,salt);
  try{const r=await env.DB.prepare('INSERT INTO users(shop_id,name,email,role,pass_hash,salt,updated_at) VALUES(?,?,?,?,?,?,?)').bind(b.shop_id??null,name,email,role,hash,salt,stamp()).run();await env.DB.prepare('INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)').bind(stamp(),u.email,'user.create',email,role).run();return out({id:r.meta.last_row_id})}catch{return bad('that login id is already used',409)}
 }
 if(p==='/products'&&m==='GET'){
  if(!u)return bad('sign in first',401);const q=seesAll(u)?'SELECT * FROM products WHERE active=1 ORDER BY category,name':'SELECT id,sku,name,category,brand,mrp_paise,gst_pct,low_stock,active,updated_at,sync_uuid FROM products WHERE active=1 ORDER BY category,name';return out((await env.DB.prepare(q).all()).results);
 }
 if(p==='/products'&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!(u.role==='owner'||(u.role==='manager'&&!!u.is_hq)))return bad('only owner or Head Office can create products',403);const b=await req.json().catch(()=>null);if(!b)return bad('invalid JSON');
  const name=String(b.name||'').trim(),sku=String(b.sku||'').trim().toUpperCase()||`SKU${Date.now()}`;if(!name)return bad('product name is required');
  if(b.uuid){const old=await env.DB.prepare('SELECT id,sku FROM products WHERE sync_uuid=?').bind(b.uuid).first();if(old)return out({...old,duplicate:true})}
  const t=stamp();try{const r=await env.DB.prepare('INSERT INTO products(sku,name,category,brand,cost_paise,mrp_paise,gst_pct,low_stock,updated_at,sync_uuid) VALUES(?,?,?,?,?,?,?,?,?,?)').bind(sku,name,b.category||'Frames',b.brand||'',Math.round(Number(b.cost||0)*100),Math.round(Number(b.mrp||0)*100),Number(b.gst_pct??12),Number(b.low_stock??5),t,b.uuid||null).run();await env.DB.batch((await env.DB.prepare('SELECT id FROM shops WHERE active=1').all()).results.map(s=>env.DB.prepare('INSERT OR IGNORE INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,0,?)').bind(s.id,r.meta.last_row_id,t)));await env.DB.prepare('INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)').bind(t,u.email,'product.create',sku,name).run();return out({id:r.meta.last_row_id,sku})}catch{return bad(`SKU ${sku} already exists`,409)}
 }
 if(p==='/stock'&&m==='GET'){
  if(!u)return bad('sign in first',401);const shopId=Number(url.searchParams.get('shop_id'));if(!shopId)return bad('shop_id is required');if(!seesAll(u)&&u.shop_id!==shopId)return bad('this login cannot touch that shop',403);
  const items=(await env.DB.prepare(`SELECT p.id,p.sku,p.name,p.category,p.brand,${seesAll(u)?'p.cost_paise,':''}p.mrp_paise,p.gst_pct,p.low_stock,COALESCE(st.qty,0) qty FROM products p LEFT JOIN stock st ON st.product_id=p.id AND st.shop_id=? WHERE p.active=1 ORDER BY p.category,p.name`).bind(shopId).all()).results;return out({shop_id:shopId,items});
 }
 if(p==='/sales'&&m==='POST')return createSale(req,env,u);
 const extended=await extendedBusinessRoute(req,env,u,url);if(extended)return extended;
 const admin=await adminRoute(req,env,u,url);if(admin)return admin;
 return null;
}
async function createSale(req,env,u){
 if(!u)return bad('sign in first',401);const b=await req.json().catch(()=>null);if(!b)return bad('invalid JSON');if(!b.uuid||!Array.isArray(b.lines)||!b.lines.length)return bad('bill UUID and at least one line are required');
 const shopId=Number(b.shop_id);if(!shopId)return bad('shop_id is required');if(!seesAll(u)&&u.shop_id!==shopId)return bad('this login cannot touch that shop',403);
 const existing=await env.DB.prepare('SELECT id,uuid,invoice_no,total_paise,paid_paise,balance_paise,status FROM sales WHERE uuid=?').bind(b.uuid).first();if(existing)return out({...existing,duplicate:true});
 const customerName=String(b.customer_name||'').trim(),customerPhone=String(b.customer_phone||'');
 if(!customerName)return bad('Please enter customer name before generating the bill.');
 if(!customerPhone)return bad('Please enter customer mobile number.');
 if(!/^[0-9]{10}$/.test(customerPhone))return bad('Please enter a valid 10-digit mobile number.');
 b.customer_name=customerName;b.customer_phone=customerPhone;
 if(b.rx&&typeof b.rx==='object'){const rxError=rxValidationError(b.rx);if(rxError)return bad(rxError)}
 const shop=await env.DB.prepare('SELECT code,is_hq FROM shops WHERE id=? AND active=1').bind(shopId).first();if(!shop)return bad('no such branch',404);if(shop.is_hq)return bad('Head Office does not create retail bills; select a retail branch.',403);
 let subtotal=0,tax=0;const lines=[];
 for(const raw of b.lines){const qty=Number(raw.qty),rate=Math.round(Number(raw.rate)*100),gst=Number(raw.gst_pct||0);if(!Number.isInteger(qty)||qty<1||!Number.isFinite(rate)||rate<0||!Number.isFinite(gst)||gst<0)return bad('invalid sale line');let product=null,name=String(raw.name||'');if(!raw.is_service){const sku=String(raw.sku||'').trim();if(!sku)return bad('product SKU is required');product=await env.DB.prepare('SELECT id,name,sku FROM products WHERE sku=? AND active=1').bind(sku).first();if(!product)return bad(`product SKU ${sku} is not in the central catalogue`);name=name||product.name;}const base=qty*rate,lineTax=b.gst_mode==='none'?0:Math.round(base*gst/100);subtotal+=base;tax+=lineTax;lines.push({product_id:product?.id??null,name,sku:product?.sku||'',qty,rate_paise:rate,gst_pct:gst,line_paise:base+lineTax,is_service:!!raw.is_service});}
 const discount=Math.max(0,Math.round(Number(b.discount||0)*100)),total=Math.max(0,subtotal+tax-discount),paid=b.paid==null?total:Math.min(total,Math.max(0,Math.round(Number(b.paid)*100))),balance=total-paid,t=stamp();
 const invoice=String(b.invoice_no||`${shop.code}/${new Date().getUTCFullYear()}/${Date.now().toString().slice(-8)}`),saleDate=String(b.sale_date||new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Kolkata'}).format(new Date())),status=b.advance?'saved':balance===0?'paid':paid>0?'partial':'unpaid';
 const checkLines=JSON.stringify(lines.map(x=>({product_id:x.product_id,qty:x.qty,is_service:x.is_service?1:0})));
 const q=[env.DB.prepare(`INSERT INTO sales(uuid,shop_id,customer_name,customer_phone,invoice_no,sale_date,created_at,subtotal_paise,gst_paise,discount_paise,total_paise,paid_paise,balance_paise,payment_mode,gst_mode,status,created_by,device_id) SELECT ?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,? WHERE (?=1 OR NOT EXISTS(SELECT 1 FROM json_each(?) j LEFT JOIN stock st ON st.shop_id=? AND st.product_id=json_extract(j.value,'$.product_id') WHERE json_extract(j.value,'$.is_service')=0 AND COALESCE(st.qty,0)<json_extract(j.value,'$.qty')))` ).bind(b.uuid,shopId,b.customer_name||'',b.customer_phone||'',invoice,saleDate,t,subtotal,tax,discount,total,paid,balance,b.mode||'Cash',b.gst_mode||'gst',status,u.email,b.device_id||null,b.offline_sync?1:0,checkLines,shopId)];
 for(const l of lines)q.push(env.DB.prepare(`INSERT INTO sale_items(sale_id,product_id,name,sku,qty,rate_paise,gst_pct,line_paise,is_service) SELECT id,?,?,?,?,?,?,?,? FROM sales WHERE uuid=?`).bind(l.product_id,l.name,l.sku,l.qty,l.rate_paise,l.gst_pct,l.line_paise,l.is_service?1:0,b.uuid));
 for(const l of lines.filter(x=>x.product_id&&!x.is_service))q.push(env.DB.prepare(`UPDATE stock SET qty=qty-?,updated_at=? WHERE shop_id=? AND product_id=? AND EXISTS(SELECT 1 FROM sales WHERE uuid=?)`).bind(l.qty,t,shopId,l.product_id,b.uuid));
 if(paid>0)q.push(env.DB.prepare(`INSERT OR IGNORE INTO payments(uuid,shop_id,type,party,sale_id,amount_paise,mode,pay_date,note,created_by,created_at) SELECT ?,?,'customer',?,id,?,?,?,'initial bill payment',?,? FROM sales WHERE uuid=?`).bind(`${b.uuid}-initial-payment`,shopId,b.customer_name||'',paid,b.mode||'Cash',saleDate,u.email,t,b.uuid));
 q.push(env.DB.prepare(`INSERT INTO audit_log(at,device_id,user_email,action,ref,detail) SELECT ?,?,?,?,?,? WHERE EXISTS(SELECT 1 FROM sales WHERE uuid=?)`).bind(t,b.device_id||null,u.email,'sale.create',invoice,`total_paise=${total}`,b.uuid));
 if(b.rx&&typeof b.rx==='object')q.push(env.DB.prepare(`INSERT INTO prescriptions(uuid,shop_id,sale_id,rx_no,rx_date,doctor,values_json,created_by,created_at) SELECT ?,?,id,?,?,?,?,?,? FROM sales WHERE uuid=?`).bind(`${b.uuid}-rx`,shopId,invoice,saleDate,String(b.rx.doctor||''),JSON.stringify(b.rx),u.email,t,b.uuid));
 try{await env.DB.batch(q)}catch(e){const retry=await env.DB.prepare('SELECT id,uuid,invoice_no,total_paise,paid_paise,balance_paise,status FROM sales WHERE uuid=?').bind(b.uuid).first();if(retry)return out({...retry,duplicate:true});console.error('sale rejected',e);return bad('sale not saved; check invoice number and stock',409)}
 const saved=await env.DB.prepare('SELECT id,uuid,invoice_no,total_paise,paid_paise,balance_paise,status FROM sales WHERE uuid=?').bind(b.uuid).first();if(!saved)return bad('insufficient branch stock; bill not saved',409);return out(saved);
}
