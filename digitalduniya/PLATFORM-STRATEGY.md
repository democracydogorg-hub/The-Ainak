# Digital Duniya — one domain, many products

**The answer, short:** keep **`digitalduniya.site` as the shop-front**, give every project its own
**subdomain**, and put **one router** on one small server so a new product costs you **15 minutes,
not a new server**. Start with what you already have (The Ainak), and only split servers when a
project has paying customers of its own.

```
                        ┌──────────────── one ₹0 machine (Oracle Mumbai / shop mini-PC) ─┐
  customer / phone      │                                                                │
  ─────────────────►  Cloudflare  ──tunnel──►  Caddy  ──►  ainak:8000   (The Ainak API)   │
   free HTTPS, DNS,    (free plan)             (router)  ──►  site2:80    (landing / docs) │
   caching, WAF                                          ──►  app3:3000   (next product)  │
                        └────────────────────────────────────────────────────────────────┘
```

One tunnel, one wildcard DNS record (`*.digitalduniya.site`), one Caddyfile. Nothing open to the
internet, nothing to renew, ₹0/month. **Verified today:** `ainak.` → the API, `api.` → setup page,
apex → index, an unknown subdomain → a friendly 404 — all from the same machine.

---

## The shape of the business

| Layer | What it is | Money |
|---|---|---|
| **`digitalduniya.site`** | your brand and shop-front. Index of products, "request a demo", pricing | ₹0 (domain you own) |
| **Product #1 · The Ainak** | optical retail ERP — the flagship, and your reference case | ₹0 to host; sell as licence + AMC |
| **Product #2, #3…** | new verticals: a jeweller's ERP, a clinic app, a school fee tool, a restaurant POS | ~₹0 to host on the same box |
| **Shared spine** | one login system, one backup, one audit log, one deploy routine | reuse, don't rebuild |

Your real asset is **the spine** — auth, roles, shops/branches, money in paise, GST, audit trail,
offline-capable sync, printable invoices. The Ainak server already has all of it. Every next product
should **start by copying that spine**, not from a blank folder. That is what makes product #2 cost
weeks instead of months.

### What to build next (and what not to)

| Priority | Product | Why |
|---|---|---|
| 1 | **The Ainak, finished and live** | it is your proof. Nothing sells like a Varanasi shop running on it |
| 2 | **A generic "Dukaan" ERP** for one more vertical you can reach by foot (jewellery, hardware, garments) | 70% of Ainak's spine, quicker than starting over |
| 3 | **`digitalduniya.site` as a shop-front** with a demo request form | this is what turns a visit into a customer |
| ✗ | building 5 apps at once | you would ship none |

---

## Pricing that suits a Varanasi shop (and still pays you)

Three lines, billed yearly in advance, and **always your server, your data**:

| Plan | Who | Price (suggested) | Includes |
|---|---|---|---|
| **Counter** | one shop, 1–2 phones | ₹4,000–6,000 / year | billing, stock, GST bills, day report, backup |
| **Multi-branch** | 2–6 branches + HO | ₹12,000–20,000 / year | all branches, transfers, owner dashboard, roles |
| **Setup & training** | one-time | ₹3,000–5,000 | catalogue load, opening stock, staff training |
| **AMC / support** | optional | ₹2,000 / year | WhatsApp support, updates, backup check |

Two honest ways to sell, and you should offer both:

1. **Your hosting (recommended first):** the software runs on the ₹0 box, and you sell the service
   — plus you are the one who takes backups. Cheapest for the shop, recurring for you.
2. **Their machine:** software + licence on the shop's own PC, ₹0/month to you after setup.
   Some owners insist on this. Keep the same installer so both stay one codebase.

**Never price per bill or per user.** A busy shop bills 200 times a day and will feel punished.

### What is really required to run this legally and cleanly

| Item | Why | Cost |
|---|---|---|
| **GST registration** | software licence/service is taxable; your buyers will want an invoice with GST | ₹0 to register, filing via a CA |
| **A CA** for monthly filing | ₹500–1,500/month at this size | small |
| **Written licence agreement** | who owns the data, what happens on non-payment, no warranty on lost sales | one page, you can draft it |
| **Own backup copy** | if a shop's machine dies, you must be able to restore in an hour | rclone to Drive = ₹0 |
| **A price list + one-page proposal** | what a shop sees before saying yes | you can write it |

---

## The technical decisions that keep it cheap

| Decision | Why it matters in five years |
|---|---|
| **Subdomain per project**, never path (`/app2`) | an app expecting to be at the root works unchanged; you can move it to another server later by changing one CNAME |
| **One DNS wildcard** (`*.digitalduniya.site`) | adding project #6 needs **no DNS work at all** |
| **One tunnel, one ingress rule** | Cloudflare free plan handles this; no ports, no static IP, no certificate renewals |
| **Caddy as the only router** | ~30 MB RAM, config is 5 readable lines per project: `http://x.domain { reverse_proxy container:port }` |
| **A container + a volume per project** | one project crashing cannot take the others down; backup and restore are per project |
| **SQLite per project** (what Ainak uses) | one file to back up, no database server to run or pay for. Move a project to Postgres the day it has 50+ concurrent writers — not before |
| **Ubuntu + Docker, same on every machine** | a shop's mini-PC, Oracle, or a paid VPS are the same commands |
| **A shipping script per product** | every release is: build → tag → `docker compose up -d` → one curl check |

### When to stop sharing one machine

Move a project to its own server when any of these is true — not before:

- it has **customers who pay for that product only**, and an outage of Ainak must not touch them;
- sustained CPU over ~50% (it will not happen at shop scale);
- a data-protection promise ("this clinic's records never share a machine");
- the free Oracle machine is full — 2 OCPU / 12 GB hosts ~15 small projects like Ainak.

Then it is one change: point `app3.digitalduniya.site` at the new server's tunnel. The domain,
the URLs your customers bookmarked, and the backup scripts stay identical.

---

## Today's to-do list, in order

1. **Oracle/Tunnel live** — `ORACLE-GO-LIVE.md` + `CLOUDFLARE-TUNNEL.md` (one tunnel, wildcard DNS).
2. **Platform up** — copy `platform/` to the server, `docker compose up -d --build`,
   `PLATFORM-SETUP.md` (index page + Ainak both answering).
3. **v3.6.0 app** — online mode + migration + offline queue, so a shop actually bills on this.
4. **Pilot Sigra for two days** → then Nar/Ash/Chh/Jam, then the owner's dashboard.
5. **Shop-front** on `digitalduniya.site`: one page, three plans, a WhatsApp "request a demo" link.
6. **First paying second customer** — one shop, one vertical. That validates the model, not code.

---

## Files in this folder

| File | What it is |
|---|---|
| `platform/docker-compose.yml` | every project as a service, one network, one volume each |
| `platform/Caddyfile` | the router: subdomain → container (5 lines per project) |
| `platform/cloudflared/config.yml` | one wildcard ingress rule for the whole domain |
| `platform/PLATFORM-SETUP.md` | 20-minute one-time setup, and "add project #2 in 15 minutes" |
| `platform/Makefile` | `make up / ps / logs / reload / tunnel / backup` |
| `platform/backup-all.sh` | nightly tar of every volume + SQLite-safe database copy, 30 days |
| `platform/srv/site/index.html` | the `digitalduniya.site` front page (live demo in your viewer) |

---

*Digital Duniya · software for shops in Varanasi · 8 December 2026 · companion to
`ainak/ZERO-COST-GO-LIVE.md` and `ainak/ORACLE-GO-LIVE.md`*
