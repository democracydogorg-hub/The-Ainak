"""End-to-end proof that the chain works as ONE live system.

Runs against the FastAPI app in-process (no network needed), with six branch
devices, the HO device, the owner and the accountant all working at once:

  1. owner bootstraps, adds logins for HO + 5 branches + accountant
  2. HO receives a supplier invoice (a typed line creates the product)
  3. HO transfers stock to every branch
  4. all five branches ring bills AT THE SAME TIME (threads) — stock must add up
  5. a retry of the same bill (same uuid) must NOT double-bill or double-deduct
  6. an eye test is billed with no stock at all
  7. a branch cannot read or write another branch's data
  8. the owner's report sees every branch, the branch's report sees only itself
  9. the accountant is read-only
 10. GST report totals match the bills

Run:  python3 test_live.py
"""
from __future__ import annotations

import os
import tempfile
import threading
import uuid

TMP = tempfile.mkdtemp(prefix="ainak_live_")
os.environ["AINAK_DB"] = os.path.join(TMP, "theainak.db")
os.environ["AINAK_PHOTOS"] = os.path.join(TMP, "photos")

from fastapi.testclient import TestClient  # noqa: E402

from app.main import app  # noqa: E402

client = TestClient(app)

PASS = []
FAIL = []


def check(name: str, condition: bool, extra: str = ""):
    (PASS if condition else FAIL).append(name)
    print(f"{'PASS' if condition else 'FAIL'}  {name}{'' if condition else '  <- ' + extra}")


def hdr(token):
    return {"Authorization": f"Bearer {token}"}


def login(email, password, device):
    r = client.post("/auth/login", json={"email": email, "password": password, "device_id": device})
    assert r.status_code == 200, (email, r.status_code, r.text)
    return r.json()


def main():
    # 0. a brand-new server knows its six shops and nobody can log in yet
    health = client.get("/health").json()
    check("a new server has the six shops, no logins", health["shops"] == 6 and health["users"] == 0,
          str(health))
    r = client.post("/auth/login", json={"email": "owner@theainak.in", "password": "x"})
    check("no factory password exists", r.status_code == 401)

    # 1. the owner account
    r = client.post("/auth/bootstrap", json={
        "name": "Abhishek", "email": "owner@theainak.in", "password": "Owner@Ainak26",
        "device_id": "owner-laptop"})
    check("owner bootstrap", r.status_code == 200, r.text)
    r = client.post("/auth/bootstrap", json={
        "name": "Second", "email": "second@theainak.in", "password": "whatever1"})
    check("a second bootstrap is refused", r.status_code == 409, r.text)

    owner = login("owner@theainak.in", "Owner@Ainak26", "owner-laptop")
    otok = owner["token"]
    shops = {s["code"]: s["id"] for s in client.get("/shops", headers=hdr(otok)).json()}
    check("owner sees all six shops", len(shops) == 6, str(shops))

    # 2. staff logins
    staff = [
        ("ho@theainak.in", "HO Manager", "manager", shops["HO"]),
        ("nar@theainak.in", "Naryanpur", "manager", shops["NAR"]),
        ("ash@theainak.in", "Ashokpuram", "manager", shops["ASH"]),
        ("chh@theainak.in", "Chhitupur", "manager", shops["CHH"]),
        ("jam@theainak.in", "Jamalpur", "manager", shops["JAM"]),
        ("sig@theainak.in", "Sigra", "manager", shops["SIG"]),
        ("accounts@theainak.in", "Accounts", "accountant", None),
    ]
    for email, name, role, shop_id in staff:
        r = client.post("/users", headers=hdr(otok), json={
            "name": name, "email": email, "password": "Pass@2026", "role": role,
            "shop_id": shop_id})
        check(f"login created: {email}", r.status_code == 200, r.text)

    ho = login("ho@theainak.in", "Pass@2026", "ho-pc")
    branch_tok = {c: login(f"{c.lower()}@theainak.in", "Pass@2026", f"{c}-phone")["token"]
                  for c in ("nar", "ash", "chh", "jam", "sig")}
    acct = login("accounts@theainak.in", "Pass@2026", "acct-laptop")

    # 3. a supplier + an invoice with a typed line (new item) and a catalogue line
    r = client.post("/suppliers", headers=hdr(ho["token"]), json={
        "name": "Gopal Optics", "phone": "9876500001", "gstin": "09abcdefg1234z1"})
    check("HO adds a supplier", r.status_code == 200, r.text)
    sup_id = r.json()["id"]

    first = client.post("/purchases", headers=hdr(ho["token"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["HO"], "supplier_id": sup_id,
        "bill_no": "INV-100",
        "lines": [
            {"new_item": {"name": "Ray-Ban RB2140", "category": "Frames"}, "qty": 60,
             "rate": 2000, "gst_pct": 12},
            {"new_item": {"name": "Zeiss 1.60 lens pair", "category": "Lenses"}, "qty": 40,
             "rate": 800, "gst_pct": 12},
        ],
        "photo_b64": "data:image/jpeg;base64,/9j/4AAQSkZJRg==",
    })
    check("HO receives an invoice with two NEW items", first.status_code == 200, first.text)
    prods = {p["name"]: p["id"] for p in client.get("/products", headers=hdr(ho["token"])).json()}
    check("both items are now in the catalogue", len(prods) == 2, str(prods))
    frame, lens = prods["Ray-Ban RB2140"], prods["Zeiss 1.60 lens pair"]

    stock = client.get("/stock", headers=hdr(ho["token"]), params={"shop_id": shops["HO"]}).json()
    qty = {i["name"]: i["qty"] for i in stock["items"]}
    check("HO stock went up by the invoice", qty["Ray-Ban RB2140"] == 60, str(qty))

    # 4. HO pushes 10 frames + 5 lenses to each of the five branches
    for code in ("NAR", "ASH", "CHH", "JAM", "SIG"):
        r = client.post("/transfers", headers=hdr(ho["token"]), json={
            "uuid": str(uuid.uuid4()), "from_shop": shops["HO"], "to_shop": shops[code],
            "items": [{"product_id": frame, "qty": 10}, {"product_id": lens, "qty": 5}],
            "note": "opening stock"})
        check(f"HO transfer to {code}", r.status_code == 200, r.text)

    # a branch cannot pull stock it does not have
    r = client.post("/transfers", headers=hdr(branch_tok["sig"]), json={
        "uuid": str(uuid.uuid4()), "from_shop": shops["SIG"], "to_shop": shops["NAR"],
        "items": [{"product_id": frame, "qty": 999}]})
    check("oversell transfer is refused", r.status_code == 409, r.text)

    # 5. SIX devices bill AT THE SAME TIME
    results, errors = {}, []

    def bill(code, token, n):
        try:
            r = client.post("/sales", headers=hdr(token), json={
                "uuid": str(uuid.uuid4()), "shop_id": shops[code],
                "customer_name": f"{code} Customer {n}", "lines": [
                    {"product_id": frame, "qty": 1, "rate": 3500, "gst_pct": 12},
                    {"product_id": lens, "qty": 1, "rate": 1200, "gst_pct": 12},
                ]})
            results[(code, n)] = r
        except Exception as exc:  # noqa: BLE001
            errors.append(f"{code}{n}: {exc}")

    threads = [threading.Thread(target=bill, args=(code, tok, n))
               for code in ("NAR", "ASH", "CHH", "JAM", "SIG") for tok in [branch_tok[code.lower()]]
               for n in range(4)]
    [t.start() for t in threads]
    [t.join() for t in threads]

    ok = [r for r in results.values() if r.status_code == 200]
    check("20 bills from 5 branches at once all saved", len(ok) == 20,
          f"{len(ok)}/20 ok, errors={errors[:2]}, "
          f"bad={[r.text for r in results.values() if r.status_code != 200][:2]}")
    invoices = {r.json()["invoice_no"] for r in ok}
    check("every bill got its own invoice number", len(invoices) == 20, str(len(invoices)))

    # 6. stock adds up: each branch started with 10 frames, sold 4
    for code in ("NAR", "ASH", "CHH", "JAM", "SIG"):
        s = client.get("/stock", headers=hdr(owner["token"]), params={"shop_id": shops[code]}).json()
        left = {i["name"]: i["qty"] for i in s["items"]}
        check(f"{code} stock after 4 bills = 6 frames / 1 lens",
              left["Ray-Ban RB2140"] == 6 and left["Zeiss 1.60 lens pair"] == 1, str(left))

    # 7. a retry of a bill with the same uuid must not double-bill
    u = str(uuid.uuid4())
    body = {"uuid": u, "shop_id": shops["NAR"], "customer_name": "Retry",
            "lines": [{"product_id": frame, "qty": 1, "rate": 3500, "gst_pct": 12}]}
    r1 = client.post("/sales", headers=hdr(branch_tok["nar"]), json=body)
    r2 = client.post("/sales", headers=hdr(branch_tok["nar"]), json=body)
    s = client.get("/stock", headers=hdr(owner["token"]), params={"shop_id": shops["NAR"]}).json()
    left = {i["name"]: i["qty"] for i in s["items"]}
    check("a retried bill is not billed twice",
          r1.status_code == 200 and r2.status_code == 200 and
          r1.json()["id"] == r2.json()["id"] and left["Ray-Ban RB2140"] == 5,
          f"{r1.json()} {r2.json()} {left}")

    # 8. an eye test with no stock at all
    r = client.post("/sales", headers=hdr(branch_tok["jam"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["JAM"], "customer_name": "Eye Test Only",
        "lines": [{"name": "Eye test / refraction", "qty": 1, "rate": 300, "gst_pct": 0,
                   "is_service": True}],
        "rx": {"doctor": "Dr Rao", "rSph": "-1.75", "lSph": "-1.50"}})
    check("an eye test bills with no stock", r.status_code == 200 and r.json()["total"] == 300, r.text)
    s = client.get("/stock", headers=hdr(owner["token"]), params={"shop_id": shops["JAM"]}).json()
    jam = {i["name"]: i["qty"] for i in s["items"]}
    check("the service line did not touch stock", jam["Ray-Ban RB2140"] == 6, str(jam))

    # 9. shop isolation
    r = client.get("/sales", headers=hdr(branch_tok["nar"]), params={"shop_id": shops["SIG"]})
    check("a branch cannot read another branch's bills", r.status_code == 403, r.text)
    r = client.get("/stock", headers=hdr(branch_tok["nar"]), params={"shop_id": shops["SIG"]})
    check("a branch cannot read another branch's stock", r.status_code == 403, r.text)
    r = client.post("/sales", headers=hdr(branch_tok["nar"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["SIG"],
        "lines": [{"name": "x", "qty": 1, "rate": 1, "is_service": True}]})
    check("a branch cannot bill another branch", r.status_code == 403, r.text)
    r = client.post("/purchases", headers=hdr(branch_tok["nar"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["NAR"], "supplier": "X",
        "lines": [{"new_item": {"name": "Nope"}, "qty": 1, "rate": 10}]})
    check("a branch cannot buy from a supplier", r.status_code == 403, r.text)

    # 10. the owner sees everything, the branch only itself
    own_sales = client.get("/sales", headers=hdr(otok), params={"limit": 500}).json()
    nar_sales = client.get("/sales", headers=hdr(branch_tok["nar"]), params={"limit": 500}).json()
    check("owner sees every branch's bills", len(own_sales) == 22, str(len(own_sales)))
    check("branch sees only its own bills",
          len(nar_sales) == 5 and all(s["shop_id"] == shops["NAR"] for s in nar_sales),
          str(len(nar_sales)))

    day = client.get("/reports/day", headers=hdr(otok)).json()
    check("today's report totals every branch",
          day["totals"]["bills"] == 22 and len(day["per_shop"]) == 5, str(day["totals"]))
    day_nar = client.get("/reports/day", headers=hdr(branch_tok["nar"])).json()
    check("the branch's own report shows only itself",
          len(day_nar["per_shop"]) == 1 and day_nar["per_shop"][0]["shop_code"] == "NAR",
          str(day_nar["per_shop"]))

    # 11. GST matches the bills
    gst = client.get("/reports/gst", headers=hdr(otok)).json()
    line12 = [r for r in gst["by_rate"] if abs(r["gst_pct"] - 12) < 0.01]
    check("GST report has the 12% bucket", len(line12) == 1, str(gst["by_rate"]))
    # 21 goods bills (20 + 1 retry) at 4700+12% ; taxable = 21*4700
    # 20 bills of 3500+1200, plus the retried bill of 3500
    check("GST taxable value matches the goods bills",
          bool(line12) and line12[0]["taxable"] == (20 * 4700 + 3500) * 100, str(line12))

    # 12. money: a due is collected, receivables drop
    due_sale = [s for s in own_sales if s["balance_paise"] > 0]
    r = client.post("/sales", headers=hdr(branch_tok["sig"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["SIG"], "customer_name": "On Credit",
        "lines": [{"product_id": frame, "qty": 1, "rate": 3500, "gst_pct": 12}],
        "paid": 1000, "mode": "Credit"})
    sid = r.json()["id"]
    check("a credit bill leaves a balance", r.json()["balance"] > 0, r.text)
    r = client.post("/payments", headers=hdr(branch_tok["sig"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["SIG"], "sale_id": sid,
        "party": "On Credit", "amount": r.json()["balance"], "mode": "UPI"})
    detail = client.get(f"/sales/{sid}", headers=hdr(branch_tok["sig"])).json()
    check("collecting the balance clears the bill", detail["balance_paise"] == 0, str(detail))

    # 13. accountant is read-only
    r = client.post("/sales", headers=hdr(acct["token"]), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["NAR"],
        "lines": [{"name": "x", "qty": 1, "rate": 1, "is_service": True}]})
    check("the accountant cannot bill", r.status_code == 403, r.text)
    r = client.get("/reports/profit", headers=hdr(acct["token"]))
    check("the accountant can read profit", r.status_code == 200, r.text)

    # 14. expenses and profit
    r = client.post("/expenses", headers=hdr(otok), json={
        "uuid": str(uuid.uuid4()), "shop_id": shops["HO"], "head": "Rent", "amount": 5000})
    check("an expense is recorded", r.status_code == 200, r.text)
    prof = client.get("/reports/profit", headers=hdr(otok)).json()
    check("profit report = revenue - cost - expenses",
          prof["net_profit"] == prof["gross_profit"] - 500000, str(prof))

    # 15. audit trail names who did what from which device
    audit = client.get("/audit", headers=hdr(otok)).json()
    actions = {a["action"] for a in audit}
    check("the audit trail records bills, transfers and purchases",
          {"sale.create", "transfer.create", "purchase.create"} <= actions, str(sorted(actions)))

    print("\n" + "=" * 70)
    print(f"{len(PASS)} passed, {len(FAIL)} failed")
    if FAIL:
        print("FAILED:", *FAIL, sep="\n  - ")
        raise SystemExit(1)


if __name__ == "__main__":
    main()
