# Server choice for 5–10 clients (one of them 3 branches)

**Answer first:** a **2 vCPU / 2–4 GB VPS in Mumbai at ₹500–1,100/month** is enough, and you should
keep your **free Oracle box as the staging + backup machine**, not as the paid production server.
Your load is so small that price — not capacity — should decide, so buy reliability, snapshots and
an Indian invoice, and spend the saved money on backups and support.

Measured today on this machine (2 cores), not estimated:

| Counters billing at the same moment | Bills | Succeeded | Median | p95 (slowest 5%) |
|---|---|---|---|---|
| 5 | 50 | 50/50 | **11 ms** | 46 ms |
| 10 | 100 | 100/100 | **18 ms** | 95 ms |
| 20 | 100 | 100/100 | 30 ms | 236 ms |
| 30 | 90 | 90/90 | 67 ms | 475 ms |

That is **150–300 bills per second**. Your whole book of business is about **300 bills per day**.

---

## 1. Your load, in numbers

| What | Count | Per day |
|---|---|---|
| Clients | 5–10 | — |
| Sites (one client has 3 branches) | 7–12 | — |
| Counters (phones) — assume 2 per site | 14–24 | — |
| Bills per shop | **5** | 35–60 bills/day total |
| Peak burst (all counters at once, which never happens) | 24 | 24 bills in a minute |
| API work per bill | 1 request, ~10–30 ms | **0.02% of one core** |
| Storage per bill (bill + 2 lines) | **~800 bytes** | 60 KB/day → **22 MB/year** |
| Purchase-invoice photos | ~3/day × 200 KB | ~220 MB/year for all clients |
| Memory: API + Caddy + tunnel | **~130 MB** | of a 1,000–12,000 MB machine |

**Conclusion:** ten such clients use under **1% of a 1 GB server**. Disk, not CPU, will run out
first — and even that takes years with a 25–50 GB disk.

### One honest flag
*"5 bills per shop"* — if that is **5 per day**, this is a hobby-sized load and any ₹500 VPS is fine.
If you meant **5 bills per minute, all day**, that is 700,000 bills/year for ten clients — still only
~2 bills/second, still nothing. **The server is never going to be your limit; the counter's internet
connection will be.** Do not let anyone sell you a big machine for this.

And a business flag: a shop billing only 5 times a day will not pay ₹5,000/year for a billing app.
Sell the **branch bundle** (₹4–6k per site/year including backup + support), not "billing software",
and show them the owner dashboard and GST reports — that is what they are buying.

---

## 2. Which server — the three real options

All prices checked **November 2026**, per month. Foreign providers bill in USD, so 18% GST applies
under reverse charge (you pay it yourself, and can claim it if you are GST-registered); Indian
providers charge GST on a proper tax invoice.

| Option | Spec | ₹/month | Best at | Watch out |
|---|---|---|---|---|
| **Vultr Mumbai** — recommended | 1 vCPU / 1 GB / 25 GB NVMe | **₹476 + GST ≈ ₹562** | reliability, snapshots, API, Mumbai ping ~3 ms | USD billing, GST via RCM |
| **Vultr Mumbai** — comfortable | 2 vCPU / 2 GB / 50 GB | ₹952 + GST ≈ ₹1,123 | 10 clients + staging + headroom | same |
| **Hostinger KVM 1** (India) | 1 vCPU / **4 GB** / 50 GB NVMe | **₹599 + GST ≈ ₹707** (renews ₹999 + GST) | most RAM per rupee, INR + GST invoice | 24-month prepay, renewal jumps 67% |
| **Hostinger KVM 2** (India) | 2 vCPU / **8 GB** / 100 GB | ₹779–929 + GST ≈ ₹919–1,096 | 10 clients and room to grow | same renewal pattern |
| **AWS Lightsail Mumbai** | 2 vCPU / 1 GB / 40 GB | $7 ≈ ₹667 + GST ≈ ₹787 | AWS console you already know, $100–200 free credit | half the transfer allowance in Mumbai |
| **DigitalOcean Bangalore** | 1 vCPU / 1 GB | $6 ≈ ₹571 + GST ≈ ₹674 | simple, good docs | Bangalore ping ~60 ms from Varanasi |
| **E2E Networks** (India, MeitY-empanelled) | 2 vCPU / 4 GB | ₹1,499 + GST ≈ ₹1,769 | clients who ask "where is my data?" — Indian DC, INR, GST invoice, DPDP-friendly | costlier |
| **Oracle Always Free** (you have it) | 2 OCPU / 12 GB | **₹0** | staging, DR copy, demos, testing releases | no SLA, idle reclamation, card identity, capacity errors |
| **Shop mini-PC at HO** | your own box | ₹0 + electricity | a single client who insists on local | you are the data centre; power cut = your fault |

### What I would actually do
1. **Buy a 2 vCPU / 2 GB Mumbai VPS (Vultr ~₹1,123 incl. GST, or Hostinger KVM 2 ~₹919).**
   Two gigabytes buys you calm: 10 client containers, staging, and a rebuild without a panic.
2. **Keep Oracle free as `staging.digitalduniya.site` + the off-site backup target.** Free
   redundancy, and you test every release there before touching a paying client's server.
3. **Do not buy more than that until a client's bill count or a second product forces it.** The
   trigger to move up is 50% sustained CPU, not a feeling.

Cost of the whole thing at 10 clients:

| Item | ₹/year |
|---|---|
| Mumbai VPS 2 GB (incl. GST) | 11,000–13,500 |
| Domain `digitalduniya.site` | 700–1,200 |
| Backup (rclone → your Drive + Oracle copy) | 0 |
| Cloudflare DNS/tunnel/HTTPS | 0 |
| **Total** | **≈ ₹12,000–15,000** |
| Revenue at 10 sites × ₹5,000 | **₹50,000** |
| **Gross margin** | **≈ ₹35,000–38,000/yr** (before your time, CA, and support) |

That margin is real but thin, which is another reason to sell the branch bundle and the setup fee
(₹3–5k one-time per client is often bigger than a year of hosting).

---

## 3. How to run 10 clients on one server — the technically best structure

Your app is single-tenant today (one database with six shops). **Do not rewrite it for sharing.**
Give **each client their own container and their own database**, routed by subdomain:

```
client1.digitalduniya.site ─┐
client2.digitalduniya.site ─┤  Cloudflare tunnel → Caddy → ainak-client1:8000 (volume c1_data)
client3.digitalduniya.site ─┘                          → ainak-client2:8000 (volume c2_data)
                                                      → ainak-client3:8000 (volume c3_data)
```

| Why this shape | |
|---|---|
| **Zero code change** | the same image is reused; only the volume and hostname differ |
| **Isolation by construction** | one client's data physically in their own file; a query bug cannot cross clients |
| **Backup / restore / export per client** | one volume, one `.db` → "your data, here it is" in a minute |
| **Move a client later** | copy their volume to a new server, change one CNAME — no migration code |
| **A crash stays contained** | one container restart does not blink the others |
| **Cost** | ~70 MB RAM per container → 10 clients ≈ 700 MB; fits a 2 GB VPS with room |

Add a client in 10 minutes: one `docker-compose` service, one volume, one Caddy block, one DNS name
(the wildcard `*.digitalduniya.site` already answers, so often **no DNS work at all**).

### When that stops being right
- A client with **50+ branches** or heavy reporting → their own VPS.
- You start selling a **multi-tenant web portal** where clients see each other (not now).
- Sustained CPU > 50%, or SQLite waiting > 100 ms at peak → move that one client to Postgres or its
  own machine. You will see this coming in the capacity script long before a client does.

---

## 4. Services — what "better in terms of services" really means at this size

These cost ₹0–500/month and matter far more than extra RAM:

| Service | How | Why |
|---|---|---|
| **Automatic snapshots** | Vultr/DigitalOcean snapshot, weekly | rebuild a dead server in 5 minutes |
| **Nightly database copy** | `backup.sh` + `rclone` to Drive + a copy on the Oracle box | two copies in two places |
| **Restore drill** | restore one client into a test container once a month | an untested backup is a rumour |
| **Uptime monitoring** | free UptimeRobot / Cloudflare health check on `/health` every 1 min | you hear about an outage before the shop calls |
| **Status page** | one page listing each client's subdomain + green/red | looks professional, ends "server down?" calls |
| **Login rate limit** | Cloudflare WAF rule on `/auth/login`, 5/min | stops password guessing |
| **Daily report email** | cron: day report → owner's WhatsApp/email at 9 pm | the single feature owners love most |
| **Per-client audit log** | already in the API (`/audit`) | settles "who cancelled that bill" arguments |

---

## 5. Why not run the paying clients on the ₹0 Oracle box

It works — and you should use it — but not as the only place a paying client's books live:

- **No SLA and no support tickets** on Always Free (community forum only).
- **Idle reclamation** and the June 2026 halving show the rules can change without notice.
- **Capacity errors** can block a rebuild exactly when you need one.
- **Card/identity dependency** on an account you may not control in two years.

Use it as: staging, DR copy, demo box, and the place you test a release before deploying it to the
machine clients pay for. That combination is genuinely free and genuinely useful.

---

## 6. This week's checklist

1. Buy the **2 GB Mumbai VPS** (Vultr or Hostinger). ₹1,000/month, billed to your business.
2. Copy `platform/` there, `docker compose up -d --build`, wildcard DNS + one tunnel.
3. **Per client:** container + volume + subdomain (`client1.…`), then `/setup` → owner login.
4. Cron: nightly `backup-all.sh` → Drive; monthly restore test into a spare container.
5. UptimeRobot on every `/health`; Cloudflare rate limit on `/auth/login`.
6. Re-run `python3 server/capacity.py` **on the real server** and keep the output — that is your
   "we tested it" evidence for the next client.
7. Only then take client #6 — after v3.6.0 (app online mode + offline queue) is live on Sigra.

---

*Rates checked 2 Nov 2026 (comparehost India VPS Index, provider pages). Latency and throughput
measured on this workspace's 2-core machine, 8 Dec 2026. Companion: `ZERO-COST-GO-LIVE.md`,
`ORACLE-GO-LIVE.md`, `digitalduniya/PLATFORM-STRATEGY.md`.*
