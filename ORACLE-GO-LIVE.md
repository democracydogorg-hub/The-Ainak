# Oracle Cloud — console se, step by step (₹0, for `digitalduniya.site`)

**Short answer:** *console se karo* (the website console, not the phone app — the app is only for
monitoring). And do one extra thing most guides miss: **account ko Pay-As-You-Go me upgrade karo**.
Billing ₹0 rehti hai, par Oracle aapki machine ko "idle" bolkar band nahi kar sakta.

---

# Part 0 · Already have a console account? Check these 6 things first (5 minutes)

Do **not** create anything yet. In the console, top-right corner → open **Cloud Shell** (`>_` icon)
and paste this one block — it tells you everything:

```bash
export OCI_TENANCY=$(oci iam compartment list --all --query 'data[0]."compartment-id"' --raw-output)
echo "== home region =="
oci iam region-subscription list --query 'data[?status==`READY`].{region:region_name,home:"is-home-region"}' --output table
echo "== A1 limit vs used (per availability domain) =="
AD=$(oci iam availability-domains list --compartment-id "$OCI_TENANCY" --query 'data[0].name' --raw-output)
oci limits resource-availability get --compartment-id "$OCI_TENANCY" --service-name compute \
  --limit-name standard-a1-core-count --availability-domain "$AD" --output table
echo "== existing instances =="
oci compute instance list --compartment-id "$OCI_TENANCY" \
  --query 'data[].{name:"display-name",ad:"availability-domain",shape:shape,state:"lifecycle-state"}' --output table
echo "== boot volumes (free pool is 200 GB) =="
oci bv boot-volume list --compartment-id "$OCI_TENANCY" --query 'sum(data[].\"size-in-gbs\")' --raw-output
```

| # | Check | Where / command | Then |
|---|---|---|---|
| 1 | **Plan type** — Free Tier or Pay As You Go? | ☰ → Billing & Cost Management → **Billing Overview** (top shows *Plan type*) | PAYG → skip the upgrade step, you're already safe from idle reclamation. Free → Part 5 step 1 |
| 2 | **Home region** | ☰ → Governance & Administration → **Tenancy Details** → *Home Region* | Mumbai/Hyderabad → perfect. Anything else → see "wrong region" below |
| 3 | **Existing instances** | ☰ → Compute → **Instances** | If one is already doing another job, **do not** install on it. Create a new one (2 OCPU total is the free pool) |
| 4 | **A1 limit / used** | the Cloud Shell block above | `available` > 0 → you can create now. `available` 0 with 0 used → capacity shortage, use the retry loop |
| 5 | **Storage used** | ☰ → Storage → **Block Volumes → Boot Volumes** | Free pool is **200 GB total**. Already 150 GB used → new instance must use 50 GB or less |
| 6 | **Old 4 OCPU / 24 GB instance** | Instances → the shape column | **Resize to 2 OCPU / 12 GB now** (Actions → Edit → Shape), otherwise it is stopped then deleted |

### Then jump straight to Part 3
If checks 3–5 say you have a free, unused slot: create the instance exactly as **Part 2** says
(Ubuntu 24.04, A1.Flex 2 OCPU / 12 GB), then **Part 3 → install → Part 4 tunnel → Part 5 upgrade**.

### If your existing instance is **Oracle Linux**, not Ubuntu
Do not force the Ubuntu installer. Two clean options:

**Option 1 — just use Docker** (works on Oracle Linux 8/9, any CPU):
```bash
sudo dnf install -y docker git
sudo systemctl enable --now docker
sudo git clone --depth 1 https://github.com/democracydogorg-hub/The-Ainak.git /opt/ainak
cd /opt/ainak/server
sudo docker compose up -d          # data persists in the ainak_data volume
curl http://127.0.0.1:8000/health
```
Then install cloudflared with the **rpm** repo (Cloudflare's dashboard gives the exact
`dnf` commands) and point it at `http://127.0.0.1:8000`.

**Option 2 — rebuild the machine with Ubuntu 24.04.** Keep the old boot volume if it has data;
attach nothing, just create the new instance from the Ubuntu image and follow Part 3. Cleanest,
and the installer then handles everything.

### If your home region is not in India
You cannot change it. Two choices:

| Situation | What to do |
|---|---|
| Region is Singapore / Frankfurt / Ashburn etc., already has a free A1 | **Still use it.** Billing API calls are tiny; ~150–250 ms per call is fine for a bill (each bill is one request). Everything works, just a bit slower |
| Region is outside India **and** you have no instance yet | Create a **new Oracle tenancy** (new email + same or another card) with **Home Region = Mumbai**, and keep the old account for whatever it already does |
| You want lowest latency and refuse two accounts | Shop-PC route (`ZERO-COST-GO-LIVE.md`, Route A) is faster than any cloud from Varanasi |

### If the account is **not Oracle** but AWS / Google / Azure

| Console you have | Verdict |
|---|---|
| **Google Cloud** | Best alternative: **e2-micro, always free** in `us-west1`, `us-central1`, `us-east1`, 30 GB disk. Not time-limited. ~250 ms from India — acceptable |
| **AWS** | Free tier is **12 months only**, then ₹700–1,500/month. Fine for a test, not for running a shop |
| **Azure** | ₹/$200 credit for 30 days + 12 months of B1s, then billed. Same problem as AWS |
| **DigitalOcean / Linode / Hostinger VPS trial** | ₹0 only during the trial; ~₹400–800/month after. Honest choice if you want zero babysitting |

**Rule of thumb:** an existing Oracle free account is the best case — it is free forever and you
already passed the signup. Only the 6 checks above stand between you and a live server.

---

## The 3 facts that decide how you click (checked December 2026)

| Fact | What it means for you |
|---|---|
| Free ARM allowance is now **2 OCPU / 12 GB** (halved from 4/24 on 15 June 2026, no announcement) | Never ask for 4 OCPU / 24 GB — it will be stopped. Ask for **2 OCPU / 12 GB**, or less. |
| Oracle **reclaims "idle"** free machines (7 days: CPU < 20%, network < 20%, memory < 20%) | A shop server that is quiet all night looks idle. **Upgrading to Pay-As-You-Go removes this risk, and stays ₹0** inside the free limits. |
| **Home region is permanent** and India has only **Mumbai (ap-mumbai-1)** and **Hyderabad (ap-hyderabad-1)**, each with **one** availability domain | Choose **Mumbai** (closest to Varanasi). "Out of capacity" is common in India — plan for retries; you cannot switch availability domain here. |

**Before you start:** Oracle needs a **credit card** (Visa/Mastercard) to verify identity —
**prepaid and virtual cards are refused**, and some Indian debit cards fail. Card is *not charged*
on a free account; the ₹/$1 authorisation is reversed. **If you don't have a usable card,
use the shop-PC route (`ZERO-COST-GO-LIVE.md`, Route A) — no card needed there.**

---

## Part 1 · Account (15 minutes)

1. Go to **`cloud.oracle.com`** → **Sign up** (or `signup.oraclecloud.com`).
2. **Country:** India · **Name:** exactly as printed on the card.
3. **Email:** a real, working id (this becomes the console login) — use a personal one, not a
   shop gmail that staff can open.
4. **Verify email** → click the link → **verify mobile number** with the OTP.
5. **Home region: India West (Mumbai).** ⚠️ This cannot be changed later. Do not pick
   Singapore/Ashburn for "more capacity" — latency to Varanasi triples and Always Free must live
   in the home region anyway.
6. **Payment method:** card number, expiry, CVV. You will see an authorisation of about **₹85
   ($1)** — it is reversed.
7. **Verify identity** — Oracle may ask for PAN/Aadhaar-linked details or a selfie/ID check.
   Use the owner's own details.
8. Wait for the *"Your account is ready"* email (minutes to a few hours, sometimes a day).
   If Oracle rejects the signup, retry with a different email + card — this is common and not your
   fault.

> Trial credits (₹/$300, 30 days) appear too. **Ignore them** — build on Always Free, so nothing
> breaks when the trial ends. If the trial gave you a 4-OCPU A1, resize it to 2/12 before day 30
> or it will be disabled and deleted.

---

## Part 2 · Create the machine (10 minutes, in the console)

Console → ☰ → **Compute → Instances → Create instance**.

| Field | Set it to |
|---|---|
| **Name** | `ainak-server` |
| **Compartment** | your root compartment (usually the tenancy name) |
| **Placement / Availability domain** | whatever is offered (Mumbai has one) |
| **Image** | **Change image** → *Canonical Ubuntu* → **Ubuntu 24.04** (must show **Always Free-eligible**) |
| **Shape** | **Change shape** → *Ampere* → **VM.Standard.A1.Flex** → **OCPUs: 2, Memory: 12 GB** |
| **Boot volume** | **Custom size 50 GB** (default is fine; total free storage is 200 GB) |
| **Primary VNIC** | Create new VCN. **Assign a public IPv4 address: Yes** |
| **SSH keys** | *Paste public key* if you have one; otherwise **Generate a key pair for me** → **download both files** (you need the private key to log in) |

Click **Create**. It boots in 1–2 minutes. **Copy the Public IP address** — you'll use it once.

### If you get *"Out of host capacity"*
That is normal in Mumbai. Do one of these:
- try again after a few hours (Oracle says "several days"),
- create it with **1 OCPU / 6 GB** instead of 2/12 — much easier to get, and more than enough
  (this API uses under 200 MB),
- or run the retry loop in the console's own **Cloud Shell** (☰ → *Developer Services* →
  *Cloud Shell*, free, no setup) — it keeps trying every 2 minutes:

```bash
# Cloud Shell — press ▶ Cloud Shell, paste, wait. Ctrl+C to stop.
for i in $(seq 1 100); do
  oci compute instance launch \
    --compartment-id "$OCI_TENANCY" \
    --availability-domain "$(oci iam availability-domains list \
        --compartment-id "$OCI_TENANCY" --query 'data[0].name' --raw-output)" \
    --shape VM.Standard.A1.Flex \
    --shape-config '{"ocpus":1,"memoryInGBs":6}' \
    --image-id "$(oci compute image list --compartment-id "$OCI_TENANCY" \
        --operating-system "Canonical Ubuntu" --operating-system-version "24.04" \
        --shape VM.Standard.A1.Flex --query 'data[0].id' --raw-output)" \
    --subnet-id "$(oci network subnet list --compartment-id "$OCI_TENANCY" \
        --query 'data[0].id' --raw-output)" \
    --assign-public-ip true --display-name ainak-server && break
  echo "attempt $i failed (capacity) - retrying in 2 min"; sleep 120
done
```

---

## Part 3 · Log in and install (15 minutes)

**Easiest way, no terminal software:** console → **Cloud Shell** (the `>_` icon, top right) →
*Upload* your downloaded private key → then:

```bash
chmod 600 ~/ssh-key-*.key
ssh -i ~/ssh-key-*.key ubuntu@<PUBLIC-IP>
```
*(On Windows you can also use PowerShell with `ssh -i C:\path\ssh-key.key ubuntu@IP`.)*

Once you are on the server (`ubuntu@ainak-server:~$`):

```bash
# 1. a little swap so a 2 GB machine never dies of memory pressure
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

# 2. install The Ainak server (service, firewall, cloudflared, nightly backup)
sudo apt update -y && sudo apt install -y git
sudo git clone --depth 1 https://github.com/democracydogorg-hub/The-Ainak.git /opt/ainak
sudo bash /opt/ainak/install-server.sh

# 3. proof it is alive
curl http://127.0.0.1:8000/health
```

Expected: `{"ok":true,"shops":6,"users":0,"sales":0,...}`

**Two console settings that matter:**

1. **Networking → VCN → Security Lists → Default Security List:** leave it as it is — the default
   allows SSH (22) only, and that is exactly right. **Do not open 8000/80/443 to the world**;
   Cloudflare Tunnel reaches the server from *inside*, so no inbound port is needed.
2. **Block Volume:** boot volume 50 GB is inside the 200 GB free allowance.

---

## Part 4 · Public address on your domain (5 minutes)

Follow **`CLOUDFLARE-TUNNEL.md`**: add `digitalduniya.site` to Cloudflare (free), create the
tunnel `ainak`, then on the server run the install command Cloudflare shows, and add the public
hostname `api` → `http://127.0.0.1:8000`.

Result: **`https://api.digitalduniya.site/setup`** opens the setup page → create the owner login,
add one login per person. (No port opening, no certificate, no static IP.)

---

## Part 5 · Protect the free machine (10 minutes, do not skip)

1. **Upgrade to Pay-As-You-Go — billing stays ₹0.**
   ☰ → **Billing & Cost Management → Upgrade and Manage Payment → Upgrade to Pay As You Go**.
   Card authorisation about **$100 (≈₹8,400)** is placed and **reversed**; your bank decides how
   fast it disappears. After the upgrade Oracle **will not reclaim your instance for being idle**,
   and "out of capacity" almost disappears. You keep the same Always Free resources. This is why
   every experienced OCI user does it.
2. **Put a spending cap so a mistake can never cost you.**
   ☰ → **Governance & Administration → Tenancy Management → Limits, Quotas and Usage → Quotas** →
   create a quota in your root compartment:
   ```
   set compute quotas for compartment <your-compartment> to
     standard-a1-core-count = 2,
     standard-e2-micro-core-count = 2
   ```
   Now nobody (not even a mistyped shape) can launch a paid size.
3. **Budget alert at ₹1.** ☰ → **Billing → Budgets → Create budget** → amount **$1**, alert at 1%.
   Any accidental charge emails you the same day.
4. **Watch it first week:** Billing → *Cost Analysis* must stay at **₹0**.

---

## Part 6 · First checks (5 minutes)

```bash
systemctl status ainak          # active (running)
systemctl status cloudflared    # active (running)
curl -s https://api.digitalduniya.site/health
ls /var/lib/ainak/backups       # after the first 22:00
journalctl -u ainak -n 30       # if something is wrong
```

Then open `https://api.digitalduniya.site/setup` on your phone → create the owner login.

---

## What it costs, honestly

| Item | Cost |
|---|---|
| Oracle A1 2 OCPU / 12 GB + 50 GB boot + 10 TB egress | **₹0**, no expiry |
| Card authorisations (₹85 at signup, ≈₹8,400 at upgrade) | reversed; bank may hold a few days |
| Cloudflare DNS + Tunnel + HTTPS | ₹0 |
| `digitalduniya.site` | already yours |
| If you ever go over 2 OCPU/12 GB | billed hourly — the quota in Part 5 prevents this |

## Troubleshooting

| Symptom | Fix |
|---|---|
| *Out of host capacity* | retry / 1 OCPU-6 GB / Cloud Shell loop (Part 2) |
| `Permission denied (publickey)` | wrong key file, or `chmod 600` missing |
| Login works but `curl /health` fails | `journalctl -u ainak -n 50`; the unit needs `AINAK_DB=/var/lib/ainak/theainak.db` |
| Instance suddenly **Stopped** | Oracle idle reclamation → Part 5, upgrade to PAYG, then `Start` |
| `https://api…` gives 502/1033 | tunnel running but the app is down: `systemctl restart ainak` |
| Everything gone after months of no use | Oracle may end accounts idle 30+ days — never happens once the shops bill daily |

## Do not do these

- Do **not** pick a home region outside India for capacity.
- Do **not** open ports 80/443/8000 in the Security List "to make it work" — the tunnel needs none.
- Do **not** create a second instance on the same free allowance (200 GB storage + 2 OCPU is shared).
- Do **not** leave the private SSH key in Drive/WhatsApp; keep it in one safe place.
- Do **not** run the app as `root` or expose `/docs` publicly without a login (it is read-only docs,
  but keep the API behind its token — every endpoint except `/health`, `/setup` and `/auth/*`
  already requires a login).

---

*The Ainak · Oracle Cloud (Mumbai) go-live sheet · 8 December 2026 · companion to
`ZERO-COST-GO-LIVE.md` and `CLOUDFLARE-TUNNEL.md`*
