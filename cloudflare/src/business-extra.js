// Additional Cloudflare D1 routes ported from the Ainak central API.
// Every write is idempotent where the client supplies a UUID and uses D1 batch
// for related rows. Do not expose until the matching migrations are applied.
const ts=()=>new Date().toISOString();
const DEFAULT_WHATSAPP_TEMPLATE=`Namaste {{CUSTOMER_NAME}},\n\nThank you for visiting {{BUSINESS_NAME}}.\n\nPlease find attached your bill (Invoice No: {{INVOICE_NUMBER}}).\n\nBill Amount: ₹{{TOTAL_AMOUNT}}\n\nDate: {{BILL_DATE}}\n\nFor any assistance, please contact us.\n\nThank you for your trust!\n\n{{BUSINESS_NAME}}`;
const json=(x,s=200)=>new Response(JSON.stringify(x),{status:s,headers:{'content-type':'application/json; charset=utf-8','cache-control':'no-store'}});
const bad=(m,s=400)=>json({detail:m},s);
const paise=x=>Math.round((Number(x)||0)*100);
const all=u=>['owner','accountant'].includes(u?.role)||(u?.role==='manager'&&!!u?.is_hq);
const owner=u=>u?.role==='owner';
const manager=u=>u?.role==='manager'&&!!u?.is_hq;
const shopOK=(u,id)=>all(u)||Number(u?.shop_id)===Number(id);
async function audit(env,u,action,ref='',detail='',device=null){return env.DB.prepare('INSERT INTO audit_log(at,device_id,user_email,action,ref,detail) VALUES(?,?,?,?,?,?)').bind(ts(),device,u?.email||'',action,String(ref),String(detail)).run()}
async function body(req){return req.json().catch(()=>null)}
async function shopExists(env,id){return env.DB.prepare('SELECT * FROM shops WHERE id=? AND active=1').bind(Number(id)).first()}

export async function extendedBusinessRoute(req,env,u,url){
 const p=url.pathname,m=req.method;
 // Owner branch directory. Historical rows are never deleted; archive is reversible.
 if(p==='/shops/manage'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can manage the branch directory',403);
  const rows=(await env.DB.prepare(`SELECT sh.*,
    (SELECT COUNT(*) FROM users u2 WHERE u2.shop_id=sh.id AND u2.active=1) active_users,
    (SELECT COUNT(*) FROM sales s WHERE s.shop_id=sh.id) invoice_count,
    (SELECT COUNT(*) FROM customers c WHERE c.shop_id=sh.id) customer_count,
    (SELECT COUNT(*) FROM purchases p WHERE p.shop_id=sh.id) purchase_count,
    (SELECT COUNT(*) FROM transfers t WHERE t.from_shop=sh.id OR t.to_shop=sh.id) transfer_count
    FROM shops sh ORDER BY sh.is_hq DESC,sh.created_at,sh.id`).all()).results;
  return json(rows);
 }
 const branchRestore=p.match(/^\/shops\/(\d+)\/restore$/);
 if(branchRestore&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can restore a branch',403);
  const id=Number(branchRestore[1]),branch=await env.DB.prepare('SELECT id,created_by,active,is_hq FROM shops WHERE id=?').bind(id).first();
  if(!branch)return bad('branch not found',404);if(branch.active)return bad('branch is already active',409);
  await env.DB.batch([env.DB.prepare('UPDATE shops SET active=1,updated_at=? WHERE id=? AND active=0').bind(ts(),id),env.DB.prepare('INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)').bind(ts(),u.email,'shop.restore',id,'branch restored; historical records retained')]);
  return json({ok:true,active:true});
 }
 const branchArchive=p.match(/^\/shops\/(\d+)$/);
 if(branchArchive&&m==='DELETE'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can archive a branch',403);
  const id=Number(branchArchive[1]),branch=await env.DB.prepare('SELECT id,code,created_by,active,is_hq FROM shops WHERE id=?').bind(id).first();
  if(!branch)return bad('branch not found',404);if(Number(branch.is_hq))return bad('the primary Head Office branch cannot be archived',409);if(!Number(branch.active))return bad('branch is already archived',409);
  const assigned=Number((await env.DB.prepare('SELECT COUNT(*) c FROM users WHERE shop_id=? AND active=1').bind(id).first())?.c||0);
  if(assigned)return bad('reassign or disable active staff logins before archiving this branch',409);
  const t=ts();await env.DB.batch([env.DB.prepare('UPDATE shops SET active=0,updated_at=? WHERE id=? AND active=1').bind(t,id),env.DB.prepare('INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)').bind(t,u.email,'shop.archive',branch.code,'soft archive; historical records retained')]);
  return json({ok:true,active:false,archived:true});
 }
 // Central invoice contacts: readable by authenticated staff; editable only by owner.
 if(p==='/settings/invoice-contact'&&m==='GET'){
  if(!u)return bad('sign in first',401);
  const rows=(await env.DB.prepare('SELECT key,value FROM app_settings WHERE key IN (?,?,?,?)').bind('customer_care_phone','invoice_website','support_email','whatsapp_message_template').all()).results;
  const values=Object.fromEntries(rows.map(x=>[x.key,x.value]));
  return json({customer_care_phone:values.customer_care_phone||'',website:values.invoice_website||'https://theainak.in',support_email:values.support_email||'',whatsapp_template:values.whatsapp_message_template||DEFAULT_WHATSAPP_TEMPLATE});
 }
 if(p==='/settings/invoice-contact'&&m==='PATCH'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can edit central invoice contacts',403);
  const b=await body(req);if(!b)return bad('invalid JSON');
  const map={customer_care_phone:'customer_care_phone',website:'invoice_website',support_email:'support_email',whatsapp_template:'whatsapp_message_template'};
  const t=ts(),q=[];
  for(const [field,key] of Object.entries(map))if(Object.hasOwn(b,field)){
   const raw=String(b[field]||'').trim(),max=field==='whatsapp_template'?2000:240;
   if(raw.length>max)return bad(`${field} must be ${max} characters or fewer`);
   const value=raw;
   if(field==='website'&&value&&!/^https?:\/\//i.test(value))return bad('website must begin with http:// or https://');
   if(field==='support_email'&&value&&!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value))return bad('enter a valid support email address');
   q.push(env.DB.prepare('INSERT INTO app_settings(key,value,updated_at,updated_by) VALUES(?,?,?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value,updated_at=excluded.updated_at,updated_by=excluded.updated_by').bind(key,value,t,u.email));
  }
  if(!q.length)return bad('no central invoice contact fields supplied');
  q.push(env.DB.prepare('INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)').bind(t,u.email,'invoice.contact.edit','central','customer care, website and email updated'));
  await env.DB.batch(q);
  const rows=(await env.DB.prepare('SELECT key,value FROM app_settings WHERE key IN (?,?,?,?)').bind('customer_care_phone','invoice_website','support_email','whatsapp_message_template').all()).results;
  const values=Object.fromEntries(rows.map(x=>[x.key,x.value]));
  return json({ok:true,customer_care_phone:values.customer_care_phone||'',website:values.invoice_website||'https://theainak.in',support_email:values.support_email||'',whatsapp_template:values.whatsapp_message_template||DEFAULT_WHATSAPP_TEMPLATE});
 }
 // Branch manager submits a selected stock return; submitted quantities leave branch-available stock immediately.
 if(p==='/stock/returns/request'&&m==='POST'){
  if(!u)return bad('sign in first',401);
  if(u.role!=='manager'||u.is_hq||!u.shop_id)return bad('only an assigned branch manager can submit stock returns',403);
  const b=await body(req);if(!b)return bad('invalid JSON');
  if(!b.uuid||!Array.isArray(b.lines)||!b.lines.length||b.lines.length>100)return bad('return UUID and 1–100 lines are required');
  const branch=await shopExists(env,u.shop_id);if(!branch||branch.is_hq)return bad('returns must originate from an active retail branch',403);
  const seen=new Set(),lines=[];
  for(const x of b.lines){
   const sku=String(x.sku||'').trim().toUpperCase(),qty=Number(x.qty),condition=String(x.condition||'');
   if(!sku||!Number.isInteger(qty)||qty<1||!['saleable','defective','old'].includes(condition))return bad('each line needs a SKU, positive whole quantity, and saleable/defective/old condition');
   if(seen.has(sku))return bad(`duplicate SKU ${sku}; combine quantities`);seen.add(sku);
   const product=await env.DB.prepare('SELECT id,sku,name FROM products WHERE sku=? AND active=1').bind(sku).first();if(!product)return bad(`product ${sku} not found`,404);
   const stock=await env.DB.prepare('SELECT qty FROM stock WHERE shop_id=? AND product_id=?').bind(branch.id,product.id).first();if(Number(stock?.qty||0)<qty)return bad(`insufficient branch stock for ${sku}`,409);
   lines.push({product_id:product.id,sku,qty,condition,note:String(x.note||'').slice(0,240)});
  }
  const t=ts(),q=[env.DB.prepare("INSERT INTO stock_return_requests(uuid,from_shop,status,requested_by,created_at,note) VALUES(?,?,'in_transit',?,?,?)").bind(b.uuid,branch.id,u.email,t,String(b.note||'').slice(0,500))];
  for(const x of lines){q.push(env.DB.prepare('INSERT INTO stock_return_items(request_id,product_id,requested_qty,condition,note) SELECT id,?,?,?,? FROM stock_return_requests WHERE uuid=?').bind(x.product_id,x.qty,x.condition,x.note,b.uuid));q.push(env.DB.prepare('UPDATE stock SET qty=qty-?,updated_at=? WHERE shop_id=? AND product_id=?').bind(x.qty,t,branch.id,x.product_id))}
  q.push(env.DB.prepare("INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)").bind(t,u.email,'stock.return.request',b.uuid,`branch=${branch.code}; lines=${lines.length}`));
  try{await env.DB.batch(q)}catch(e){console.error('stock return request rejected',e);return bad('return was not submitted; branch stock was not changed',409)}
  return json({ok:true,uuid:b.uuid,status:'in_transit',lines:lines.length});
 }
 if(p==='/stock/returns/mine'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(u.role!=='manager'||u.is_hq||!u.shop_id)return bad('only an assigned branch manager can view branch return requests',403);
  const rows=(await env.DB.prepare('SELECT r.*,s.code branch_code,s.name branch_name FROM stock_return_requests r JOIN shops s ON s.id=r.from_shop WHERE r.from_shop=? ORDER BY r.id DESC LIMIT 100').bind(u.shop_id).all()).results;
  for(const r of rows)r.items=(await env.DB.prepare('SELECT i.*,p.sku,p.name FROM stock_return_items i JOIN products p ON p.id=i.product_id WHERE i.request_id=? ORDER BY i.id').bind(r.id).all()).results;
  return json(rows);
 }
 if(p==='/stock/returns/pending'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can review branch returns',403);
  const rows=(await env.DB.prepare("SELECT r.*,s.code branch_code,s.name branch_name FROM stock_return_requests r JOIN shops s ON s.id=r.from_shop WHERE r.status='in_transit' ORDER BY r.id").all()).results;
  for(const r of rows)r.items=(await env.DB.prepare('SELECT i.*,p.sku,p.name FROM stock_return_items i JOIN products p ON p.id=i.product_id WHERE i.request_id=? ORDER BY i.id').bind(r.id).all()).results;
  return json(rows);
 }
 const returnMatch=p.match(/^\/stock\/returns\/(\d+)\/receive$/);
 if(returnMatch&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can confirm branch returns',403);
  const id=Number(returnMatch[1]),r=await env.DB.prepare("SELECT * FROM stock_return_requests WHERE id=? AND status='in_transit'").bind(id).first();if(!r)return bad('pending branch return not found',404);
  const b=await body(req);if(!b)return bad('invalid JSON');if(!Array.isArray(b.lines))return bad('reviewed lines are required');
  const items=(await env.DB.prepare('SELECT * FROM stock_return_items WHERE request_id=? ORDER BY id').bind(id).all()).results;
  if(b.lines.length!==items.length)return bad('review every return line exactly once');
  const submitted=new Map();for(const x of b.lines){const itemId=Number(x.item_id),accepted=Number(x.accepted_qty),disposition=String(x.disposition||'');if(submitted.has(itemId)||!Number.isInteger(accepted)||!['saleable','quarantine','writeoff'].includes(disposition))return bad('invalid or duplicate review line');submitted.set(itemId,{accepted,disposition})}
  for(const item of items){const x=submitted.get(Number(item.id));if(!x||x.accepted<0||x.accepted>Number(item.requested_qty))return bad('accepted quantity must be between zero and requested quantity for every line')}
  const hq=await env.DB.prepare('SELECT id FROM shops WHERE is_hq=1 AND active=1 ORDER BY id LIMIT 1').first();if(!hq)return bad('active Head Office branch not found',500);
  const t=ts(),q=[env.DB.prepare("UPDATE stock_return_requests SET status='processing' WHERE id=? AND status='in_transit'").bind(id)];
  for(const item of items){const x=submitted.get(Number(item.id));q.push(env.DB.prepare("UPDATE stock_return_items SET accepted_qty=?,disposition=? WHERE id=? AND request_id=? AND EXISTS(SELECT 1 FROM stock_return_requests WHERE id=? AND status='processing')").bind(x.accepted,x.disposition,item.id,id,id));
   if(x.accepted&&x.disposition==='saleable')q.push(env.DB.prepare("INSERT INTO stock(shop_id,product_id,qty,updated_at) SELECT ?,product_id,?,? FROM stock_return_items WHERE id=? AND EXISTS(SELECT 1 FROM stock_return_requests WHERE id=? AND status='processing') ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=qty+excluded.qty,updated_at=excluded.updated_at").bind(hq.id,x.accepted,t,item.id,id));
   if(x.accepted&&x.disposition==='quarantine')q.push(env.DB.prepare("INSERT INTO stock_quarantine(request_id,return_item_id,product_id,source_shop,qty,condition,note,created_at) SELECT ?,id,product_id,?,accepted_qty,condition,note,? FROM stock_return_items WHERE id=? AND accepted_qty>0 AND disposition='quarantine' AND EXISTS(SELECT 1 FROM stock_return_requests WHERE id=? AND status='processing')").bind(id,r.from_shop,t,item.id,id));
   const rejected=Number(item.requested_qty)-x.accepted;if(rejected)q.push(env.DB.prepare("INSERT INTO stock(shop_id,product_id,qty,updated_at) SELECT ?,product_id,?,? FROM stock_return_items WHERE id=? AND EXISTS(SELECT 1 FROM stock_return_requests WHERE id=? AND status='processing') ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=qty+excluded.qty,updated_at=excluded.updated_at").bind(r.from_shop,rejected,t,item.id,id));
  }
  q.push(env.DB.prepare("UPDATE stock_return_requests SET status='received',received_by=?,received_at=? WHERE id=? AND status='processing'").bind(u.email,t,id));
  q.push(env.DB.prepare("INSERT INTO audit_log(at,user_email,action,ref,detail) SELECT ?,?,'stock.return.receive',?,? WHERE EXISTS(SELECT 1 FROM stock_return_requests WHERE id=? AND status='received')").bind(t,u.email,r.uuid,`source=${r.from_shop}; lines=${items.length}`,id));
  try{await env.DB.batch(q)}catch(e){console.error('stock return receipt rejected',e);return bad('return review was not completed; refresh and verify the request status',409)}
  const saved=await env.DB.prepare('SELECT status FROM stock_return_requests WHERE id=?').bind(id).first();if(saved?.status!=='received')return bad('return was already handled or is no longer pending',409);
  return json({ok:true,status:'received',request_id:id});
 }
 // Shops configuration
 if(p==='/shops'&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can open a branch',403);
  const b=await body(req);if(!b)return bad('invalid JSON');const code=String(b.code||'').trim().toUpperCase(),name=String(b.name||'').trim();if(!code||!name)return bad('branch code and name are required');
  const t=ts();try{const r=await env.DB.prepare('INSERT INTO shops(code,name,location,address,phone,gstin,upi_id,footer_note,updated_at,created_at,created_by) VALUES(?,?,?,?,?,?,?,?,?,?,?)').bind(code,name,b.location||'',b.address||'',b.phone||'',String(b.gstin||'').toUpperCase(),b.upi_id||'',b.footer_note||'',t,t,u.email).run();const products=(await env.DB.prepare('SELECT id FROM products WHERE active=1').all()).results;await env.DB.batch(products.map(x=>env.DB.prepare('INSERT OR IGNORE INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,0,?)').bind(r.meta.last_row_id,x.id,t)));await audit(env,u,'shop.create',code);return json({id:r.meta.last_row_id,created_at:t,created_by:u.email})}catch{return bad('that shop code already exists',409)}
 }
 const shopMatch=p.match(/^\/shops\/(\d+)$/);
 if(shopMatch&&m==='PATCH'){
  if(!u)return bad('sign in first',401);const id=Number(shopMatch[1]);if(!owner(u)&&!shopOK(u,id))return bad('not allowed',403);const b=await body(req);if(!b)return bad('invalid JSON');const allowed=['name','location','address','phone','gstin','upi_id','footer_note'],fields=Object.entries(b).filter(([k])=>allowed.includes(k));if(!fields.length)return bad('nothing to change');await env.DB.prepare(`UPDATE shops SET ${fields.map(([k])=>`${k}=?`).join(',')},updated_at=? WHERE id=?`).bind(...fields.map(([,v])=>v),ts(),id).run();await audit(env,u,'shop.edit',id,fields.map(([k])=>k).join(','));return json({ok:true});
 }
 // Suppliers
 if(p==='/suppliers'&&m==='GET'){
  if(!u)return bad('sign in first',401);return json((await env.DB.prepare('SELECT * FROM suppliers WHERE active=1 ORDER BY name COLLATE NOCASE').all()).results);
 }
 if(p==='/suppliers'&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!(owner(u)||manager(u)))return bad('only owner or Head Office can add suppliers',403);const b=await body(req);if(!b)return bad('invalid JSON');const name=String(b.name||'').trim();if(!name)return bad('supplier name is required');const r=await env.DB.prepare('INSERT INTO suppliers(name,contact_person,phone,email,gstin,address,notes,updated_at) VALUES(?,?,?,?,?,?,?,?)').bind(name,b.contact_person||'',b.phone||'',b.email||'',String(b.gstin||'').toUpperCase(),b.address||'',b.notes||'',ts()).run();await audit(env,u,'supplier.create',name);return json({id:r.meta.last_row_id});
 }
 const sup=p.match(/^\/suppliers\/(\d+)$/);
 if(sup&&m==='PATCH'){
  if(!u)return bad('sign in first',401);if(!['owner','manager'].includes(u.role))return bad('not allowed',403);const b=await body(req);if(!b)return bad('invalid JSON');const keys=['name','contact_person','phone','email','gstin','address','notes'],f=Object.entries(b).filter(([k])=>keys.includes(k));if(!f.length)return bad('nothing to change');await env.DB.prepare(`UPDATE suppliers SET ${f.map(([k])=>`${k}=?`).join(',')},updated_at=? WHERE id=?`).bind(...f.map(([,v])=>v),ts(),Number(sup[1])).run();await audit(env,u,'supplier.edit',sup[1]);return json({ok:true});
 }
 if(sup&&m==='DELETE'){
  if(!u)return bad('sign in first',401);if(!['owner','manager'].includes(u.role))return bad('not allowed',403);const id=Number(sup[1]),used=Number((await env.DB.prepare('SELECT COUNT(*) c FROM purchases WHERE supplier_id=?').bind(id).first())?.c||0);if(used)await env.DB.prepare('UPDATE suppliers SET active=0,updated_at=? WHERE id=?').bind(ts(),id).run();else await env.DB.prepare('DELETE FROM suppliers WHERE id=?').bind(id).run();await audit(env,u,'supplier.delete',id,`used=${used}`);return json({deleted:!used,hidden_instead:!!used,invoices:used});
 }
 // Purchase receiving at HO. Supports existing SKU and optionally new_item lines.
 if(p==='/purchases'&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!(owner(u)||manager(u)))return bad('only owner or Head Office can receive purchases',403);const b=await body(req);if(!b)return bad('invalid JSON');if(!b.uuid||!Array.isArray(b.lines)||!b.lines.length)return bad('purchase UUID and lines are required');const old=await env.DB.prepare('SELECT id,uuid,total_paise FROM purchases WHERE uuid=?').bind(b.uuid).first();if(old)return json({...old,duplicate:true});const shop=await shopExists(env,b.shop_id);if(!shop)return bad('no such branch',404);if(!shop.is_hq)return bad('purchases must be recorded at Head Office',403);const lines=[];
  for(const x of b.lines){const qty=Number(x.qty),rate=paise(x.rate),gst=Number(x.gst_pct||0);if(!Number.isInteger(qty)||qty<1||rate<0||gst<0)return bad('invalid purchase line');let prod;if(x.new_item){const n=x.new_item;const sku=String(n.sku||`SKU${Date.now()}${Math.floor(Math.random()*1000)}`).trim().toUpperCase();try{const r=await env.DB.prepare('INSERT INTO products(sku,name,category,brand,cost_paise,mrp_paise,gst_pct,low_stock,updated_at) VALUES(?,?,?,?,?,?,?,?,?)').bind(sku,String(n.name||'').trim(),n.category||'Frames',n.brand||'',rate,paise(n.mrp),gst,5,ts()).run();prod={id:r.meta.last_row_id,sku};await env.DB.prepare('INSERT OR IGNORE INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,0,?)').bind(shop.id,prod.id,ts()).run()}catch{return bad('new item SKU already exists or item name is missing',409)}}else{prod= x.product_id?await env.DB.prepare('SELECT id,sku FROM products WHERE id=? AND active=1').bind(Number(x.product_id)).first():await env.DB.prepare('SELECT id,sku FROM products WHERE sku=? AND active=1').bind(String(x.sku||'').trim()).first();if(!prod)return bad(`product ${x.sku||x.product_id} not found`,404)}lines.push({product_id:prod.id,qty,rate,gst,line:qty*rate+Math.round(qty*rate*gst/100)})}
  const total=lines.reduce((a,x)=>a+x.line,0),date=String(b.bill_date||new Date().toISOString().slice(0,10)),t=ts();const q=[env.DB.prepare('INSERT INTO purchases(uuid,shop_id,supplier_id,supplier,bill_no,bill_date,total_paise,paid_paise,photo,created_by,device_id,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)').bind(b.uuid,shop.id,b.supplier_id||null,b.supplier||'',b.bill_no||'',date,total,paise(b.paid||0),b.photo||'',u.email,b.device_id||null,t)];
  // resolve purchase row id from UUID inside each statement so D1 batch is atomic
  for(const x of lines){q.push(env.DB.prepare('INSERT INTO purchase_items(purchase_id,product_id,qty,rate_paise,gst_pct,line_paise) SELECT id,?,?,?,?,? FROM purchases WHERE uuid=?').bind(x.product_id,x.qty,x.rate,x.gst,x.line,b.uuid));q.push(env.DB.prepare('INSERT INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,?,?) ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=qty+excluded.qty,updated_at=excluded.updated_at').bind(shop.id,x.product_id,x.qty,t))}
  q.push(env.DB.prepare('INSERT INTO audit_log(at,device_id,user_email,action,ref,detail) VALUES(?,?,?,?,?,?)').bind(t,b.device_id||null,u.email,'purchase.create',b.bill_no||b.uuid,`total_paise=${total}`));try{await env.DB.batch(q)}catch(e){console.error(e);return bad('purchase could not be saved atomically',409)}return json({id:(await env.DB.prepare('SELECT id,total_paise FROM purchases WHERE uuid=?').bind(b.uuid).first()).id,total_paise:total});
 }
 // HO stock transfer; UUID makes retries safe.
 if(p==='/transfers'&&m==='POST'){
  if(!u)return bad('sign in first',401);
  if(!(owner(u)||manager(u)))return bad('only owner or Head Office can transfer stock',403);
  const b=await body(req);if(!b)return bad('invalid JSON');
  if(!b.uuid||!Array.isArray(b.items)||!b.items.length)return bad('transfer UUID and items are required');
  const old=await env.DB.prepare('SELECT id,uuid,status FROM transfers WHERE uuid=?').bind(b.uuid).first();
  if(old)return json({...old,duplicate:true});
  const from=await shopExists(env,b.from_shop),to=await shopExists(env,b.to_shop);
  if(!from||!to)return bad('invalid source or destination branch',404);
  if(!from.is_hq)return bad('stock must be transferred from Head Office',403);
  if(from.id===to.id)return bad('source and destination must differ');
  const ls=[];
  for(const x of b.items){
   const prod=x.product_id?await env.DB.prepare('SELECT id,sku FROM products WHERE id=? AND active=1').bind(Number(x.product_id)).first():await env.DB.prepare('SELECT id,sku FROM products WHERE sku=? AND active=1').bind(String(x.sku||'').trim()).first();
   const qty=Number(x.qty);
   if(!prod)return bad(`product ${x.sku||x.product_id} not found`,404);
   if(!Number.isInteger(qty)||qty<1)return bad('quantity must be a positive integer');
   const stock=await env.DB.prepare('SELECT qty FROM stock WHERE shop_id=? AND product_id=?').bind(from.id,prod.id).first();
   if(Number(stock?.qty||0)<qty)return bad(`insufficient HO stock for ${prod.sku}`,409);
   ls.push({id:Number(prod.id),qty});
  }
  const t=ts(),date=b.transfer_date||new Date().toISOString().slice(0,10);
  const q=[env.DB.prepare(`INSERT INTO transfers(uuid,from_shop,to_shop,transfer_date,note,status,created_by,created_at)
   SELECT ?,?,?,?,?,?,?,? WHERE NOT EXISTS(
    SELECT 1 FROM json_each(?) j LEFT JOIN stock st ON st.shop_id=? AND st.product_id=CAST(json_extract(j.value,'$.id') AS INTEGER)
    WHERE COALESCE(st.qty,0)<CAST(json_extract(j.value,'$.qty') AS INTEGER))`)
    .bind(b.uuid,from.id,to.id,date,b.note||'','received',u.email,t,JSON.stringify(ls),from.id)];
  for(const x of ls){
   q.push(env.DB.prepare('INSERT INTO transfer_items(transfer_id,product_id,qty) SELECT id,?,? FROM transfers WHERE uuid=?').bind(x.id,x.qty,b.uuid));
   q.push(env.DB.prepare('UPDATE stock SET qty=qty-?,updated_at=? WHERE shop_id=? AND product_id=? AND qty>=? AND EXISTS(SELECT 1 FROM transfers WHERE uuid=?)').bind(x.qty,t,from.id,x.id,x.qty,b.uuid));
   q.push(env.DB.prepare(`INSERT INTO stock(shop_id,product_id,qty,updated_at) SELECT ?,?,?,? WHERE EXISTS(SELECT 1 FROM transfers WHERE uuid=?)
    ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=qty+excluded.qty,updated_at=excluded.updated_at`).bind(to.id,x.id,x.qty,t,b.uuid));
  }
  q.push(env.DB.prepare('INSERT INTO audit_log(at,device_id,user_email,action,ref,detail) SELECT ?,?,?,?,?,? WHERE EXISTS(SELECT 1 FROM transfers WHERE uuid=?)').bind(t,b.device_id||null,u.email,'stock.transfer',b.uuid,`${from.code}->${to.code}`,b.uuid));
  try{await env.DB.batch(q)}catch(e){console.error(e);return bad('transfer could not be completed; verify available stock',409)}
  const saved=await env.DB.prepare('SELECT id,status FROM transfers WHERE uuid=?').bind(b.uuid).first();
  if(!saved)return bad('insufficient stock; transfer was not recorded',409);
  return json({id:saved.id,status:saved.status});
 }
 // Expenses and receivables
 if(p==='/expenses'&&m==='POST'){
  if(!u)return bad('sign in first',401);if(!['owner','manager'].includes(u.role))return bad('accountant access is read-only',403);const b=await body(req);if(!b)return bad('invalid JSON');if(!b.uuid||!b.head||Number(b.amount)<=0)return bad('uuid, expense head and positive amount are required');if(!shopOK(u,b.shop_id))return bad('not allowed for this branch',403);const old=await env.DB.prepare('SELECT id FROM expenses WHERE uuid=?').bind(b.uuid).first();if(old)return json({id:old.id,duplicate:true});const r=await env.DB.prepare('INSERT INTO expenses(uuid,shop_id,head,amount_paise,pay_date,mode,note,created_by,created_at) VALUES(?,?,?,?,?,?,?,?,?)').bind(b.uuid,b.shop_id,String(b.head).trim(),paise(b.amount),b.pay_date||new Date().toISOString().slice(0,10),b.mode||'Cash',b.note||'',u.email,ts()).run();await audit(env,u,'expense.create',b.head,`amount_paise=${paise(b.amount)}`,b.device_id);return json({id:r.meta.last_row_id});
 }
 if(p==='/expenses'&&m==='GET'){
  if(!u)return bad('sign in first',401);const sid=url.searchParams.get('shop_id');if(sid&&!shopOK(u,sid))return bad('not allowed for this branch',403);let q;if(sid)q=env.DB.prepare('SELECT * FROM expenses WHERE shop_id=? ORDER BY id DESC LIMIT 300').bind(Number(sid));else if(all(u))q=env.DB.prepare('SELECT * FROM expenses ORDER BY id DESC LIMIT 300');else q=env.DB.prepare('SELECT * FROM expenses WHERE shop_id=? ORDER BY id DESC LIMIT 300').bind(Number(u.shop_id));return json((await q.all()).results);
 }
 if(p==='/receivables'&&m==='GET'){
  if(!u)return bad('sign in first',401);let q;if(all(u))q=env.DB.prepare("SELECT s.*,sh.code shop_code FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE s.balance_paise>0 AND s.status!='returned' ORDER BY s.sale_date DESC LIMIT 500");else q=env.DB.prepare("SELECT s.*,sh.code shop_code FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE s.shop_id=? AND s.balance_paise>0 AND s.status!='returned' ORDER BY s.sale_date DESC LIMIT 500").bind(u.shop_id);return json((await q.all()).results);
 }
 // Sales list/detail, full return, delivery collections
 if(p==='/sales'&&m==='GET'){
  if(!u)return bad('sign in first',401);const sid=url.searchParams.get('shop_id'),day=url.searchParams.get('day'),status=url.searchParams.get('status'),limit=Math.min(200,Math.max(1,Number(url.searchParams.get('limit')||100)));if(sid&&!shopOK(u,sid))return bad('not allowed for this branch',403);let sql='SELECT s.*,sh.code shop_code,sh.name shop_name FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE 1=1',args=[];if(sid){sql+=' AND s.shop_id=?';args.push(Number(sid))}else if(!all(u)){sql+=' AND s.shop_id=?';args.push(u.shop_id)}if(day){sql+=' AND s.sale_date=?';args.push(day)}if(status){sql+=' AND s.status=?';args.push(status)}sql+=' ORDER BY s.id DESC LIMIT ?';args.push(limit);return json((await env.DB.prepare(sql).bind(...args).all()).results);
 }
 const sale=p.match(/^\/sales\/(\d+)$/);
 if(sale&&m==='GET'){
  if(!u)return bad('sign in first',401);const row=await env.DB.prepare('SELECT s.*,sh.code shop_code,sh.name shop_name,sh.id shop_id FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE s.id=?').bind(Number(sale[1])).first();if(!row)return bad('sale not found',404);if(!shopOK(u,row.shop_id))return bad('not allowed',403);const items=(await env.DB.prepare('SELECT * FROM sale_items WHERE sale_id=? ORDER BY id').bind(row.id).all()).results;const rx=await env.DB.prepare('SELECT * FROM prescriptions WHERE sale_id=? ORDER BY id DESC LIMIT 1').bind(row.id).first();return json({...row,items,rx:rx?{...rx,values:JSON.parse(rx.values_json||'{}')}:null,shop:{name:row.shop_name}});
 }
 const saleAction=p.match(/^\/sales\/(\d+)\/(return|deliver)$/);
 if(saleAction&&m==='POST'&&saleAction[2]==='return'){
  if(!u)return bad('sign in first',401);
  const id=Number(saleAction[1]),s=await env.DB.prepare('SELECT * FROM sales WHERE id=?').bind(id).first();
  if(!s)return bad('sale not found',404);if(!shopOK(u,s.shop_id))return bad('not allowed',403);
  if(s.status==='returned')return json({ok:true,duplicate:true});
  const items=(await env.DB.prepare('SELECT product_id,qty,is_service FROM sale_items WHERE sale_id=?').bind(id).all()).results;
  const t=ts(),eventId=crypto.randomUUID(),q=[env.DB.prepare(`INSERT INTO sale_events(uuid,sale_id,event_type,created_at)
   SELECT ?,?,'return',? WHERE EXISTS(SELECT 1 FROM sales WHERE id=? AND status!='returned')`).bind(eventId,id,t,id)];
  for(const x of items)if(x.product_id&&!x.is_service)q.push(env.DB.prepare(`UPDATE stock SET qty=qty+?,updated_at=? WHERE shop_id=? AND product_id=?
   AND EXISTS(SELECT 1 FROM sale_events WHERE uuid=?)`).bind(x.qty,t,s.shop_id,x.product_id,eventId));
  q.push(env.DB.prepare(`INSERT INTO payments(uuid,shop_id,type,party,sale_id,amount_paise,mode,pay_date,note,created_by,created_at)
   SELECT ?,shop_id,'refund',customer_name,id,paid_paise,payment_mode,?,'full sale return refund',?,? FROM sales
   WHERE id=? AND paid_paise>0 AND EXISTS(SELECT 1 FROM sale_events WHERE uuid=?)`).bind(`${eventId}-refund`,new Date().toISOString().slice(0,10),u.email,t,id,eventId));
  q.push(env.DB.prepare(`UPDATE sales SET status='returned',balance_paise=0 WHERE id=? AND EXISTS(SELECT 1 FROM sale_events WHERE uuid=?)`).bind(id,eventId));
  q.push(env.DB.prepare(`INSERT INTO audit_log(at,user_email,action,ref,detail) SELECT ?,?,?,?,? WHERE EXISTS(SELECT 1 FROM sale_events WHERE uuid=?)`).bind(t,u.email,'sale.return',s.invoice_no,`full return; stock restored; refund_paise=${s.paid_paise}`,eventId));
  try{await env.DB.batch(q)}catch(e){console.error(e);return bad('return could not be recorded safely',409)}
  const event=await env.DB.prepare('SELECT uuid FROM sale_events WHERE uuid=?').bind(eventId).first();
  if(!event)return json({ok:true,duplicate:true});
  return json({ok:true,refund_paise:s.paid_paise});
 }
 if(saleAction&&m==='POST'&&saleAction[2]==='deliver'){
  if(!u)return bad('sign in first',401);const id=Number(saleAction[1]),b=await body(req);if(!b)return bad('invalid JSON');const s=await env.DB.prepare('SELECT * FROM sales WHERE id=?').bind(id).first();if(!s)return bad('sale not found',404);if(!shopOK(u,s.shop_id))return bad('not allowed',403);const amount=paise(b.amount);if(amount<=0||amount>s.balance_paise)return bad('amount exceeds outstanding balance',409);const uid=String(b.uuid||crypto.randomUUID()),t=ts();try{await env.DB.batch([env.DB.prepare('INSERT INTO payments(uuid,shop_id,type,party,sale_id,amount_paise,mode,pay_date,note,created_by,created_at) VALUES(?,?,\'customer\',?,?,?,?,?,?,?,?)').bind(uid,s.shop_id,s.customer_name||'',id,amount,b.mode||'Cash',b.delivery_date||new Date().toISOString().slice(0,10),'delivery collection',u.email,t),env.DB.prepare('UPDATE sales SET paid_paise=paid_paise+?,balance_paise=balance_paise-?,status=CASE WHEN balance_paise-?<=0 THEN \'paid\' ELSE \'partial\' END WHERE id=?').bind(amount,amount,amount,id),env.DB.prepare('INSERT INTO audit_log(at,user_email,action,ref,detail) VALUES(?,?,?,?,?)').bind(t,u.email,'sale.delivery_payment',s.invoice_no,`amount_paise=${amount}`)]);return json({ok:true,paid_paise:s.paid_paise+amount,balance_paise:s.balance_paise-amount})}catch(e){console.error(e);return bad('delivery payment could not be recorded',409)}
 }
 // Date-filtered finance and tax reports with branch scoping.
 if((p==='/reports/day'||p==='/reports/month'||p==='/reports/gst'||p==='/reports/profit')&&m==='GET'){
  if(!u)return bad('sign in first',401);if(p==='/reports/profit'&&!(owner(u)||manager(u)))return bad('profit and loss is restricted to owner / Head Office',403);
  const day=url.searchParams.get('day')||new Date().toISOString().slice(0,10),month=url.searchParams.get('month')||day.slice(0,7);
  const scoped=!all(u),sid=Number(u.shop_id||0);
  if(p==='/reports/day'){
   const totals=await env.DB.prepare(`SELECT COUNT(*) bills,COALESCE(SUM(total_paise),0) total,COALESCE(SUM(paid_paise),0) paid,COALESCE(SUM(balance_paise),0) due,COALESCE(SUM(gst_paise),0) gst FROM sales WHERE sale_date=? AND status!='returned'${scoped?' AND shop_id=?':''}`).bind(day,...(scoped?[sid]:[])).first();
   const expenses=await env.DB.prepare(`SELECT COALESCE(SUM(amount_paise),0) expenses FROM expenses WHERE pay_date=?${scoped?' AND shop_id=?':''}`).bind(day,...(scoped?[sid]:[])).first();
   const per=(await env.DB.prepare(`SELECT sh.code shop_code,COUNT(*) bills,SUM(s.total_paise) total,SUM(s.paid_paise) paid,SUM(s.balance_paise) due FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE s.sale_date=? AND s.status!='returned'${scoped?' AND s.shop_id=?':''} GROUP BY sh.id ORDER BY sh.id`).bind(day,...(scoped?[sid]:[])).all()).results;
   return json({date:day,totals,expenses:expenses.expenses,per_shop:per});
  }
  if(p==='/reports/month'){
   const rows=(await env.DB.prepare(`SELECT sale_date day,COUNT(*) bills,SUM(total_paise) total,SUM(paid_paise) paid FROM sales WHERE sale_date LIKE ? AND status!='returned'${scoped?' AND shop_id=?':''} GROUP BY sale_date ORDER BY sale_date`).bind(month+'%',...(scoped?[sid]:[])).all()).results;
   const top=(await env.DB.prepare(`SELECT si.name,SUM(si.qty) qty,SUM(si.line_paise) revenue FROM sale_items si JOIN sales s ON s.id=si.sale_id WHERE s.sale_date LIKE ? AND s.status!='returned'${scoped?' AND s.shop_id=?':''} GROUP BY si.name ORDER BY revenue DESC LIMIT 10`).bind(month+'%',...(scoped?[sid]:[])).all()).results;
   return json({month,by_day:rows,top_items:top});
  }
  if(p==='/reports/gst'){
   const by_rate=(await env.DB.prepare(`SELECT si.gst_pct,SUM(si.qty*si.rate_paise) taxable,SUM(ROUND(si.qty*si.rate_paise*si.gst_pct/100)) tax FROM sale_items si JOIN sales s ON s.id=si.sale_id WHERE s.sale_date LIKE ? AND s.status!='returned'${scoped?' AND s.shop_id=?':''} GROUP BY si.gst_pct ORDER BY si.gst_pct`).bind(month+'%',...(scoped?[sid]:[])).all()).results;
   const by_shop=(await env.DB.prepare(`SELECT sh.code shop_code,sh.gstin,COUNT(*) bills,SUM(s.total_paise) total,SUM(s.gst_paise) gst FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE s.sale_date LIKE ? AND s.status!='returned'${scoped?' AND s.shop_id=?':''} GROUP BY sh.id ORDER BY sh.id`).bind(month+'%',...(scoped?[sid]:[])).all()).results;
   const purchase=await env.DB.prepare(`SELECT COALESCE(SUM(ROUND(pi.qty*pi.rate_paise*pi.gst_pct/100)),0) gst FROM purchase_items pi JOIN purchases p ON p.id=pi.purchase_id WHERE p.bill_date LIKE ?${scoped?' AND p.shop_id=?':''}`).bind(month+'%',...(scoped?[sid]:[])).first();
   return json({month,by_rate,by_shop,purchase_gst:purchase.gst});
  }
  const from=url.searchParams.get('from_')||month+'-01',to=url.searchParams.get('to')||day;
  const sales=await env.DB.prepare(`SELECT COALESCE(SUM(si.line_paise),0) revenue,COALESCE(SUM(si.qty*p.cost_paise),0) cost FROM sale_items si JOIN sales s ON s.id=si.sale_id LEFT JOIN products p ON p.id=si.product_id WHERE s.sale_date BETWEEN ? AND ? AND s.status!='returned'${scoped?' AND s.shop_id=?':''}`).bind(from,to,...(scoped?[sid]:[])).first();
  const exp=await env.DB.prepare(`SELECT COALESCE(SUM(amount_paise),0) v FROM expenses WHERE pay_date BETWEEN ? AND ?${scoped?' AND shop_id=?':''}`).bind(from,to,...(scoped?[sid]:[])).first();
  return json({from,to,revenue:sales.revenue,cost_of_goods:sales.cost,gross_profit:sales.revenue-sales.cost,expenses:exp.v,net_profit:sales.revenue-sales.cost-exp.v});
 }
 // Audit and device visibility
 if(p==='/audit'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(!['owner','accountant'].includes(u.role))return bad('not allowed',403);const limit=Math.min(500,Math.max(1,Number(url.searchParams.get('limit')||100)));return json((await env.DB.prepare('SELECT * FROM audit_log ORDER BY id DESC LIMIT ?').bind(limit).all()).results);
 }
 if(p==='/devices'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(!['owner','accountant'].includes(u.role))return bad('not allowed',403);return json((await env.DB.prepare('SELECT d.*,s.code shop_code FROM devices d LEFT JOIN shops s ON s.id=d.shop_id ORDER BY d.last_seen DESC').all()).results);
 }
 if(p==='/sync/ping'&&m==='POST'){
  if(!u)return bad('sign in first',401);const b=await body(req);if(!b?.device_id)return bad('device_id required');const t=ts();await env.DB.prepare('INSERT INTO devices(id,shop_id,platform,app_version,last_seen,created_at) VALUES(?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET shop_id=excluded.shop_id,platform=excluded.platform,app_version=excluded.app_version,last_seen=excluded.last_seen').bind(b.device_id,u.shop_id,b.platform||'',b.app_version||'',t,t).run();return json({ok:true,server_time:t,today:new Date().toISOString().slice(0,10)});
 }
 // D1 has no SQLite file snapshot endpoint; provide an owner-only logical JSON export.
 if(p==='/admin/backup'&&m==='GET'){
  if(!u)return bad('sign in first',401);if(!owner(u))return bad('only the owner can download a database backup',403);const tables=['shops','users','devices','suppliers','products','stock','customers','sales','sale_items','purchases','purchase_items','transfers','transfer_items','stock_return_requests','stock_return_items','stock_quarantine','payments','expenses','prescriptions','audit_log'];const data={format:'ainak-d1-export-v1',created_at:ts(),tables:{}};for(const t of tables){data.tables[t]=(await env.DB.prepare(`SELECT * FROM ${t} LIMIT 10000`).all()).results}await audit(env,u,'database.backup','d1-json','owner exported D1 data');return new Response(JSON.stringify(data),{headers:{'content-type':'application/json; charset=utf-8','content-disposition':'attachment; filename="the-ainak-d1-backup.json"','cache-control':'no-store'}});
 }
 return null;
}
