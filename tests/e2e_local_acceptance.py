import json, urllib.request, urllib.error, uuid
BASE='http://127.0.0.1:8798'
def req(path,method='GET',body=None,token=None,headers=None):
 h={'content-type':'application/json'}
 if token:h['authorization']='Bearer '+token
 if headers:h.update(headers)
 data=None if body is None else json.dumps(body).encode()
 r=urllib.request.Request(BASE+path,data=data,headers=h,method=method)
 try:
  with urllib.request.urlopen(r) as x:return x.status,json.loads(x.read() or b'{}')
 except urllib.error.HTTPError as e:
  try:d=json.loads(e.read())
  except:d={}
  return e.code,d
def ok(cond,msg):
 if not cond:raise AssertionError(msg)
 print('PASS',msg)
# Owner bootstrap and access
st,d=req('/health');ok(st==200,'health endpoint and local migrations')
def post_bootstrap():
 data=json.dumps({'name':'Local Owner','email':'owner.e2e@example.invalid','password':'OwnerPass123'}).encode()
 r=urllib.request.Request(BASE+'/auth/bootstrap',data=data,headers={'content-type':'application/json','x-bootstrap-secret':'local-only-e2e-secret'},method='POST')
 try:
  with urllib.request.urlopen(r) as x:return x.status,json.loads(x.read())
 except urllib.error.HTTPError as e:return e.code,json.loads(e.read())
st,d=post_bootstrap();ok(st==200,'bootstrap first owner')
st,o=req('/auth/login','POST',{'email':'owner.e2e@example.invalid','password':'OwnerPass123','device_id':'owner-device'});ok(st==200,'owner login');owner=o['token']
st,shops=req('/shops',token=owner);ok(st==200,'owner sees shops');branch=next(s for s in shops if not s.get('is_hq'));bid=branch['id']
# owner creates branch manager and billing users
for role,email in [('manager','manager.e2e@example.invalid'),('billing','billing.e2e@example.invalid')]:
 st,d=req('/users','POST',{'name':role.title()+' User','email':email,'password':'StaffPass123','role':role,'shop_id':bid},owner);ok(st==200,role+' account created by owner')
st,users=req('/users',token=owner);mid=next(x['id'] for x in users if x['email']=='manager.e2e@example.invalid');
st,m=req('/auth/login','POST',{'email':'manager.e2e@example.invalid','password':'StaffPass123'});ok(st==200,'branch manager login');manager=m['token']
# server-side cost privacy: stock and catalogue
st,stock=req('/stock?shop_id='+str(bid),token=manager);ok(st==200,'branch stock endpoint allowed for own branch');row=next(x for x in stock['items'] if x['sku']=='DEMO-FRAME-001');ok('cost_paise' not in row and row['mrp_paise']==119900,'branch sees HO MRP but never purchase cost')
st,products=req('/products',token=manager);ok(st==200 and all('cost_paise' not in x for x in products),'branch catalogue omits purchase costs')
st,d=req('/purchases',token=manager);ok(st==403,'branch denied purchase ledger / costs')
st,d=req('/reports/profit?from_=2026-12-01&to=2026-12-31',token=manager);ok(st==403,'branch denied P&L by API')
st,d=req('/reports/profit?from_=2026-12-01&to=2026-12-31',token=owner);ok(st==200,'owner/HO can calculate P&L')
# Central invoice contacts: readable by authenticated staff, owner-only edits.
st,contact=req('/settings/invoice-contact',token=owner);ok(st==200 and contact.get('website')=='https://theainak.in','central invoice contacts load with website default')
st,contact=req('/settings/invoice-contact','PATCH',{'customer_care_phone':'18000000000','support_email':'help@example.invalid','website':'https://theainak.in'},owner);ok(st==200,'owner updates central invoice contacts')
st,contact=req('/settings/invoice-contact',token=manager);ok(st==200 and contact.get('support_email')=='help@example.invalid','branch staff can read central invoice contacts')
st,d=req('/settings/invoice-contact','PATCH',{'support_email':'changed@example.invalid'},manager);ok(st==403,'branch manager denied central contact edit')
# Strict branch isolation and no branch-to-branch transfer.
other=next(s for s in shops if not s.get('is_hq') and s['id']!=bid);other_id=other['id'];hq=next(s for s in shops if s.get('is_hq'));hq_id=hq['id']
st,d=req('/stock?shop_id='+str(other_id),token=manager);ok(st==403,'branch manager denied another branch stock')
st,d=req('/sales?shop_id='+str(other_id),token=manager);ok(st==403,'branch manager denied another branch sales')
st,d=req('/transfers','POST',{'uuid':str(uuid.uuid4()),'from_shop':bid,'to_shop':other_id,'items':[{'sku':'DEMO-FRAME-001','qty':1}]},manager);ok(st==403,'branch cannot initiate branch-to-branch transfer')
# HO purchase receiving, then HO-to-branch transfer.
st,d=req('/purchases','POST',{'uuid':str(uuid.uuid4()),'shop_id':hq_id,'supplier':'Synthetic Supplier','bill_no':'SYNTH-E2E','lines':[{'sku':'DEMO-FRAME-001','qty':3,'rate':500,'gst_pct':0}],'device_id':'e2e-hq'},owner);ok(st==200,'owner receives purchase at HO')
st,hqstock=req('/stock?shop_id='+str(hq_id),token=owner);hqrow=next(x for x in hqstock['items'] if x['sku']=='DEMO-FRAME-001')
st,d=req('/transfers','POST',{'uuid':str(uuid.uuid4()),'from_shop':hq_id,'to_shop':bid,'items':[{'sku':'DEMO-FRAME-001','qty':1}],'note':'synthetic acceptance transfer'},owner);ok(st==200,'HO transfers stock to a branch')
# Branch manager return request and owner-selected quarantine disposition.
st,d=req('/stock/returns/request','POST',{'uuid':str(uuid.uuid4()),'lines':[{'sku':'DEMO-FRAME-001','qty':1,'condition':'defective'}],'note':'synthetic return test'},manager);ok(st==200,'branch manager submits stock return')
st,pending=req('/stock/returns/pending',token=owner);request=next((x for x in pending if x['uuid']==d['uuid']),None);ok(st==200 and request is not None,'owner sees pending branch return')
line=request['items'][0]
st,d=req('/stock/returns/'+str(request['id'])+'/receive','POST',{'lines':[{'item_id':line['id'],'accepted_qty':1,'disposition':'quarantine'}]},owner);ok(st==200 and d.get('status')=='received','owner accepts quantity and selects quarantine disposition')
st,mine=req('/stock/returns/mine',token=manager);ok(st==200 and any(x['uuid']==request['uuid'] and x['status']=='received' for x in mine),'branch manager sees completed return status')
st,backup=req('/admin/backup',token=owner);ok(st==200 and backup.get('format')=='ainak-d1-export-v1','owner-only logical backup export available')
# branches accept with-GST and no-GST billing
for mode,expected in [('gst',11200),('none',10000)]:
 st,d=req('/sales','POST',{'uuid':str(uuid.uuid4()),'shop_id':bid,'invoice_no':'E2E-'+mode,'sale_date':'2026-12-17','customer_name':'Synthetic Client','lines':[{'sku':'DEMO-FRAME-001','name':'DEMO frame','qty':1,'rate':100,'gst_pct':12}],'discount':0,'paid':0,'mode':'Cash','gst_mode':mode},manager)
 ok(st==200 and d.get('total_paise')==expected,mode+' branch invoice totals and tax mode')
# account modify, session revocation, password reset, disable
st,d=req('/users/'+str(mid),'PUT',{'name':'Manager Edited','email':'manager.edited@example.invalid','role':'billing','shop_id':bid},owner);ok(st==200,'owner modifies staff name/email/role/branch');st,d=req('/auth/me',token=manager);ok(st==401,'modification revokes prior session')
st,m=req('/auth/login','POST',{'email':'manager.edited@example.invalid','password':'StaffPass123'});ok(st==200,'modified staff account logs in');newtok=m['token']
st,d=req('/users/'+str(mid)+'/password','POST',{'next':'ResetPass123'},owner);ok(st==200,'owner resets staff password');st,d=req('/auth/me',token=newtok);ok(st==401,'password reset revokes existing sessions')
st,d=req('/auth/login','POST',{'email':'manager.edited@example.invalid','password':'ResetPass123'});ok(st==200,'staff logs in with reset password');reset_token=d['token']
st,d=req('/users/'+str(mid),'DELETE',token=owner);ok(st==200,'owner disables staff login');st,d=req('/auth/me',token=reset_token);ok(st==401,'disable revokes session');st,d=req('/auth/login','POST',{'email':'manager.edited@example.invalid','password':'ResetPass123'});ok(st==401,'disabled staff cannot log in')
print('ALL LOCAL E2E ACCEPTANCE CHECKS PASSED')
