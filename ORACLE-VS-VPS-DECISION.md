# Oracle se shuru karein ya VPS lein? — the decision, with a date on it

**Answer: haan — Oracle se shuru karo. Par phase-1 ke roop me, evam "disposable" rakho.**
Ek clear tripwire rakho: **jitne din paying client 2 se kam hain, Oracle theek hai. Doosra paying
client aate hi ₹1,000/month ka Mumbai VPS le lo** — aur us din migration 20 minute ka kaam hona
chahiye, isliye aaj hi wo raasta bana diya hai (tested scripts, neeche).

Yeh "haan" conditional hai. Neeche wahi 3 facts hain jinki wajah se condition hai.

---

## Oracle par production chalane ke 3 asli khatre (aapke case me)

| # | Fact (dated) | Aapke liye matlab |
|---|---|---|
| 1 | **Idle reclamation**: 7 din tak CPU < 20%, network < 20%, memory < 20% → Oracle machine band kar sakta hai. Aapka client **din me 5 bill** karta hai → CPU ~0.01% → **exactly wahi profile jo Oracle reclaim karta hai.** | Free tier par ek "quiet" dukaan sabse zyada risk me hai. PAYG upgrade isse bachata hai (bill ₹0 rehta hai) |
| 2 | **Koi SLA nahi, koi support ticket nahi** (Always Free = community forum). June 2026 me Oracle ne limits **chupchap aadhi** kar di (4/24 → 2/12) aur 18 Aug 2026 ke baad zyada wali machines terminate. | Rules bina bataye badal sakte hain. Client ka bill data aisi machine par ho to aap jawabdeh hain |
| 3 | **"Out of host capacity"** — Mumbai me naya instance na milna aam baat hai. | Machine mar gayi to **usi din** dobara nahi ban sakti. Rebuild plan pehle se chahiye |

Plus: free account **card identity** par tika hai; account kabhi bhi verify/close ho sakta hai, aur
**paying client ke books** ke liye "free account, no contract" ek business risk hai (DPDP ke zamane me
client poochh sakta hai "data kahan hai, contract kya hai"). Aap us par tick karke chal sakte hain —
bas jaan-boojh kar.

## Oracle kahan best hai (aur ye excuse nahi, asli fayda hai)

- **Staging** — har release pehle `staging.digitalduniya.site` par test, phir client ke server par.
- **Doosri backup copy** — raat ka backup Oracle par bhi (do jagah, do provider).
- **Demo box** — naye client ko dikhane ke liye, 10 minute me fresh.
- **Client #1 (Sigra)** — free, aur agar 2 hafte me kuch toota to aapne ₹0 khoya.
- 2 OCPU / 12 GB itna zyada hai ki 15 chhote projects fit ho jayen.

---

## Phases — kab kya

| Phase | Kab | Kahan | Kharcha |
|---|---|---|---|
| **1 · Abhi** | 0–2 paying clients, Sigra pilot | **Oracle** (PAYG upgrade karke, quota cap + budget alert) | ₹0 |
| **2 · Trigger** | **2nd paying client** (ya pehla client ₹10k+ ka) | **Mumbai VPS 2 vCPU / 2 GB** (Vultr ₹952+GST / Hostinger KVM 2 ₹779–929+GST) | ~₹1,000/mo |
| **3 · Growth** | 10+ clients, ya 50+ branches wala ek client | 4 GB VPS; bade client ko apni machine | ₹1,800–2,400/mo |
| **Hamesha** | — | Oracle = staging + off-site backup (free) | ₹0 |

**Tripwire likh lo aur us din mat socho:** *"Doosra paying client aaya → VPS order."*
Client ke liye Oracle chordne ka doosra trigger: koi client poochhe "server kahan hai / SLA kya hai".

---

## Phase 1 abhi ka checklist (Oracle par safe production)

1. **PAYG upgrade** (`ORACLE-GO-LIVE.md` Part 5) — idle reclamation khatam, bill ₹0.
2. **Quota cap** `standard-a1-core-count = 2` + **$1 budget alert**.
3. **Snapshot/backup dono jagah**: raat ka `backup-all.sh` → Drive **aur** ek copy apne PC par.
4. **UptimeRobot** → `https://api.digitalduniya.site/health` har 1 minute.
5. **Restore drill ek baar** — ek client ko test container me restore karke dekh lo ki bills match karte hain.
6. **Rebuild plan likha hua** — naya instance + `install-server.sh` + `import-client.sh` = 20 minute
   (capacity error aaye to 1 OCPU / 6 GB try karo, wahi kaafi hai).

---

## Move karne ka raasta — aaj hi bana diya, test kiya

`digitalduniya/platform/scripts/` me teen script hain:

| Script | Kaam | Tested |
|---|---|---|
| `new-client.sh client4 "Sharma Optics"` | compose service + volume + Caddy route add, start | **yes** — 3 clients ek saath add kiye, YAML valid, Caddy `Valid configuration`, duplicate guard ok |
| `export-client.sh client1` | **SQLite online-backup API** se consistent snapshot + photos + manifest → ek `.tar.gz` | syntax ok (docker par chalta hai) |
| `import-client.sh client1 file.tar.gz` | volume banao, unpack karo, service start | syntax ok |

**Client ko shift karna (Oracle → VPS) = ek client ka 20 minute, billing band kiye bina:**

```bash
# on the OLD box
./scripts/export-client.sh client1
rclone copy exports/client1-*.tar.gz gdrive:ainak-clients      # off-site first

# on the NEW box
scp export tar → /opt/platform/exports/
./scripts/new-client.sh client1 "Client name"                  # service + route
./scripts/import-client.sh client1 exports/client1-2026-12-08.tar.gz
curl -s https://client1.digitalduniya.site/health              # bill count match karo
```

DNS touch karne ki zaroorat nahi — wildcard `*.digitalduniya.site` dono taraf answer karta hai;
bas tunnel naye box par chala do. Purana Oracle box **staging + backup** ban jata hai.

Isi wajah se "Oracle se shuru karo" ek safe jawab hai: **aap Oracle me phase 1 me invest kar rahe ho,
Oracle me nahi** — scripts, installer, platform, backup wo sab portable hain.

---

## Kharcha, dono tarah

| | Oracle (Phase 1) | Mumbai VPS 2 GB (Phase 2) |
|---|---|---|
| Monthly | **₹0** | ₹952 + GST ≈ **₹1,123** (ya Hostinger ₹779–929 + GST) |
| Yearly | ₹0 | ₹11,000–13,500 |
| 2 clients × ₹5,000 revenue | ₹10,000 | ₹10,000 |
| **Margin** | **₹10,000 (100%)** | **~₹0–−₹3,500** ⚠️ |
| Reliability | no SLA, idle risk, capacity risk | SLA, snapshots, support |
| Rebuild aaj possible? | nahi (capacity) | haan (snapshot, 5 min) |

**Doosri baat jo table kehti hai:** 2 clients ki fees se VPS ka kharcha cover nahi hota. Isliye
sirf hosting bechne se business nahi chalega — **setup fee (₹3–5k/client) + AMC** zaroori hai, warna
aap 10 clients par bhi ₹35k/saal par atke rahoge. Phase 2 ka VPS tab lo jab **revenue uske laayak** ho,
ya client expect kare.

---

## Client ko kya bolein (agar poochhe)

> "Aapka data do jagah rehta hai — ek live server par, ek raat ka backup doosri machine par.
> Phase 1 me hum managed server par hain; jaise hi aapki branch badhegi, aapko dedicated server
> mil jayega, aapko kuch karna nahi hoga — sirf tez hoga."

Jhooth mat bolo ("enterprise-grade cloud" mat bolo). "Hamara server, aapka data, roz backup, 20
minute me restore" — ye sach hai aur yahi bikta hai.

---

## Faisla, ek line me

**Haan, Oracle par continue karo — PAYG upgrade + quota cap + do jagah backup ke saath — aur
doosre paying client ke din VPS le lena. Migration ab 20 minute ka kaam hai, isliye aaj ka faisla
kal ko bandhan nahi banega.**
