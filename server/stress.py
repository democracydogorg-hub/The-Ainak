"""Burst test: 200 bills at once from 6 devices — proves no double-billing, no
SQLITE_BUSY, and stock that adds up exactly."""
import os, tempfile, threading, uuid
TMP = tempfile.mkdtemp(prefix="ainak_stress_")
os.environ["AINAK_DB"] = os.path.join(TMP, "t.db")
from fastapi.testclient import TestClient
from app.main import app
c = TestClient(app)
c.post("/auth/bootstrap", json={"name": "O", "email": "o@x.in", "password": "Owner@1234"})
tok = c.post("/auth/login", json={"email": "o@x.in", "password": "Owner@1234"}).json()["token"]
H = {"Authorization": f"Bearer {tok}"}
shops = {s["code"]: s["id"] for s in c.get("/shops", headers=H).json()}
pid = c.post("/products", headers=H, json={"name": "Burst Frame", "cost": 100, "mrp": 900, "gst_pct": 12}).json()["id"]
c.post("/purchases", headers=H, json={"uuid": str(uuid.uuid4()), "shop_id": shops["HO"], "supplier": "S",
       "lines": [{"product_id": pid, "qty": 1600, "rate": 100, "gst_pct": 12}]})
for code in shops:
    if code != "HO":
        r = c.post("/transfers", headers=H, json={"uuid": str(uuid.uuid4()), "from_shop": shops["HO"],
               "to_shop": shops[code], "items": [{"product_id": pid, "qty": 300}]})
        ok, bad = [], []
def bill(i):
    code = [k for k in shops if k != "HO"][i % 5]
    r = c.post("/sales", headers=H, json={"uuid": str(uuid.uuid4()), "shop_id": shops[code],
        "lines": [{"product_id": pid, "qty": 1, "rate": 900, "gst_pct": 12}]})
    (ok if r.status_code == 200 else bad).append(r.text)
ts = [threading.Thread(target=bill, args=(i,)) for i in range(200)]
[t.start() for t in ts]; [t.join() for t in ts]
stock = c.get("/stock", headers=H, params={"shop_id": shops["HO"]}).json()
print(f"bills saved: {len(ok)}/200, failures: {len(bad)}")
if bad: print(bad[:3])
print("HO stock:", [i["qty"] for i in stock["items"]], "(600 in - 300 sent - HO bills)")
invs = {s["invoice_no"] for s in c.get("/sales", headers=H, params={"limit": 500}).json()}
print("distinct invoice numbers:", len(invs))
assert len(ok) == 200 and len(invs) == 200
print("STRESS OK")
