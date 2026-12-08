# The Ainak online — ₹0 server cost, on `digitalduniya.site`

Your domain is already there, so **the only thing you own is the machine that runs the server.**
Two ways to get one for ₹0. Pick one, then follow the numbered steps.

| | **Route A — shop PC / mini-PC at Head Office** | **Route B — Oracle Cloud free VM** |
|---|---|---|
| Cost | ₹0 if you already have a PC; ₹12–15k if you buy a mini-PC | ₹0 forever (Always Free) |
| Power cut / internet down | billing stops | billing stops (the cloud is up, your line is not) |
| Speed on the shop Wi-Fi | fastest (local network) | over the internet |
| Needs a card at signup | no | **yes** — Oracle verifies identity with a card/prepaid is refused |
| Setup effort | 20 minutes | 1–2 hours (account + capacity retries) |
| Best for | a shop that already keeps a billing PC switched on | no reliable PC in the shop |

> **My recommendation:** start with **Route A** on whatever PC runs the shop's billing today.
> It is free today, it is the fastest for the counters, and Cloudflare gives it a public
> `https://api.digitalduniya.site` address anyway. Move to Oracle later if the PC is a problem.

---

## What you do, in order

### Step 0 · Point the domain at Cloudflare (10 min + waiting)

1. Cloudflare → **Add a domain** → `digitalduniya.site` → **Free** plan.
2. Replace the nameservers at your registrar with the two Cloudflare gives you.
3. Wait for **Active**.

*Only domain work — no server yet. Do it now so it is ready when the server is.*

### Step 1 · Choose the machine

**Route A (recommended):** the PC/mini-PC at Head Office. Windows 10/11 or Ubuntu.
Ask yourself only: *is it switched on during shop hours?* If yes, use it.

**Route B:** Oracle Cloud **Always Free** — `VM.Standard.A1.Flex`, **2 OCPU / 12 GB RAM**,
Ubuntu 24.04, home region India (Mumbai/Hyderabad). Notes from today's allowances:
- the free ARM allowance is **2 OCPU / 12 GB** (halved from 4/24 in June 2026);
- if you see *"Out of host capacity"*, try another availability domain or retry over a few days;
- free instances **idle for 7 days (CPU, network and memory under 20%) can be reclaimed** —
  a shop billing every day never looks idle;
- a free account **cannot be charged**, but Oracle may still ask for a card to verify identity.

Also genuinely free and simpler than Oracle: **Google Cloud `e2-micro`** (always free in
`us-west1`, `us-central1`, `us-east1`, 30 GB disk) — works fine at this load, slightly slower
from India.

### Step 2 · Put Ubuntu on the machine (skip if it is a cloud VM)

Route A on a Windows PC: either
- **WSL2** (Windows + `wsl --install -d Ubuntu`, then run everything below inside Ubuntu), or
- install **Ubuntu 24.04** on it (recommended if it is a spare PC), or
- keep Windows and use the plain-Python path in `server/README.md`.

### Step 3 · One command installs the server

On the machine (Ubuntu / WSL), with internet:

```bash
sudo apt install -y git
sudo git clone --depth 1 https://github.com/democracydogorg-hub/The-Ainak.git /opt/ainak
sudo bash /opt/ainak/install-server.sh
```

*(one-line alternative: `curl -fsSL https://cdn.jsdelivr.net/gh/democracydogorg-hub/The-Ainak@main/install-server.sh | sudo bash`)*

It installs Python, the app in `/opt/ainak`, a service that starts on boot and restarts on crash,
cloudflared, a firewall, and a **nightly backup at 22:00** in `/var/lib/ainak/backups`.
Data lives in `/var/lib/ainak` — the installer never deletes it, and re-running is safe.

Check: `curl http://127.0.0.1:8000/health` → `{"ok":true,"shops":6,"users":0,"sales":0}`

### Step 4 · Create the owner login — in a browser, not a terminal

Open **`http://<server-ip>:8000/setup`** on any phone or PC on the shop Wi-Fi
(the installer prints the address). A page opens:

1. **First run · create the owner login** → name, `owner@digitalduniya.site`, a strong password.
2. The page then shows **Add a staff login** — add one per person:
   - each branch: role **manager**, shop = that branch
   - Head Office: role **manager**, shop = **HO**
   - accountant: role **accountant**, shop = *works across all shops*
   - optional per cashier: role **billing**, shop = their branch
3. **Shops**, **Logins on this server** and **Phones that have connected** are on the same page.

Write each person's id and password on paper and hand it over — the same rule as the app:
nothing is ever displayed on a phone.

### Step 5 · Make `api.digitalduniya.site` live (Cloudflare Tunnel, ₹0)

Follow **`CLOUDFLARE-TUNNEL.md`** (5 clicks + one command). Result:

```
https://api.digitalduniya.site/health  ->  {"ok":true,"shops":6,...}
```

No port forwarding, no static IP, no certificate to renew — Cloudflare does the HTTPS.

### Step 6 · Install the app on each phone and connect it

1. Install **`The-Ainak-v3.6.0-universal.apk`** (online build — installing now).
2. App → **Setup → Server** → type `https://api.digitalduniya.site` → **Connect & test**.
3. Sign in with that person's own login. The phone now reads and writes the central books;
   a bill rung in Sigra shows on the owner's dashboard immediately.

### Step 7 · Load the catalogue and the opening stock (once)

- Owner login → **Products** → add frames, lenses, sunglasses, solutions (or import a list).
- **Purchase from supplier** → one "opening stock" invoice at HO.
- **Transfer stock** → HO → each branch, the quantities physically on that shelf.
- From then on the stock figure is live for everyone.

### Step 8 · Backups that actually work

Already scheduled (`/var/lib/ainak/backups`, 30 days). Add the off-site copy — free:

```bash
# on the server, once: rclone to the shop's Google Drive
sudo apt install -y rclone && rclone config     # follow the wizard, choose Google Drive
# then nightly at 22:30
echo '30 22 * * * root rclone copy /var/lib/ainak/backups gdrive:ainak-backups --max-age 48h' \
  | sudo tee /etc/cron.d/ainak-offsite
```

### Step 9 · Pilot, then switch

Run **one branch** online for two days while the others stay on the old app. Check:
- the owner's dashboard shows that branch's bills within seconds;
- the day's total matches that counter's cash box;
- **Devices** lists that phone with a fresh "last seen".

Then switch the other four, and keep the printed fallback `http://<server-ip>:8000` at each counter.

---

## Costs, exactly

| Item | Cost |
|---|---|
| `digitalduniya.site` | already yours (renewal ~₹700–1,200/yr at your registrar) |
| Cloudflare DNS + Tunnel + HTTPS | **₹0** |
| Server software, app, backups | ₹0 |
| Route A: the shop PC | ₹0 (electricity only) |
| Route B: Oracle / GCP free VM | ₹0 (card needed for Oracle identity check) |
| **Total** | **₹0/month** (+ domain renewal next year) |

## The honest limits of ₹0

1. **A power cut or a dead internet line stops billing.** Mitigations: UPS on the server PC
   (₹2,500), a 4G router as a second line, and the printed LAN fallback address. The permanent
   fix is offline-first billing with a queue — the next build.
2. **Free tiers are not promises.** Oracle halved its free ARM allowance in June 2026 and can
   reclaim idle machines; a shop billing daily is never idle, but keep the documented
   install command so a new machine can be rebuilt in 10 minutes.
3. **One server is one point of failure.** The nightly backup + off-site copy is what makes that
   survivable — test a restore once, before the first real bill.

---

## What is done, and what this next build adds

| Ready now | This build (v3.6.0) |
|---|---|
| Central API (33 endpoints), 49 automated checks, 200-bill stress test | App **online mode**: Server setting, API client, every screen reading/writing the central books |
| Browser **setup page** (`/setup`) for owner + staff logins | **One-time migration** of each phone's existing bills/stock/customers to the server |
| One-command installer, systemd, backup script, Cloudflare Tunnel steps | **Queue + retry**: a bill is never lost when the line drops mid-bill |
| Shop isolation, audit trail, GST/day/month/profit reports | Guarded switch in the app so a phone moves to online only after its data is uploaded |

---

*The Ainak — Vision & Beyond · Optical Retail ERP · Godowlia, Varanasi · zero-cost online plan,
8 December 2026*
