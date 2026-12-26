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
