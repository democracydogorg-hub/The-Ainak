"""Auth, roles and the shop-scope rules — the same rules the phone build had,
now enforced once, on the server, for every device."""
from __future__ import annotations

import hashlib
import os
import secrets
import sqlite3
from datetime import datetime, timezone

from fastapi import Depends, Header, HTTPException

from .db import open_db


def now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def today() -> str:
    # the shops work in IST; the server may run anywhere
    return datetime.now(timezone(datetime.now().astimezone().utcoffset() or timezone.utc)).strftime("%Y-%m-%d")


def hash_password(salt: str, password: str) -> str:
    return hashlib.sha256((salt + password).encode()).hexdigest()


def new_salt() -> str:
    return secrets.token_urlsafe(16)


def current_user(authorization: str = Header(default="")) -> sqlite3.Row:
    """Bearer session token -> the user row (+ shop). Every request goes through
    this, so a stolen handset without the login token gets nothing."""
    if not authorization.startswith("Bearer "):
        raise HTTPException(401, "sign in first")
    token = authorization[7:].strip()
    conn = open_db()
    try:
        row = conn.execute(
            """SELECT u.*, s.code shop_code, s.is_hq
               FROM sessions t JOIN users u ON u.id = t.user_id
               LEFT JOIN shops s ON s.id = u.shop_id
               WHERE t.token = ? AND t.revoked = 0 AND u.active = 1""",
            (token,),
        ).fetchone()
        if row is None:
            raise HTTPException(401, "session expired — sign in again")
        conn.execute("UPDATE sessions SET last_used = ? WHERE token = ?", (now(), token))
        return row
    finally:
        conn.close()


def role_of(user) -> str:
    return user["role"]


def is_owner(user) -> bool:
    return user["role"] == "owner"


def is_accountant(user) -> bool:
    return user["role"] == "accountant"


def sees_all_shops(user) -> bool:
    """Owner, accountant and Head Office staff work across the chain."""
    if user["role"] in ("owner", "accountant"):
        return True
    keys = user.keys() if hasattr(user, "keys") else ()
    if "is_hq" not in keys:
        return False
    return user["role"] == "manager" and bool(user["is_hq"])


def allowed_shop_ids(conn: sqlite3.Connection, user) -> list[int] | None:
    """None means every shop."""
    if sees_all_shops(user):
        return None
    if user["shop_id"] is None:
        return []
    return [user["shop_id"]]


def assert_shop(conn: sqlite3.Connection, user, shop_id: int) -> None:
    allowed = allowed_shop_ids(conn, user)
    if allowed is not None and shop_id not in allowed:
        raise HTTPException(403, "this login cannot touch that shop")


def audit(conn: sqlite3.Connection, user, action: str, ref: str = "", detail: str = "", device: str | None = None):
    conn.execute(
        "INSERT INTO audit_log(at, device_id, user_email, action, ref, detail) VALUES(?,?,?,?,?,?)",
        (now(), device, user["email"], action, ref, detail),
    )


def require(condition: bool, message: str, code: int = 403):
    if not condition:
        raise HTTPException(code, message)


def bootstrap_if_empty(conn: sqlite3.Connection) -> bool:
    """First run: the six shops and nothing else. No factory password."""
    n = conn.execute("SELECT COUNT(*) c FROM shops").fetchone()["c"]
    if n:
        return False
    shops = [
        ("NAR", "The Ainak — Naryanpur Dafi", "Naryanpur, Varanasi", 0),
        ("ASH", "The Ainak — Ashokpuram Dafi", "Ashokpuram, Varanasi", 0),
        ("CHH", "The Ainak — Chhitupur Bhagwanpur", "Chhitupur, Varanasi", 0),
        ("JAM", "The Ainak — Jamalpur", "Jamalpur, Varanasi", 0),
        ("HO", "The Ainak — HEAD OFFICE", "Godowlia, Varanasi", 1),
        ("SIG", "The Ainak — Sigra", "Sigra, Varanasi", 0),
    ]
    for code, name, loc, hq in shops:
        conn.execute(
            """INSERT INTO shops(code,name,location,address,is_hq,updated_at)
               VALUES(?,?,?,?,?,?)""",
            (code, name, loc, loc, hq, now()),
        )
    return True


def create_session(conn: sqlite3.Connection, user_id: int, device_id: str | None) -> str:
    token = secrets.token_urlsafe(32)
    conn.execute(
        "INSERT INTO sessions(token,user_id,device_id,created_at,last_used) VALUES(?,?,?,?,?)",
        (token, user_id, device_id, now(), now()),
    )
    return token


def admin_bootstrap_enabled() -> bool:
    return os.environ.get("AINAK_ALLOW_BOOTSTRAP", "1") == "1"
