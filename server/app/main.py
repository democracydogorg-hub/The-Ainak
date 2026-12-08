"""The Ainak — central API.

Every branch phone, the HO PC, the owner and the accountant call this one
service, so all of them read and write the same books at the same time.

Design rules that matter for a shop:
  * money and stock move inside ONE transaction — a bill can never take money
    without taking stock, or take stock twice when a phone retries;
  * every write carries a device-generated `uuid`, so a retry on a bad network
    is safe (the second attempt returns the first result);
  * a branch login is filtered by shop_id in SQL, not by hiding buttons.
"""
from __future__ import annotations

import base64
import os
import sqlite3
import uuid
from datetime import date, datetime, timedelta

from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, Field

from . import auth
from .db import close_db, init_db, open_db, tx
from .setup_page import SETUP_HTML

app = FastAPI(title="The Ainak Central API", version="1.0.0")

PHOTO_DIR = os.environ.get("AINAK_PHOTOS", os.path.join(os.path.dirname(__file__), "..", "data", "invoices"))
os.makedirs(PHOTO_DIR, exist_ok=True)


_READY = False


def ensure_ready() -> None:
    """Create/seed the database once, before the first request. (Not an
    on_event hook: the app is also used in-process by test_live.py.)"""
    global _READY
    if _READY:
        return
    init_db()
    conn = open_db()
    try:
        auth.bootstrap_if_empty(conn)
    finally:
        close_db(conn)
    _READY = True


@app.middleware("http")
async def _ensure_db(request: Request, call_next):
    ensure_ready()
    return await call_next(request)


def db():
    conn = open_db()
    try:
        yield conn
    finally:
        close_db(conn)


User = Depends(auth.current_user)


# ---------------------------------------------------------------- utilities
def money(v: float | int) -> int:
    """rupees -> paise"""
    return int(round(float(v) * 100))


def rupees(paise: int) -> float:
    return round((paise or 0) / 100, 2)


def r2(conn: sqlite3.Connection, row) -> dict:
    return dict(row)


class Device(BaseModel):
    device_id: str | None = None


# ------------------------------------------------------------------- models
class LoginIn(BaseModel):
    email: str
    password: str
    device_id: str | None = None
    platform: str | None = None
    app_version: str | None = None


class BootstrapIn(BaseModel):
    name: str
    email: str
    password: str
    device_id: str | None = None


class ShopIn(BaseModel):
    code: str
    name: str
    location: str = ""
    address: str = ""
    phone: str = ""
    gstin: str = ""
    upi_id: str = ""
    footer_note: str = "Goods returnable with bill within 7 days."


class UserIn(BaseModel):
    name: str
    email: str
    password: str
    role: str
    shop_id: int | None = None


class PasswordIn(BaseModel):
    current: str | None = None
    next: str


class SupplierIn(BaseModel):
    name: str
    contact_person: str = ""
    phone: str = ""
    email: str = ""
    gstin: str = ""
    address: str = ""
    notes: str = ""


class ProductIn(BaseModel):
    sku: str = ""
    name: str
    category: str = "Frames"
    brand: str = ""
    cost: float = 0
    mrp: float = 0
    gst_pct: float = 12
    low_stock: int = 5


class SaleLineIn(BaseModel):
    product_id: int | None = None
    name: str = ""
    qty: int = Field(gt=0)
    rate: float
    gst_pct: float = 0
    is_service: bool = False


class SaleIn(BaseModel):
    uuid: str
    shop_id: int
    customer_name: str = ""
    customer_phone: str = ""
    lines: list[SaleLineIn]
    discount: float = 0
    paid: float | None = None
    mode: str = "Cash"
    gst_mode: str = "gst"
    advance: bool = False          # True = order saved, delivered later
    rx: dict | None = None
    device_id: str | None = None


class PurchaseLineIn(BaseModel):
    product_id: int | None = None
    new_item: ProductIn | None = None    # typed invoice line: creates the product
    qty: int = Field(gt=0)
    rate: float
    gst_pct: float = 0


class PurchaseIn(BaseModel):
    uuid: str
    shop_id: int
    supplier_id: int | None = None
    supplier: str = ""
    bill_no: str = ""
    lines: list[PurchaseLineIn]
    paid: float | None = None
    photo_b64: str | None = None
    device_id: str | None = None


class TransferIn(BaseModel):
    uuid: str
    from_shop: int
    to_shop: int
    items: list[dict]            # [{product_id, qty}]
    note: str = ""
    device_id: str | None = None


class PaymentIn(BaseModel):
    uuid: str
    shop_id: int
    sale_id: int | None = None
    party: str = ""
    amount: float = Field(gt=0)
    mode: str = "Cash"
    note: str = ""
    type: str = "customer"
    device_id: str | None = None


class ExpenseIn(BaseModel):
    uuid: str
    shop_id: int
    head: str
    amount: float = Field(gt=0)
    mode: str = "Cash"
    note: str = ""
    device_id: str | None = None


class DeliveryIn(BaseModel):
    amount: float | None = None
    mode: str = "Cash"


# --------------------------------------------------------------------- auth
@app.get("/", response_class=HTMLResponse)
@app.get("/setup", response_class=HTMLResponse)
def setup_screen():
    """The clickable setup page: first-run owner login, staff logins, shops and
    the list of phones that have connected."""
    return HTMLResponse(SETUP_HTML)


@app.get("/health")
def health():
    conn = open_db()
    try:
        shops = conn.execute("SELECT COUNT(*) c FROM shops").fetchone()["c"]
        users = conn.execute("SELECT COUNT(*) c FROM users").fetchone()["c"]
        sales = conn.execute("SELECT COUNT(*) c FROM sales").fetchone()["c"]
        return {"ok": True, "shops": shops, "users": users, "sales": sales,
                "server_time": auth.now()}
    finally:
        close_db(conn)


@app.get("/version")
def version():
    return {"api": "1.0.0", "min_app": "3.6.0", "now": auth.now()}


@app.post("/auth/bootstrap")
def bootstrap(body: BootstrapIn, conn: sqlite3.Connection = Depends(db)):
    """The owner account, created once when the server is new."""
    if not auth.admin_bootstrap_enabled():
        raise HTTPException(403, "bootstrap is disabled on this server")
    if conn.execute("SELECT COUNT(*) c FROM users").fetchone()["c"] > 0:
        raise HTTPException(409, "the server already has accounts")
    if "@" not in body.email or len(body.password) < 6:
        raise HTTPException(400, "email and a 6+ character password are required")
    salt = auth.new_salt()
    with tx(conn):
        cur = conn.execute(
            """INSERT INTO users(shop_id,name,email,role,pass_hash,salt,updated_at)
               VALUES(NULL,?,?,'owner',?,?,?)""",
            (body.name or "Owner", body.email.lower(),
             auth.hash_password(salt, body.password), salt, auth.now()),
        )
        auth.audit(conn, {"email": body.email}, "bootstrap", "user", str(cur.lastrowid), body.device_id)
    return {"ok": True, "user_id": cur.lastrowid}


@app.post("/auth/login")
def login(body: LoginIn, conn: sqlite3.Connection = Depends(db)):
    row = conn.execute("SELECT * FROM users WHERE email=? AND active=1",
                       (body.email.strip().lower(),)).fetchone()
    if row is None or auth.hash_password(row["salt"], body.password) != row["pass_hash"]:
        raise HTTPException(401, "wrong login id or password")
    with tx(conn):
        if body.device_id:
            conn.execute(
                """INSERT INTO devices(id,shop_id,platform,app_version,last_seen,created_at)
                   VALUES(?,?,?,?,?,?)
                   ON CONFLICT(id) DO UPDATE SET shop_id=excluded.shop_id,
                     platform=excluded.platform, app_version=excluded.app_version,
                     last_seen=excluded.last_seen""",
                (body.device_id, row["shop_id"], body.platform or "", body.app_version or "",
                 auth.now(), auth.now()),
            )
        token = auth.create_session(conn, row["id"], body.device_id)
        auth.audit(conn, row, "login", "device", body.device_id or "", body.device_id)
    shops = [dict(r) for r in conn.execute(
        """SELECT s.* FROM shops s WHERE s.active=1 AND (
             ? = 1 OR s.id = ? ) ORDER BY s.is_hq DESC, s.id""",
        (1 if auth.sees_all_shops(row) else 0, row["shop_id"])).fetchall()]
    return {
        "token": token,
        "user": {"id": row["id"], "name": row["name"], "email": row["email"],
                 "role": row["role"], "shop_id": row["shop_id"]},
        "shops": shops,
        "sees_all_shops": auth.sees_all_shops(row),
    }


@app.post("/auth/logout")
def logout(authorization: str = Header(default=""), conn: sqlite3.Connection = Depends(db)):
    token = authorization.replace("Bearer ", "").strip()
    with tx(conn):
        conn.execute("UPDATE sessions SET revoked=1 WHERE token=?", (token,))
    return {"ok": True}


@app.get("/auth/me")
def me(user=User, conn: sqlite3.Connection = Depends(db)):
    return {"id": user["id"], "name": user["name"], "email": user["email"],
            "role": user["role"], "shop_id": user["shop_id"],
            "sees_all_shops": auth.sees_all_shops(user)}


# -------------------------------------------------------------------- shops
@app.get("/shops")
def shops(user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    if allowed is None:
        rows = conn.execute("SELECT * FROM shops WHERE active=1 ORDER BY is_hq DESC, id").fetchall()
    else:
        rows = conn.execute(
            f"SELECT * FROM shops WHERE active=1 AND id IN ({','.join('?' * len(allowed)) or 'NULL'}) "
            f"ORDER BY is_hq DESC, id", allowed).fetchall()
    return [dict(r) for r in rows]


@app.post("/shops")
def add_shop(body: ShopIn, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(auth.is_owner(user), "only the owner can open a branch")
    with tx(conn):
        try:
            cur = conn.execute(
                """INSERT INTO shops(code,name,location,address,phone,gstin,upi_id,footer_note,updated_at)
                   VALUES(?,?,?,?,?,?,?,?,?)""",
                (body.code.upper(), body.name, body.location, body.address, body.phone,
                 body.gstin, body.upi_id, body.footer_note, auth.now()))
        except sqlite3.IntegrityError:
            raise HTTPException(409, "that shop code already exists")
        # every product gets a zero row at the new shop, so stock can be added
        for p in conn.execute("SELECT id FROM products WHERE active=1").fetchall():
            conn.execute(
                "INSERT OR IGNORE INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,0,?)",
                (cur.lastrowid, p["id"], auth.now()))
        auth.audit(conn, user, "shop.create", body.code)
    return {"id": cur.lastrowid}


@app.patch("/shops/{shop_id}")
def edit_shop(shop_id: int, body: dict, user=User, conn: sqlite3.Connection = Depends(db)):
    if not auth.is_owner(user):
        auth.assert_shop(conn, user, shop_id)
    fields = {k: v for k, v in body.items() if k in
              ("name", "location", "address", "phone", "gstin", "upi_id", "footer_note")}
    if not fields:
        raise HTTPException(400, "nothing to change")
    with tx(conn):
        conn.execute(
            f"UPDATE shops SET {', '.join(f'{k}=?' for k in fields)}, updated_at=? WHERE id=?",
            [*fields.values(), auth.now(), shop_id])
        auth.audit(conn, user, "shop.edit", str(shop_id), ",".join(fields))
    return {"ok": True}


# -------------------------------------------------------------------- users
@app.get("/users")
def users(user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "accountant"), "not allowed")
    rows = conn.execute(
        """SELECT u.id,u.name,u.email,u.role,u.shop_id,s.code shop_code,u.active
           FROM users u LEFT JOIN shops s ON s.id=u.shop_id ORDER BY u.id""").fetchall()
    return [dict(r) for r in rows]


@app.post("/users")
def add_user(body: UserIn, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(auth.is_owner(user), "only the owner can add a login")
    if body.role not in ("manager", "billing", "accountant", "owner"):
        raise HTTPException(400, "unknown role")
    if len(body.password) < 6:
        raise HTTPException(400, "password must be at least 6 characters")
    salt = auth.new_salt()
    with tx(conn):
        try:
            cur = conn.execute(
                """INSERT INTO users(shop_id,name,email,role,pass_hash,salt,updated_at)
                   VALUES(?,?,?,?,?,?,?)""",
                (body.shop_id, body.name, body.email.lower(), body.role,
                 auth.hash_password(salt, body.password), salt, auth.now()))
        except sqlite3.IntegrityError:
            raise HTTPException(409, "that login id is already used")
        auth.audit(conn, user, "user.create", body.email, body.role)
    return {"id": cur.lastrowid}


@app.post("/users/{user_id}/password")
def reset_password(user_id: int, body: PasswordIn, user=User, conn: sqlite3.Connection = Depends(db)):
    target = conn.execute("SELECT * FROM users WHERE id=?", (user_id,)).fetchone()
    if target is None:
        raise HTTPException(404, "no such login")
    changing_self = target["id"] == user["id"]
    if not changing_self:
        auth.require(auth.is_owner(user), "only the owner can reset someone else's password")
    if changing_self:
        if not body.current or auth.hash_password(target["salt"], body.current) != target["pass_hash"]:
            raise HTTPException(403, "the current password is wrong")
    if len(body.next) < 6:
        raise HTTPException(400, "password must be at least 6 characters")
    salt = auth.new_salt()
    with tx(conn):
        conn.execute("UPDATE users SET salt=?,pass_hash=?,updated_at=? WHERE id=?",
                     (salt, auth.hash_password(salt, body.next), auth.now(), user_id))
        if not changing_self:
            conn.execute("UPDATE sessions SET revoked=1 WHERE user_id=?", (user_id,))
        auth.audit(conn, user, "user.password", target["email"])
    return {"ok": True}


@app.delete("/users/{user_id}")
def deactivate_user(user_id: int, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(auth.is_owner(user), "only the owner can remove a login")
    auth.require(user_id != user["id"], "you cannot remove your own login", 400)
    with tx(conn):
        conn.execute("UPDATE users SET active=0,updated_at=? WHERE id=?", (auth.now(), user_id))
        conn.execute("UPDATE sessions SET revoked=1 WHERE user_id=?", (user_id,))
        auth.audit(conn, user, "user.deactivate", str(user_id))
    return {"ok": True}


# ---------------------------------------------------------------- suppliers
@app.get("/suppliers")
def suppliers(user=User, conn: sqlite3.Connection = Depends(db)):
    return [dict(r) for r in conn.execute(
        "SELECT * FROM suppliers WHERE active=1 ORDER BY name COLLATE NOCASE").fetchall()]


@app.post("/suppliers")
def add_supplier(body: SupplierIn, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(auth.is_owner(user) or (user["role"] == "manager" and auth.sees_all_shops(user)),
                 "only the owner and Head Office can add suppliers")
    with tx(conn):
        cur = conn.execute(
            """INSERT INTO suppliers(name,contact_person,phone,email,gstin,address,notes,updated_at)
               VALUES(?,?,?,?,?,?,?,?)""",
            (body.name.strip(), body.contact_person, body.phone, body.email,
             body.gstin.upper(), body.address, body.notes, auth.now()))
        auth.audit(conn, user, "supplier.create", body.name)
    return {"id": cur.lastrowid}


@app.patch("/suppliers/{sid}")
def edit_supplier(sid: int, body: dict, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "manager"), "not allowed")
    fields = {k: v for k, v in body.items() if k in
              ("name", "contact_person", "phone", "email", "gstin", "address", "notes")}
    if not fields:
        raise HTTPException(400, "nothing to change")
    with tx(conn):
        conn.execute(f"UPDATE suppliers SET {', '.join(f'{k}=?' for k in fields)}, updated_at=? WHERE id=?",
                     [*fields.values(), auth.now(), sid])
        auth.audit(conn, user, "supplier.edit", str(sid))
    return {"ok": True}


@app.delete("/suppliers/{sid}")
def delete_supplier(sid: int, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "manager"), "not allowed")
    used = conn.execute("SELECT COUNT(*) c FROM purchases WHERE supplier_id=?", (sid,)).fetchone()["c"]
    with tx(conn):
        if used:
            conn.execute("UPDATE suppliers SET active=0,updated_at=? WHERE id=?", (auth.now(), sid))
        else:
            conn.execute("DELETE FROM suppliers WHERE id=?", (sid,))
        auth.audit(conn, user, "supplier.delete", str(sid), f"used={used}")
    return {"deleted": used == 0, "hidden_instead": used > 0, "invoices": used}


# ----------------------------------------------------------------- products
@app.get("/products")
def products(conn: sqlite3.Connection = Depends(db), user=User):
    return [dict(r) for r in conn.execute(
        "SELECT * FROM products WHERE active=1 ORDER BY category, name").fetchall()]


@app.post("/products")
def add_product(body: ProductIn, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "manager"), "not allowed")
    sku = body.sku.strip().upper() or f"SKU{int(datetime.now().timestamp())}"
    with tx(conn):
        try:
            cur = conn.execute(
                """INSERT INTO products(sku,name,category,brand,cost_paise,mrp_paise,gst_pct,low_stock,updated_at)
                   VALUES(?,?,?,?,?,?,?,?,?)""",
                (sku, body.name, body.category, body.brand, money(body.cost), money(body.mrp),
                 body.gst_pct, body.low_stock, auth.now()))
        except sqlite3.IntegrityError:
            raise HTTPException(409, f"SKU {sku} already exists")
        for s in conn.execute("SELECT id FROM shops WHERE active=1").fetchall():
            conn.execute("INSERT OR IGNORE INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,0,?)",
                         (s["id"], cur.lastrowid, auth.now()))
        auth.audit(conn, user, "product.create", sku, body.name)
    return {"id": cur.lastrowid, "sku": sku}


@app.patch("/products/{pid}")
def edit_product(pid: int, body: dict, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "manager"), "not allowed")
    mapk = {"cost": "cost_paise", "mrp": "mrp_paise"}
    fields = {}
    for k, v in body.items():
        if k in ("name", "category", "brand", "gst_pct", "low_stock"):
            fields[k] = v
        elif k in mapk:
            fields[mapk[k]] = money(v)
    if not fields:
        raise HTTPException(400, "nothing to change")
    with tx(conn):
        conn.execute(f"UPDATE products SET {', '.join(f'{k}=?' for k in fields)}, updated_at=? WHERE id=?",
                     [*fields.values(), auth.now(), pid])
        auth.audit(conn, user, "product.edit", str(pid))
    return {"ok": True}


@app.delete("/products/{pid}")
def delete_product(pid: int, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "manager"), "not allowed")
    used = conn.execute(
        "SELECT (SELECT COUNT(*) FROM sale_items WHERE product_id=?) + "
        "(SELECT COUNT(*) FROM purchase_items WHERE product_id=?) c", (pid, pid)).fetchone()["c"]
    with tx(conn):
        if used:
            conn.execute("UPDATE products SET active=0,updated_at=? WHERE id=?", (auth.now(), pid))
        else:
            conn.execute("DELETE FROM stock WHERE product_id=?", (pid,))
            conn.execute("DELETE FROM products WHERE id=?", (pid,))
        auth.audit(conn, user, "product.delete", str(pid), f"used={used}")
    return {"deleted": used == 0, "hidden_instead": used > 0}


# -------------------------------------------------------------------- stock
@app.get("/stock")
def stock(shop_id: int | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    if shop_id is not None:
        auth.assert_shop(conn, user, shop_id)
        rows = conn.execute(
            """SELECT p.id,p.sku,p.name,p.category,p.cost_paise,p.mrp_paise,p.low_stock,
                      COALESCE(st.qty,0) qty
               FROM products p LEFT JOIN stock st ON st.product_id=p.id AND st.shop_id=?
               WHERE p.active=1 ORDER BY p.category,p.name""", (shop_id,)).fetchall()
        return {"shop_id": shop_id, "items": [dict(r) for r in rows]}
    where = "" if allowed is None else f"AND st.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
    per = conn.execute(
        f"""SELECT st.shop_id, st.product_id, st.qty FROM stock st WHERE 1=1 {where}""",
        allowed or []).fetchall()
    total = {}
    for r in per:
        total[r["product_id"]] = total.get(r["product_id"], 0) + r["qty"]
    items = []
    for p in conn.execute("SELECT * FROM products WHERE active=1 ORDER BY category,name").fetchall():
        by_shop = {r["shop_id"]: r["qty"] for r in per if r["product_id"] == p["id"]}
        items.append({**dict(p), "qty": total.get(p["id"], 0), "by_shop": by_shop})
    return {"shop_id": None, "items": items}


@app.get("/stock/low")
def low_stock(user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where = "" if allowed is None else f"AND st.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
    rows = conn.execute(
        f"""SELECT p.name,p.sku,st.shop_id,sh.code shop_code,st.qty,p.low_stock
            FROM stock st JOIN products p ON p.id=st.product_id JOIN shops sh ON sh.id=st.shop_id
            WHERE st.qty <= p.low_stock {where} ORDER BY st.qty""", allowed or []).fetchall()
    return [dict(r) for r in rows]


# ----------------------------------------------------------------- billing
def _invoice_no(conn: sqlite3.Connection, shop_id: int) -> str:
    code = conn.execute("SELECT code FROM shops WHERE id=?", (shop_id,)).fetchone()["code"]
    n = conn.execute("SELECT COUNT(*) c FROM sales WHERE shop_id=?", (shop_id,)).fetchone()["c"] + 1
    y = date.today().year
    return f"{code}/{y}/{n:04d}"


@app.post("/sales")
def create_sale(body: SaleIn, user=User, conn: sqlite3.Connection = Depends(db)):
    """Ring a bill. Catalogue lines take stock in the same transaction; service
    lines (eye test, repair…) do not touch stock at all."""
    auth.assert_shop(conn, user, body.shop_id)
    auth.require(user["role"] != "accountant", "the accountant login cannot bill")
    if not body.lines:
        raise HTTPException(400, "a bill needs at least one line")
    existing = conn.execute("SELECT id,invoice_no FROM sales WHERE uuid=?", (body.uuid,)).fetchone()
    if existing:
        return {"id": existing["id"], "invoice_no": existing["invoice_no"], "duplicate": True}
    is_hq = conn.execute("SELECT is_hq FROM shops WHERE id=?", (body.shop_id,)).fetchone()
    goods = [l for l in body.lines if l.product_id is not None and not l.is_service]
    if goods and is_hq and is_hq["is_hq"] and user["role"] != "owner":
        raise HTTPException(400, "Head Office does not sell goods — transfer to a branch and bill there")

    sub = gst = 0
    computed = []
    for l in body.lines:
        rate = money(l.rate)
        g = 0 if body.gst_mode == "none" else l.gst_pct
        base = rate * l.qty
        tax = int(round(base * g / 100))
        name, sku, pid = l.name, "", l.product_id
        if pid:
            p = conn.execute("SELECT name,sku FROM products WHERE id=?", (pid,)).fetchone()
            if p is None:
                raise HTTPException(400, f"product {pid} not found")
            name, sku = l.name or p["name"], p["sku"]
        computed.append((pid, name, sku, l.qty, rate, g, base + tax, l.is_service))
        sub += base
        gst += tax
    disc = money(body.discount)
    total = max(0, sub + gst - disc)
    paid = total if body.paid is None else min(max(money(body.paid), 0), total)
    balance = total - paid
    status = "saved" if body.advance else ("paid" if balance <= 0 else ("partial" if paid > 0 else "unpaid"))

    with tx(conn):
        # stock first: refuse the whole bill if any line would oversell
        for pid, name, sku, qty, rate, g, line, is_service in computed:
            if pid is None or is_service:
                continue
            row = conn.execute("SELECT qty FROM stock WHERE shop_id=? AND product_id=?",
                               (body.shop_id, pid)).fetchone()
            avail = row["qty"] if row else 0
            if avail < qty:
                raise HTTPException(409, f"only {avail} left of {name} at this shop")
        customer_id = None
        if body.customer_name.strip():
            cur = conn.execute(
                "INSERT INTO customers(shop_id,name,phone,updated_at) VALUES(?,?,?,?)",
                (body.shop_id, body.customer_name.strip(), body.customer_phone.strip(), auth.now()))
            customer_id = cur.lastrowid
        invoice = _invoice_no(conn, body.shop_id)
        cur = conn.execute(
            """INSERT INTO sales(uuid,shop_id,customer_id,customer_name,customer_phone,invoice_no,
                 sale_date,created_at,subtotal_paise,gst_paise,discount_paise,total_paise,paid_paise,
                 balance_paise,payment_mode,gst_mode,status,created_by,device_id)
               VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)""",
            (body.uuid, body.shop_id, customer_id, body.customer_name.strip(), body.customer_phone.strip(),
             invoice, date.today().isoformat(), auth.now(), sub, gst, disc, total, paid, balance,
             body.mode, body.gst_mode, status, user["email"], body.device_id))
        sale_id = cur.lastrowid
        for pid, name, sku, qty, rate, g, line, is_service in computed:
            conn.execute(
                """INSERT INTO sale_items(sale_id,product_id,name,sku,qty,rate_paise,gst_pct,line_paise,is_service)
                   VALUES(?,?,?,?,?,?,?,?,?)""",
                (sale_id, pid, name, sku, qty, rate, g, line, 1 if is_service else 0))
            if pid and not is_service:
                conn.execute("UPDATE stock SET qty=qty-?,updated_at=? WHERE shop_id=? AND product_id=?",
                             (qty, auth.now(), body.shop_id, pid))
        if paid:
            conn.execute(
                """INSERT INTO payments(uuid,shop_id,type,party,sale_id,amount_paise,mode,pay_date,note,created_by,created_at)
                   VALUES(?,?,'customer',?,?,?,?,?,?,?,?)""",
                (body.uuid + "-pay", body.shop_id,
                 body.customer_name.strip() or "Walk-in", sale_id, paid, body.mode,
                 date.today().isoformat(), "Payment at billing", user["email"], auth.now()))
        if body.rx:
            conn.execute(
                """INSERT INTO prescriptions(uuid,shop_id,customer_id,sale_id,rx_no,rx_date,doctor,values_json,created_by,created_at)
                   VALUES(?,?,?,?,?,?,?,?,?,?)""",
                (body.uuid + "-rx", body.shop_id, customer_id, sale_id,
                 f"RX/{invoice.split('/')[0]}/{date.today().year}/{sale_id:04d}",
                 date.today().isoformat(), body.rx.get("doctor", ""),
                 __import__("json").dumps(body.rx), user["email"], auth.now()))
        auth.audit(conn, user, "sale.create", invoice, f"total={rupees(total)}", body.device_id)
    return {"id": sale_id, "invoice_no": invoice, "total": rupees(total), "paid": rupees(paid),
            "balance": rupees(balance), "status": status, "duplicate": False}


@app.get("/sales")
def sales(shop_id: int | None = None, day: str | None = None, from_: str | None = None,
          to: str | None = None, status: str | None = None, limit: int = 100,
          user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = ["1=1"], []
    if shop_id is not None:
        auth.assert_shop(conn, user, shop_id)
        where.append("s.shop_id=?")
        args.append(shop_id)
    elif allowed is not None:
        where.append(f"s.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})")
        args += allowed
    if day:
        where.append("s.sale_date=?")
        args.append(day)
    if from_:
        where.append("s.sale_date>=?")
        args.append(from_)
    if to:
        where.append("s.sale_date<=?")
        args.append(to)
    if status:
        where.append("s.status=?")
        args.append(status)
    args.append(min(limit, 500))
    rows = conn.execute(
        f"""SELECT s.*, sh.code shop_code FROM sales s JOIN shops sh ON sh.id=s.shop_id
            WHERE {' AND '.join(where)} ORDER BY s.id DESC LIMIT ?""", args).fetchall()
    return [dict(r) for r in rows]


@app.get("/sales/{sale_id}")
def sale_detail(sale_id: int, user=User, conn: sqlite3.Connection = Depends(db)):
    s = conn.execute("SELECT * FROM sales WHERE id=?", (sale_id,)).fetchone()
    if s is None:
        raise HTTPException(404, "no such bill")
    auth.assert_shop(conn, user, s["shop_id"])
    items = conn.execute("SELECT * FROM sale_items WHERE sale_id=?", (sale_id,)).fetchall()
    rx = conn.execute("SELECT * FROM prescriptions WHERE sale_id=?", (sale_id,)).fetchone()
    shop = conn.execute("SELECT * FROM shops WHERE id=?", (s["shop_id"],)).fetchone()
    return {**dict(s), "items": [dict(i) for i in items],
            "rx": dict(rx) if rx else None, "shop": dict(shop)}


@app.post("/sales/{sale_id}/deliver")
def deliver(sale_id: int, body: DeliveryIn, user=User, conn: sqlite3.Connection = Depends(db)):
    s = conn.execute("SELECT * FROM sales WHERE id=?", (sale_id,)).fetchone()
    if s is None:
        raise HTTPException(404, "no such bill")
    auth.assert_shop(conn, user, s["shop_id"])
    amount = money(body.amount) if body.amount is not None else s["balance_paise"]
    amount = max(0, min(amount, s["balance_paise"]))
    with tx(conn):
        paid = s["paid_paise"] + amount
        balance = s["total_paise"] - paid
        conn.execute("UPDATE sales SET paid_paise=?,balance_paise=?,status=? WHERE id=?",
                     (paid, balance, "paid" if balance <= 0 else "partial", sale_id))
        if amount:
            conn.execute(
                """INSERT INTO payments(uuid,shop_id,type,party,sale_id,amount_paise,mode,pay_date,note,created_by,created_at)
                   VALUES(?,?,'customer',?,?,?,?,?,?,?,?)""",
                (str(uuid.uuid4()), s["shop_id"], s["customer_name"] or "Walk-in", sale_id, amount,
                 body.mode, date.today().isoformat(), "Balance at delivery", user["email"], auth.now()))
        auth.audit(conn, user, "sale.deliver", s["invoice_no"], f"collected={rupees(amount)}")
    return {"ok": True, "paid": rupees(paid), "balance": rupees(balance)}


@app.post("/sales/{sale_id}/return")
def return_sale(sale_id: int, user=User, conn: sqlite3.Connection = Depends(db)):
    s = conn.execute("SELECT * FROM sales WHERE id=?", (sale_id,)).fetchone()
    if s is None:
        raise HTTPException(404, "no such bill")
    auth.assert_shop(conn, user, s["shop_id"])
    if s["status"] == "returned":
        return {"ok": True, "already": True}
    with tx(conn):
        for it in conn.execute("SELECT * FROM sale_items WHERE sale_id=?", (sale_id,)).fetchall():
            if it["product_id"] and not it["is_service"]:
                conn.execute("UPDATE stock SET qty=qty+?,updated_at=? WHERE shop_id=? AND product_id=?",
                             (it["qty"], auth.now(), s["shop_id"], it["product_id"]))
        conn.execute("UPDATE sales SET status='returned',balance_paise=0 WHERE id=?", (sale_id,))
        auth.audit(conn, user, "sale.return", s["invoice_no"])
    return {"ok": True}


# --------------------------------------------------------------- purchases
@app.post("/purchases")
def create_purchase(body: PurchaseIn, user=User, conn: sqlite3.Connection = Depends(db)):
    """Receive a supplier invoice. A typed line creates the product on the way
    in, so stock and catalogue stay in step."""
    # Buying is the owner's and Head Office's job; a branch manager cannot buy.
    auth.require(auth.is_owner(user) or (user["role"] == "manager" and auth.sees_all_shops(user)),
                 "only the owner and Head Office can purchase")
    auth.assert_shop(conn, user, body.shop_id)
    if not body.lines:
        raise HTTPException(400, "a purchase needs at least one line")
    existing = conn.execute("SELECT id FROM purchases WHERE uuid=?", (body.uuid,)).fetchone()
    if existing:
        return {"id": existing["id"], "duplicate": True}
    photo_name = ""
    if body.photo_b64:
        photo_name = f"{body.uuid}.jpg"
        with open(os.path.join(PHOTO_DIR, photo_name), "wb") as fh:
            fh.write(base64.b64decode(body.photo_b64.split(",")[-1]))
    total = 0
    with tx(conn):
        supplier_id = body.supplier_id
        supplier_name = body.supplier.strip()
        if supplier_id:
            row = conn.execute("SELECT name FROM suppliers WHERE id=?", (supplier_id,)).fetchone()
            if row:
                supplier_name = row["name"]
        cur = conn.execute(
            """INSERT INTO purchases(uuid,shop_id,supplier_id,supplier,bill_no,bill_date,photo,created_by,device_id,created_at)
               VALUES(?,?,?,?,?,?,?,?,?,?)""",
            (body.uuid, body.shop_id, supplier_id, supplier_name, body.bill_no,
             date.today().isoformat(), photo_name, user["email"], body.device_id, auth.now()))
        purchase_id = cur.lastrowid
        for l in body.lines:
            pid = l.product_id
            if pid is None:
                if l.new_item is None:
                    raise HTTPException(400, "each line needs a product or a new item name")
                sku = l.new_item.sku.strip().upper() or f"SUP{int(datetime.now().timestamp())}{l.qty}"
                row = conn.execute("SELECT id FROM products WHERE LOWER(name)=LOWER(?) AND active=1",
                                   (l.new_item.name,)).fetchone()
                if row:
                    pid = row["id"]
                else:
                    pc = conn.execute(
                        """INSERT INTO products(sku,name,category,brand,cost_paise,mrp_paise,gst_pct,low_stock,updated_at)
                           VALUES(?,?,?,?,?,?,?,?,?)""",
                        (sku, l.new_item.name, l.new_item.category, l.new_item.brand,
                         money(l.rate), money(l.new_item.mrp or l.rate * 1.6), l.gst_pct, 3, auth.now()))
                    pid = pc.lastrowid
                    for s in conn.execute("SELECT id FROM shops WHERE active=1").fetchall():
                        conn.execute(
                            "INSERT OR IGNORE INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,0,?)",
                            (s["id"], pid, auth.now()))
            rate = money(l.rate)
            line = rate * l.qty
            total += line
            conn.execute(
                """INSERT INTO purchase_items(purchase_id,product_id,qty,rate_paise,gst_pct,line_paise)
                   VALUES(?,?,?,?,?,?)""", (purchase_id, pid, l.qty, rate, l.gst_pct, line))
            conn.execute(
                """INSERT INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,?,?)
                   ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=qty+excluded.qty,
                     updated_at=excluded.updated_at""",
                (body.shop_id, pid, l.qty, auth.now()))
        paid = total if body.paid is None else money(body.paid)
        conn.execute("UPDATE purchases SET total_paise=?,paid_paise=? WHERE id=?",
                     (total, paid, purchase_id))
        if paid:
            conn.execute(
                """INSERT INTO payments(uuid,shop_id,type,party,amount_paise,mode,pay_date,note,created_by,created_at)
                   VALUES(?,?,'supplier',?,?,?,?,?,?,?)""",
                (body.uuid + "-pay", body.shop_id, supplier_name, paid, "Cash",
                 date.today().isoformat(), f"Purchase {body.bill_no}", user["email"], auth.now()))
        auth.audit(conn, user, "purchase.create", body.bill_no,
                   f"{supplier_name} total={rupees(total)}", body.device_id)
    return {"id": purchase_id, "total": rupees(total), "duplicate": False}


@app.get("/purchases")
def purchases(shop_id: int | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = ["1=1"], []
    if shop_id is not None:
        auth.assert_shop(conn, user, shop_id)
        where.append("p.shop_id=?")
        args.append(shop_id)
    elif allowed is not None:
        where.append(f"p.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})")
        args += allowed
    rows = conn.execute(
        f"""SELECT p.*, sh.code shop_code FROM purchases p JOIN shops sh ON sh.id=p.shop_id
            WHERE {' AND '.join(where)} ORDER BY p.id DESC LIMIT 300""", args).fetchall()
    return [dict(r) for r in rows]


# --------------------------------------------------------------- transfers
@app.post("/transfers")
def create_transfer(body: TransferIn, user=User, conn: sqlite3.Connection = Depends(db)):
    """Move stock shop to shop. The sending shop's stock goes down and the
    receiving shop's goes up in one transaction; a branch can only send from
    its own shop and only pull stock that is actually there."""
    auth.require(user["role"] in ("owner", "manager"), "not allowed")
    auth.assert_shop(conn, user, body.from_shop)
    if body.from_shop == body.to_shop:
        raise HTTPException(400, "from and to must differ")
    if not body.items:
        raise HTTPException(400, "nothing to transfer")
    existing = conn.execute("SELECT id FROM transfers WHERE uuid=?", (body.uuid,)).fetchone()
    if existing:
        return {"id": existing["id"], "duplicate": True}
    with tx(conn):
        for it in body.items:
            pid, qty = int(it["product_id"]), int(it["qty"])
            if qty <= 0:
                raise HTTPException(400, "quantity must be positive")
            row = conn.execute("SELECT qty FROM stock WHERE shop_id=? AND product_id=?",
                               (body.from_shop, pid)).fetchone()
            avail = row["qty"] if row else 0
            if avail < qty:
                name = conn.execute("SELECT name FROM products WHERE id=?", (pid,)).fetchone()["name"]
                raise HTTPException(409, f"only {avail} of {name} at the sending shop")
        cur = conn.execute(
            """INSERT INTO transfers(uuid,from_shop,to_shop,transfer_date,note,status,created_by,created_at)
               VALUES(?,?,?,?,?,'received',?,?)""",
            (body.uuid, body.from_shop, body.to_shop, date.today().isoformat(), body.note,
             user["email"], auth.now()))
        tid = cur.lastrowid
        for it in body.items:
            pid, qty = int(it["product_id"]), int(it["qty"])
            conn.execute(
                """INSERT INTO transfer_items(transfer_id,product_id,qty) VALUES(?,?,?)""", (tid, pid, qty))
            conn.execute("UPDATE stock SET qty=qty-?,updated_at=? WHERE shop_id=? AND product_id=?",
                         (qty, auth.now(), body.from_shop, pid))
            conn.execute(
                """INSERT INTO stock(shop_id,product_id,qty,updated_at) VALUES(?,?,?,?)
                   ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=qty+excluded.qty,
                     updated_at=excluded.updated_at""", (body.to_shop, pid, qty, auth.now()))
        auth.audit(conn, user, "transfer.create", str(tid), f"{body.from_shop}->{body.to_shop}",
                   body.device_id)
    return {"id": tid}


@app.get("/transfers")
def transfers(shop_id: int | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = ["1=1"], []
    if shop_id is not None:
        auth.assert_shop(conn, user, shop_id)
        where.append("(t.from_shop=? OR t.to_shop=?)")
        args += [shop_id, shop_id]
    elif allowed is not None:
        listin = ','.join('?' * len(allowed)) or 'NULL'
        where.append(f"(t.from_shop IN ({listin}) OR t.to_shop IN ({listin}))")
        args += allowed + allowed
    rows = conn.execute(
        f"""SELECT t.*, fs.code from_code, ts.code to_code FROM transfers t
            JOIN shops fs ON fs.id=t.from_shop JOIN shops ts ON ts.id=t.to_shop
            WHERE {' AND '.join(where)} ORDER BY t.id DESC LIMIT 200""", args).fetchall()
    out = []
    for r in rows:
        items = conn.execute(
            """SELECT ti.qty, p.name, p.sku FROM transfer_items ti
               JOIN products p ON p.id=ti.product_id WHERE ti.transfer_id=?""", (r["id"],)).fetchall()
        out.append({**dict(r), "items": [dict(i) for i in items]})
    return out


# ---------------------------------------------------------------- payments
@app.post("/payments")
def add_payment(body: PaymentIn, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] != "accountant", "the accountant login cannot take money")
    auth.assert_shop(conn, user, body.shop_id)
    existing = conn.execute("SELECT id FROM payments WHERE uuid=?", (body.uuid,)).fetchone()
    if existing:
        return {"id": existing["id"], "duplicate": True}
    with tx(conn):
        cur = conn.execute(
            """INSERT INTO payments(uuid,shop_id,type,party,sale_id,amount_paise,mode,pay_date,note,created_by,created_at)
               VALUES(?,?,?,?,?,?,?,?,?,?,?)""",
            (body.uuid, body.shop_id, body.type, body.party, body.sale_id, money(body.amount),
             body.mode, date.today().isoformat(), body.note, user["email"], auth.now()))
        if body.sale_id:
            s = conn.execute("SELECT * FROM sales WHERE id=?", (body.sale_id,)).fetchone()
            if s is None:
                raise HTTPException(404, "no such bill")
            paid = s["paid_paise"] + money(body.amount)
            balance = max(0, s["total_paise"] - paid)
            conn.execute("UPDATE sales SET paid_paise=?,balance_paise=?,status=? WHERE id=?",
                         (paid, balance, "paid" if balance <= 0 else "partial", body.sale_id))
        auth.audit(conn, user, "payment.create", str(cur.lastrowid), f"{body.amount}", body.device_id)
    return {"id": cur.lastrowid}


@app.get("/payments")
def payments(shop_id: int | None = None, type: str | None = None, day: str | None = None,
             user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = ["1=1"], []
    if shop_id is not None:
        auth.assert_shop(conn, user, shop_id)
        where.append("shop_id=?")
        args.append(shop_id)
    elif allowed is not None:
        where.append(f"shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})")
        args += allowed
    if type:
        where.append("type=?")
        args.append(type)
    if day:
        where.append("pay_date=?")
        args.append(day)
    rows = conn.execute(
        f"SELECT * FROM payments WHERE {' AND '.join(where)} ORDER BY id DESC LIMIT 300", args).fetchall()
    return [dict(r) for r in rows]


@app.get("/receivables")
def receivables(user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where = "balance_paise > 0 AND status != 'returned'"
    args = []
    if allowed is not None:
        where += f" AND shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
        args += allowed
    rows = conn.execute(
        f"""SELECT s.id,s.invoice_no,s.sale_date,s.customer_name,s.customer_phone,s.total_paise,
                   s.paid_paise,s.balance_paise,sh.code shop_code
            FROM sales s JOIN shops sh ON sh.id=s.shop_id
            WHERE {where} ORDER BY s.sale_date, s.id""", args).fetchall()
    return [dict(r) for r in rows]


# ---------------------------------------------------------------- expenses
@app.post("/expenses")
def add_expense(body: ExpenseIn, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "manager", "accountant"), "not allowed")
    auth.assert_shop(conn, user, body.shop_id)
    existing = conn.execute("SELECT id FROM expenses WHERE uuid=?", (body.uuid,)).fetchone()
    if existing:
        return {"id": existing["id"], "duplicate": True}
    with tx(conn):
        cur = conn.execute(
            """INSERT INTO expenses(uuid,shop_id,head,amount_paise,pay_date,mode,note,created_by,created_at)
               VALUES(?,?,?,?,?,?,?,?,?)""",
            (body.uuid, body.shop_id, body.head, money(body.amount), date.today().isoformat(),
             body.mode, body.note, user["email"], auth.now()))
        auth.audit(conn, user, "expense.create", body.head, f"{body.amount}", body.device_id)
    return {"id": cur.lastrowid}


@app.get("/expenses")
def expenses(shop_id: int | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = ["1=1"], []
    if shop_id is not None:
        auth.assert_shop(conn, user, shop_id)
        where.append("shop_id=?")
        args.append(shop_id)
    elif allowed is not None:
        where.append(f"shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})")
        args += allowed
    return [dict(r) for r in conn.execute(
        f"SELECT * FROM expenses WHERE {' AND '.join(where)} ORDER BY id DESC LIMIT 300", args).fetchall()]


# ----------------------------------------------------------------- reports
@app.get("/reports/day")
def report_day(day: str | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    d = day or date.today().isoformat()
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = "s.sale_date=?", [d]
    if allowed is not None:
        where += f" AND s.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
        args += allowed
    per_shop = conn.execute(
        f"""SELECT sh.code shop_code, COUNT(*) bills, SUM(s.total_paise) total, SUM(s.paid_paise) paid,
                   SUM(s.balance_paise) due
            FROM sales s JOIN shops sh ON sh.id=s.shop_id
            WHERE {where} AND s.status != 'returned' GROUP BY sh.id ORDER BY sh.id""", args).fetchall()
    total = conn.execute(
        f"""SELECT COUNT(*) bills, COALESCE(SUM(s.total_paise),0) total,
                   COALESCE(SUM(s.paid_paise),0) paid, COALESCE(SUM(s.balance_paise),0) due,
                   COALESCE(SUM(s.gst_paise),0) gst
            FROM sales s WHERE {where} AND s.status != 'returned'""", args).fetchone()
    exp = conn.execute(
        f"""SELECT COALESCE(SUM(e.amount_paise),0) v FROM expenses e WHERE e.pay_date=? """ +
        ("" if allowed is None else
         f" AND e.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"""),
        [d] + (allowed or [])).fetchone()["v"]
    return {"date": d, "per_shop": [dict(r) for r in per_shop], "totals": dict(total),
            "expenses": exp}


@app.get("/reports/gst")
def report_gst(month: str | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    m = month or date.today().strftime("%Y-%m")
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = "s.sale_date LIKE ?", [m + "%"]
    if allowed is not None:
        where += f" AND s.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
        args += allowed
    by_rate = conn.execute(
        f"""SELECT si.gst_pct, SUM(si.qty*si.rate_paise) taxable, SUM(si.qty*si.rate_paise*si.gst_pct/100) tax
            FROM sale_items si JOIN sales s ON s.id=si.sale_id
            WHERE {where} AND s.status != 'returned' GROUP BY si.gst_pct ORDER BY si.gst_pct""", args).fetchall()
    by_shop = conn.execute(
        f"""SELECT sh.code shop_code, sh.gstin, COUNT(*) bills, SUM(s.total_paise) total, SUM(s.gst_paise) gst
            FROM sales s JOIN shops sh ON sh.id=s.shop_id
            WHERE {where} AND s.status != 'returned' GROUP BY sh.id ORDER BY sh.id""", args).fetchall()
    purchases_gst = conn.execute(
        f"""SELECT COALESCE(SUM(pi.line_paise*pi.gst_pct/100),0) gst FROM purchase_items pi
            JOIN purchases p ON p.id=pi.purchase_id WHERE p.bill_date LIKE ?""", [m + "%"]).fetchone()["gst"]
    return {"month": m, "by_rate": [dict(r) for r in by_rate], "by_shop": [dict(r) for r in by_shop],
            "purchase_gst": purchases_gst}


@app.get("/reports/month")
def report_month(month: str | None = None, user=User, conn: sqlite3.Connection = Depends(db)):
    m = month or date.today().strftime("%Y-%m")
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = "s.sale_date LIKE ?", [m + "%"]
    if allowed is not None:
        where += f" AND s.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
        args += allowed
    by_day = conn.execute(
        f"""SELECT s.sale_date day, COUNT(*) bills, SUM(s.total_paise) total, SUM(s.paid_paise) paid
            FROM sales s WHERE {where} AND s.status != 'returned' GROUP BY s.sale_date ORDER BY s.sale_date""",
        args).fetchall()
    top = conn.execute(
        f"""SELECT si.name, SUM(si.qty) qty, SUM(si.line_paise) revenue
            FROM sale_items si JOIN sales s ON s.id=si.sale_id
            WHERE {where} AND s.status != 'returned' GROUP BY si.name ORDER BY revenue DESC LIMIT 10""",
        args).fetchall()
    return {"month": m, "by_day": [dict(r) for r in by_day], "top_items": [dict(r) for r in top]}


@app.get("/reports/profit")
def report_profit(from_: str | None = None, to: str | None = None,
                  user=User, conn: sqlite3.Connection = Depends(db)):
    today_ = date.today()
    f = from_ or today_.replace(day=1).isoformat()
    t = to or today_.isoformat()
    allowed = auth.allowed_shop_ids(conn, user)
    where, args = "s.sale_date BETWEEN ? AND ?", [f, t]
    if allowed is not None:
        where += f" AND s.shop_id IN ({','.join('?' * len(allowed)) or 'NULL'})"
        args += allowed
    row = conn.execute(
        f"""SELECT COALESCE(SUM(si.line_paise),0) revenue,
                   COALESCE(SUM(si.qty * p.cost_paise),0) cost
            FROM sale_items si JOIN sales s ON s.id=si.sale_id
            LEFT JOIN products p ON p.id=si.product_id
            WHERE {where} AND s.status != 'returned'""", args).fetchone()
    exp = conn.execute("SELECT COALESCE(SUM(amount_paise),0) v FROM expenses WHERE pay_date BETWEEN ? AND ?",
                       [f, t]).fetchone()["v"]
    gross = row["revenue"] - row["cost"]
    return {"from": f, "to": t, "revenue": row["revenue"], "cost_of_goods": row["cost"],
            "gross_profit": gross, "expenses": exp, "net_profit": gross - exp}


@app.get("/audit")
def audit_tail(limit: int = 100, user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(auth.is_owner(user) or auth.is_accountant(user), "not allowed")
    return [dict(r) for r in conn.execute(
        "SELECT * FROM audit_log ORDER BY id DESC LIMIT ?", (min(limit, 500),)).fetchall()]


# ------------------------------------------------------------------ devices
@app.get("/devices")
def devices(user=User, conn: sqlite3.Connection = Depends(db)):
    auth.require(user["role"] in ("owner", "accountant"), "not allowed")
    return [dict(r) for r in conn.execute(
        """SELECT d.*, s.code shop_code FROM devices d LEFT JOIN shops s ON s.id=d.shop_id
           ORDER BY d.last_seen DESC""").fetchall()]


@app.post("/sync/ping")
def ping(body: Device, request: Request, user=User, conn: sqlite3.Connection = Depends(db)):
    """The app calls this on start and every few minutes: it proves the device
    is online and lets the server show the owner which phones are connected."""
    with tx(conn):
        conn.execute(
            """INSERT INTO devices(id,shop_id,last_seen,created_at) VALUES(?,?,?,?)
               ON CONFLICT(id) DO UPDATE SET last_seen=excluded.last_seen,
                 shop_id=excluded.shop_id""",
            (body.device_id or "unknown", user["shop_id"], auth.now(), auth.now()))
    return {"ok": True, "server_time": auth.now(), "today": date.today().isoformat()}
