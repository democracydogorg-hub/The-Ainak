# The Ainak — going online: minimum requirements and go-live

**What "online" means:** one central database for all six branches, Head Office, the owner and the
accountant. A bill rung in Sigra appears on the owner's dashboard and in the GST report immediately;
HO transfers stock and the branch sees it at once. The server is **written and tested** in
`server/` — what remains is hosting it and switching the app to talk to it.

---

## 1. Minimum requirements

### Must have

| Item | Minimum | Notes |
|---|---|---|
| Server machine | 1 vCPU · 1 GB RAM · 10 GB disk | a small cloud VPS **or** a mini-PC at Head Office |
| Always on | during shop hours | billing stops if it is off |
| Internet at each counter | 2G/3G or better | one bill ≈ 2 KB |
| Data pack | ~1 GB/month per phone | 4 branch phones + HO |
| HTTPS | domain + free certificate | never run the shops over plain `http://` on the internet |
| Nightly backup | automated, 30 days kept, copied off the server | script included |
| Operating system | Ubuntu 22.04+ (or Windows 10 for a local install) | Docker or plain Python |

### Comfortable (recommended)

- 2 vCPU / 2 GB RAM, 25 GB disk
- UPS on the server PC (₹2,500)
- 4G router as a second internet line at HO
- Static/reserved IP (free with most VPS)

### Capacity actually measured

- **6 counters + HO + owner + accountant**
- **200 bills in one burst → 200 saved, 200 distinct invoice numbers, stock exact, 0 errors**
- memory used by the server under 200 MB

### Cost

| Setup | One-time | Per month |
|---|---|---|
| Cloud VPS 1–2 GB | — | **₹500–1,500** |
| Domain name | — | ₹60–100 (₹700–1,200/year) |
| HTTPS certificate | — | ₹0 (Let's Encrypt) |
| Server software, app | — | ₹0 |
| **Total, cloud** | — | **₹600–1,600** |
| Mini-PC at Head Office | ₹12,000–15,000 (+₹2,500 UPS) | ₹0 |

---

## 2. Go-live, step by step

1. **Start the server** (30 min, on the VPS or HO mini-PC)
   ```bash
   sudo apt update && sudo apt install -y docker.io docker-compose-v2
   cd server && docker compose up -d
   curl http://localhost:8000/health      # {"ok":true,"shops":6,...}
   ```
2. **HTTPS + domain** — point `api.theainak.in` at the server, then
   `sudo certbot --nginx -d api.theainak.in`; open `https://api.theainak.in/health`.
3. **Create the owner account**
   ```bash
   curl -X POST https://api.theainak.in/auth/bootstrap -H 'content-type: application/json' \
     -d '{"name":"Abhishek","email":"owner@theainak.in","password":"…"}'
   ```
   then set `AINAK_ALLOW_BOOTSTRAP=0` and restart.
4. **Create the logins** — one per person: branch manager with its `shop_id`, an HO manager,
   the accountant, plus a `billing` login per cashier if you want each named.
5. **Load the catalogue once**, then HO receives an opening-stock purchase and transfers it to
   each branch.
6. **Switch each phone**: app → Setup → Server → `https://api.theainak.in` → Connect → sign in
   with that person's own login.
7. **Backup**: `0 22 * * * /opt/ainak/server/backup.sh` + copy `/var/lib/ainak/backups` to Drive.
8. **Pilot one branch for two days**, compare the owner's live figures with the cash box, then
   move the other four.
9. **Watch**: owner → Devices (which phone last called), Audit log (who did what),
   `/health`, disk under 80 %, backup present.

---

## 3. Rules the online version enforces

- Money and stock move in **one transaction** — a bill cannot take money without taking stock.
- Every bill carries a **device-made ID**: a network retry never bills twice (tested).
- **No overselling**: two counters selling the last frame — one wins, the other is told what is left.
- **Branch isolation** is in the SQL, not in a hidden button.
- Owner / HO / accountant see every shop; the accountant changes nothing.
- Owner + HO buy from suppliers; branches receive by transfer.
- Eye test / repair lines bill with **no stock** and never touch inventory.
- Every bill, transfer, purchase, password reset and login is stamped with **user + device + time**.

## 4. The one real cost of online

**If the internet or the server is down, the counter cannot bill.** Options, in order of effort:

1. keep the offline build at one counter as the fallback;
2. 4G router + UPS so the line rarely dies;
3. **offline-first sync** — bills are written to the phone and pushed when the network returns,
   server resolves conflicts. This is the right answer for Varanasi and it is the next build.

## 5. Done today vs left

| Done and tested | Left before the shops run on it |
|---|---|
| 33-endpoint central API (login/roles, shops, users, suppliers, products, stock, billing, purchases + invoice photo, transfers, payments, expenses, receivables, day/month/GST/profit reports, audit, devices) | App **online mode**: server setting + API client so the existing screens read/write the central books |
| 49 end-to-end checks incl. 6 branches billing concurrently | **Two-way migration** of each phone's existing bills to the server |
| 200-bill burst test: exact stock, unique invoices, 0 failures | **Queue & retry** so a dropped connection never loses a bill |
| Docker, systemd unit, nightly backup script, HTTPS steps | Printer check at each counter, then a one-week parallel run |

---

*The Ainak — Vision & Beyond · Optical Retail ERP · Godowlia, Varanasi · 8 December 2026*
