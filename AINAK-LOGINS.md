# The Ainak — logins for this build

**App:** The Ainak — Optical ERP · Vision & Beyond, Godowlia, Varanasi
**Version:** 3.4.0 (build 35) · Android APK + Windows
**Print this page, cut along the lines, one slip per counter.**

---

## The one password, to start with

```
        Ainak@2026
```

Every login below uses this same password **on a fresh install**. The app
creates these logins by itself the first time it is opened — there is nothing
to set up, no internet, no server.

> **Before the app carries real bills, change every password.**
> Owner: Setup → Change my password.
> Everyone else: owner signs in → Setup → Reset a staff password.
> Once you have done that, tap **Setup → Hide this login list** so the
> passwords are no longer shown on the sign-in screen.

---

## Owner — all six shops, everything

| | |
|---|---|
| **Login id** | `owner@theainak.in` |
| **Password** | `Ainak@2026` |
| **Opens** | All 6 shops + Head Office |
| **Can do** | Everything: billing, purchases, transfers, all reports, logins, backup, erase |

---

## Head Office (Godowlia) — buys stock and moves it to the branches

| | |
|---|---|
| **Login id** | `ho@theainak.in` |
| **Password** | `Ainak@2026` |
| **Opens** | All 6 shops + Head Office |
| **Can do** | Supplier purchases, transfers HO → any branch, every branch's sales/stock/reports, GST |
| **Cannot do** | Bill a customer (HO is a warehouse, not a counter) |

---

## Accounts — read-only for the accountant

| | |
|---|---|
| **Login id** | `accounts@theainak.in` |
| **Password** | `Ainak@2026` |
| **Opens** | All 6 shops + Head Office |
| **Can do** | Reports, dues, GST summary, sales register, payment ledger, backup |
| **Cannot do** | Billing, transfers, purchases, editing products |

---

## Branches — one login each, sees only its own shop

Each of these opens **only its own shop**. No other branch's bills, customers,
stock or reports are visible from it, and no "all shops" button is offered.

| Shop | Login id | Password |
|---|---|---|
| **Naryanpur Dafi** (NAR) | `nar@theainak.in` | `Ainak@2026` |
| **Ashokpuram Dafi** (ASH) | `ash@theainak.in` | `Ainak@2026` |
| **Chhitupur Bhagwanpur** (CHH) | `chh@theainak.in` | `Ainak@2026` |
| **Jamalpur** (JAM) | `jam@theainak.in` | `Ainak@2026` |
| **Sigra** (SIG) | `sig@theainak.in` | `Ainak@2026` |

**A branch login can:**
- make bills and take advance bookings (NEW → SAVED)
- record eye tests (Rx) and print/share GST invoices and Rx slips
- collect dues, record payments, mark returns
- see **its own** stock, sales, customers, payments and reports
- send its own stock **back to Head Office** (transfers in from HO are visible)

**A branch login cannot:**
- see any other shop's bills, customers, stock, dues or reports
- buy from a supplier (that is HO's job)
- pull stock out of another branch
- open the six-shop performance board

---

## Which shop each login opens

| Login | Shops offered after sign-in |
|---|---|
| `owner@theainak.in` | All six (pick one, switch any time from the top bar) |
| `ho@theainak.in` | All six, but Head Office is its home and only HO can purchase |
| `accounts@theainak.in` | All six, read-only |
| `nar@…` `ash@…` `chh@…` `jam@…` `sig@…` | Only that one shop — no picker, no switcher |

---

## If a password is forgotten

1. Owner signs in.
2. **Setup → Reset a staff password** → choose the login → type a new password.
3. Tell that person the new password; they can change it themselves in
   **Setup → Change my password**.

Nobody can read anyone else's password — the app stores only a salted hash.

---

## Data note

Each device (phone or laptop) keeps its own copy of the books. The logins above
are created on **each device** the first time the app is opened, so a branch
phone and the HO laptop each have the full list — the shop's data stays on the
device it was typed on. Move the books between devices with
**Setup → Backup database** and **Setup → Restore from a backup file**.

---

*The Ainak — Vision & Beyond · Optical Retail ERP v3.4.0 · Godowlia, Varanasi*
