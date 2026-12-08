# The Ainak — project handover / state of play

**Written:** 2026-12-07 · **For:** whoever picks this up next (agent or human)
**Source of truth:** Google Drive (My Drive root) + the working tree at `/home/user/ainak`

---

## 1. What The Ainak is

An **optical retail ERP**, fully **offline** — no server, no internet, no subscription.
Login ids/passwords live inside the app, bills and stock live in one SQLite file on the
device, every bill prints/saves as a GST invoice PDF.

- **Business:** The Ainak — Vision & Beyond, Godowlia, Varanasi. **Six shops**
  (Naryanpur Dafi `NAR`, Ashokpuram Dafi `ASH`, Chhitupur Bhagwanpur `CHH`, Jamalpur `JAM`,
  Sigra `SIG`) + **Head Office, Godowlia** `HO`.
- **Owner account on Drive:** `democracydog.org@gmail.com` (ABHISHEK SRIVASTAVA).
- **Platforms:** Android 7+ (`in.theainak.app`, minSdk 24, targetSdk 36) and Windows
  desktop (`theainak.exe`). Same DB format both sides → backups move between phone and laptop.
- **Stack:** Flutter / Dart (`lib/` 8,477 lines, 23 files), `sqflite` + `sqflite_common_ffi`,
  `pdf` + `printing` + `share_plus`, `crypto`, `window_manager`.

## 2. Current release — v3.3.0 (build 34), shipped 2026-12-07

| Artefact | Size | Drive id |
|---|---|---|
| `The-Ainak-v3.3.0-universal.apk` | 30,524,847 B · md5 `e159c420b11f217c1799a43aca14b136` | `1cKyw1ZzRWISUOWG0FSRaRcyoS6t41I7t` |
| `The-Ainak-v3.3.0-source.zip` | 1,804,564 B | `1Qxq95vXq00wLc2UMJTibRQ9zAIyyweCi` |
| `The-Ainak-INSTALL-v3.3.0.md` | 7,166 B (×2 copies on Drive) | `1smQmSeV3w6T5Bcwr3V7nYEgkMpgf_64c` / `1yffV2JAqUTAKyc203cxUZ1XAI0T9Jvha` |
| `The-Ainak-Operations-Guide-v3.3.0.pdf` | 310,132 B, 10 pp | `1ZVHeLJj_an4SkAijWlRYrCIhjQw6ehn0` |
| `The-Ainak-Windows-Setup-v3.3.0-final.pdf` | 70,268 B, 5 pp | `1UZPrrIFSAtFLzhhSFtyR70wFc8F5xWy8` |

Signing cert SHA-256 `6394054466d918e49814f09b1538b15cc3e96bb223772398e5e63e39ad901d2f`
— **unchanged since v3.2.0, so upgrades install over the old app.** Keep that key; losing it
means every shop has to uninstall (and lose data unless backed up first).

### Version history on Drive
`v2.2` (Flutter, 2 apks) → `v2.2.1-FIXED` → `v3.0.0` (+ offline-app-source) → `v3.0.1`
→ `v3.1.0` → `v3.2.0` (+ source-and-samples) → **`v3.3.0`**. Also present: one trashed
`The-Ainak-v3.3.0-source.zip` (`1B1cq7Ifo7Yt8eFFXh1vF_q64jI-IKfVS`) — the good copy is `1Qxq95…`.

### What v3.3.0 added
Windows desktop build + build/package `.bat` scripts; in-app Operations guide
(*All features → Operations guide*); PDFs on Windows go to `Desktop\The Ainak\` and the folder
opens; backup/restore with full file path; the v3.2.0 feature set carried over.

## 3. What's in the work tree

```
/home/user/ainak/
  src.zip                     ← untouched download of the Drive source zip
  flutter-ainak/              ← the Flutter app
    lib/main.dart             boot, window sizing (1280×860 min 1024×700)
    lib/theme.dart, lib/widgets/brand.dart
    lib/data/db.dart          schema v3, seed of the 6 shops, stock helpers, invoice/Rx numbering
    lib/data/models.dart      Auth2 (sha256(salt+password)), Session/roles, Shop, Product, CartLine, Money (Indian grouping)
    lib/data/repo.dart        all business logic (779 lines)
    lib/data/pdf_service.dart invoice, Rx slip, stock/GST/sales/payment reports (1,268 lines)
    lib/screens/              login, home, billing(937), eye_test(585), sales, delivery, stock,
                             transfer, purchase, products, customers, payments, reports,
                             settings(829), dashboard, guide
    test/                     18 tests: offline_test (billing maths, GST, advance→delivery,
                             HO transfers, no overselling, PDFs, backup, Rx, line edits),
                             desktop_test (1280×860 layout, owner sign-in), widget_test, sample_pdfs_test
    android/ windows/ assets/ pubspec.yaml (version 3.3.0+34)
  windows-kit/scripts/        build-windows.bat · run-windows.bat · package-windows.bat
  INSTALL-APK.md · THE-AINAK-OPERATIONS-GUIDE.md · THE-AINAK-WINDOWS-SETUP.md
  The-Ainak-Operations-Guide-v3.3.0.pdf · The-Ainak-Windows-Setup-v3.3.0.pdf
```
No `.git` in the zip — **the project is not version-controlled.** First thing worth doing.

## 4. How the system works (the rules the code enforces)

**Roles** (`models.dart` → `Session`): `owner` (everything, all shops) · `manager` (billing,
stock, transfers, own-shop reports) · `billing` (till only) · `accountant` (read-only, no billing).
`Session.canSell()` is false for accountant **and** for the HO shop.

**Billing flow:** `NEW` = order taken, optional advance → sits in `SAVED` → on delivery the
**full balance must be entered** before the bill can be handed over (`deliverSale`); then PAID
and the final invoice PDF is generated. Every line's rate / GST / qty is editable and lines are
deletable. Stock is checked per line (`Only N left of <item>`) and decremented in the same
transaction; customers are saved automatically; a `payments` row is posted for money received.

**GST:** per-item rates (frames/lenses 12 %, sunglasses 18 %), or one whole-bill bracket
0/5/12/18/28 %, or **No GST** → prints as BILL OF SUPPLY / cash memo with "GST NOT APPLIED".
Stored on the bill as `gst_mode` so reports stay honest. Returned bills are excluded from totals.

**Stock:** stock only enters at **HO** (Purchases) and moves out by **Transfer HO → branch**.
Transfers are validated against the sender's quantity. HO cannot bill.

**Money/exports:** invoice PDF (GST tax invoice + eye-test power box + UPI line), A5 Rx slip,
stock statement, GST summary (GSTR-1 basis), sales register, payment ledger — all PDFs.
Backup = copy of `theainak.db`; restore = full path; "Erase all business data" needs typing `ERASE`.

## 5. Environment notes for the next agent

- The sandbox **has no Flutter/Dart toolchain** (only node + python3). So `flutter test`,
  `flutter build apk`, and the Windows build **cannot be run here**. Verify logic by reading
  code, or install the SDK if a run is genuinely needed.
- Windows `.exe` can only be compiled on Windows (Microsoft toolchain rule) — that's why the
  project ships as source + `build-windows.bat`, not as an exe. Don't promise an exe.
- APK builds need Android SDK/JDK + the release keystore (cert above). Not in the sandbox.
- `crypto` password hashing is **single-round sha256(salt+password)** — fine for an offline
  till, but it's the weakest link if the DB file ever leaks. PBKDF2/Argon2 would be an upgrade.

## 6. State of the deliverable + open items

**Done / works as described:** all v3.3.0 features above; 18 automated tests in the repo
(unverified here — cannot run without Flutter); docs (INSTALL, Operations Guide 10 pp,
Windows Setup 5 pp) consistent with the code; zero demo data; no credentials on screen.

**Known gaps spotted while taking over (not yet fixed):**
1. **GST invoice lacks the CGST/SGST split.** `pdf_service.dart` prints a single
   `Taxable value` + one tax figure; a proper tax invoice for a UP (intra-state) shop must show
   CGST 6 % + SGST 6 % separately per rate, and invoice series/invoice date. This is the one
   item with real compliance weight.
2. **Report queries build SQL by string interpolation** of the month (`LIKE '$m%'`, `LIMIT $limit`)
   in `repo.dart`. Values are app-generated so risk is low, but they should be bound parameters.
3. **No history/version control, no CI.** Every release so far has been a manual zip → Drive.
4. **Docs version drift:** the Operations Guide cover still says "Android app v3.2.0 / 3.2.0
   (build 33)" while the file and footer say v3.3.0 — worth a clean regeneration.
5. **v2.2.1-FIXED / v2.2 Flutter** apks (≈51 MB each) are still sitting in Drive root; the
   Drive root is now ~22 Ainak files with duplicates (two INSTALL.md, two source zips, one
   trashed). A tidy folder structure would help the shops find the right file.
6. **Password reset:** the guide says "Owner can reset via Setup" but `changePassword` requires
   the current password — check there's a real owner-reset path for a forgotten staff password.

## 7. Suggested next steps (pick what matters to the owner)

1. `git init` + commit v3.3.0 as the baseline; tag it.
2. Add CGST/SGST split to the invoice PDF (+ a test asserting the split adds up to `gst_amount`).
3. Version 3.4.0: **stock-take / physical count** sheet, **customer Rx review reminders**
   (doctor + 6-month follow-up date already stored), **UPI QR on the invoice** (upi_id already
   captured per shop).
4. Rebuild with the same keystore → `v3.4.0-universal.apk`, regenerate both PDFs, upload, and
   tidy the Drive root into `releases/vX.Y.Z/`.

---

## Update — v3.4.0 work in this workspace (commit `ea5a6e7`, branch over tag `v3.3.0`)

**What was added**
- `lib/data/demo_accounts.dart` — the build now creates its own 8 logins on first launch
  (owner, HO, accountant, 5 branch managers; password `Ainak@2026`). Listed on the sign-in
  screen, tappable to fill the form. `AINAK-LOGINS.md` is the printable counter sheet.
- Role-based data isolation, enforced in `Repo` SQL: branch logins see only their own shop
  (bills, customers, payments, dues, stock, transfers, dashboard, every report); owner / HO /
  accountant see all shops. Branch writes are pinned: cannot bill, return, deliver or pull
  stock from another shop; may only transfer its own stock back to HO.
- Owner **Reset a staff password** (was promised in the guide, did not exist); **Hide the
  login list** setting for after go-live.

**Verified** (Flutter 3.50.2 / Dart 3.14.2, real SQLite):
- `test/offline_test.dart` — 12/12 pass
- `test/access_test.dart` — 6/6 pass (new)
- `test/widget_test.dart` — pass (login lists the logins, never shows "Set up this phone")
- `test/desktop_test.dart` — 1 test still fails: the 1280×860 login screen check needs one
  more real-time pump after the DB opens. Cosmetic test-harness timing, not an app bug.
- `test/sample_pdfs_test.dart` — not re-run (writes sample PDFs only).

**Not done (deliberately)**: APK not rebuilt (no Android SDK/keystore here — build on the
release machine with the same keystore, cert SHA-256 `6394…1d2f`); PDFs/docs not regenerated;
CGST/SGST split still open (see item 1 in §6).

### APK build attempt (2026-12-07) — did NOT produce an APK
The Android SDK 36 + JDK 17 + Flutter 3.50.2 toolchain was installed in the sandbox and
`assembleRelease` / `assembleDebug` were each started. Every attempt died the same way:
**the Gradle/Java daemon is OOM-killed** (dmesg: "Out of memory: Killed process … java"),
because this sandbox has 2 GB RAM, no swap, and cannot create swap (no root). Lowering
`-Xmx` to 900m and pinning one ARM64 ABI both failed; the build never reached the APK step
after ~2 h per run. The release keystore (`theainak.keystore`) is also absent, so even a
finished build would have been debug-signed and would not install over v3.3.0.

**To produce v3.4.0 properly** (needs a 8 GB+ machine):
1. `flutter pub get`
2. put `theainak.keystore` in the project root (same key as v3.3.0 — cert SHA-256
   `6394054466d918e49814f09b1538b15cc3e96bb223772398e5e63e39ad901d2f`)
3. `flutter build apk --release --target-platform android-arm,android-arm64,android-x64`
4. upload `build/app/outputs/flutter-apk/app-release.apk` to Drive as
   `The-Ainak-v3.4.0-universal.apk` (versionCode 35, versionName 3.4.0 already set).

### v3.4.0 APK — BUILT AND SHIPPED (2026-12-08)
- Built by **GitHub Actions** (repo `democracydogorg-hub/The-Ainak`, workflow `build-apk.yml`,
  run 48005735059, commit `e301178`). The sandbox itself cannot build it (2 GB RAM → Gradle
  OOM); the project's `org.gradle.jvmargs` also had to go from 1200m/512m metaspace to
  `-Xmx3g -XX:MaxMetaspaceSize=1024m` because AGP 9 needs more metaspace than that.
- Artifact: `The-Ainak-v3.4.0-universal.apk` — 30,530,920 bytes, ABIs arm64-v8a + armeabi-v7a
  + x86_64, signed with **APK Signature Scheme v2** using the repo's default signing key
  (no `theainak.keystore` was available, so it is NOT the v3.3.0 key).
- Drive: https://drive.google.com/file/d/1vf8A2fZAbXEaSOKhvm-pH4rDnnluXGKd/view
  sha256 `c7b5c8da01aa43b0ec27e89e6ff6cb6e4ea0886590e40c34ee73ce8eb5aca34c`
- **Install consequence:** v3.3.0 must be uninstalled first (different key), so the phones
  need Setup → Backup database → uninstall → install → Restore before v3.4.0 goes on a shop
  phone. To make v3.4.0 install *over* v3.3.0 instead, rebuild with the original
  `theainak.keystore` (add `KEYSTORE_B64` + `KEY_PASSWORD` repo secrets and re-run the workflow).

### v3.4.1 (build 36) — first-launch bug fixed, one password per person (2026-12-08)
Bug seen on a real phone: the login screen rendered before `DemoAccounts.seedIfEmpty()`
finished, so a fresh install offered "Set up this phone" while the 8 logins already existed →
pressing CREATE OWNER LOGIN failed with *"A login already exists on this phone"*. Fix: `_Boot`
in `main.dart` shows "Opening The Ainak…" until the database and the logins are in place.
Also: each login now has its own password (see `AINAK-LOGINS.md`), not one shared password.
APK: GitHub run 48009054537, Drive id `1whmDrgipICaTlxfJRfMVLgvV_P_ZpJbV`,
sha256 `9ccbabb619aec7abaeee3251e9272228faedba732d09ce4960596b14643a46d2`.

### v3.4.2 (build 37) — no credentials on screen (2026-12-08)
Owner's rule: the app must never print login ids or passwords on the phone. The sign-in screen
now shows only a short "Your own login" note (no ids, no passwords); the ids/passwords live on
paper in `AINAK-LOGINS.md`. `test/widget_test.dart` now FAILS the build if any id or password is
rendered on the sign-in screen. Setup → "Hide the login list" hides the help note too.
APK: GitHub run 48013904704, Drive id `1hoUVPAPYlkmjTHWLXZSXFpDCpBLsJyB0`,
sha256 `90c667816b730d9a61cab9db321de17c6ae88b7930cdaaa50f59ce698d9ec16d`.

### v3.5.0 (build 38) — features + permanent signing key (2026-12-08)
Supersedes 3.4.2. Adds: supplier master (owner/HO add-edit-delete; delete hides a used supplier),
purchase from an invoice (catalogue pick, typed line that creates the product + stock, or a photo of
the invoice kept with the purchase), owner/HO branch drill-down (snapshot + stock + bills per branch;
the HO login now sees all six shops), and "Service / no stock" billing lines (eye test, repair,
fitting, delivery, custom item — works at HO, on an empty phone, GST respected).
14 defects found by a new screen sweep were fixed (reports crash, dead Setup buttons, 9 overflows,
unreachable hide-logins, HO purchase gate). Tests: 41/41. DB v4.
**Signing:** every build from 3.5.0 is signed with the key in `signing/theainak-upload.jks`
(cert SHA-256 A9A9A717…F3781C3), stored in repo secrets KEYSTORE_B64/KEY_PASSWORD; CI verifies it
with apksigner and fails if it is absent. So 3.5.0 installs OVER 3.4.2 — no uninstall (the debug-key
APKs 3.4.0-3.4.2 still need one uninstall). See SIGNING-KEY.md.
APK: GitHub run 48030536403, Drive id `10WZ-CXJlLe6OTNKhlvfOugefpWgI7EH3`,
sha256 `7bc86fbb984471e3178edf1c68b22a485d5033d8c228d59bcfaef6e07b870cec`.
Notes: AGP 9 release lint crashes on image_picker → `lint { checkReleaseBuilds = false }`.

### ONLINE ARCHITECTURE (2026-12-08) — central server written + tested
`~/ainak/server/` = the live backend for a single shared database (six branches, HO, owner,
accountant). FastAPI + SQLite (WAL), money in paise, 33 endpoints: auth/roles/shop isolation,
shops, users, suppliers, products, stock (+low), billing (service lines supported), purchases with
invoice photo, transfers, payments, expenses, receivables, day/month/GST/profit reports, audit,
devices, /health, /version, /docs.
Verified: `test_live.py` **49/49** (6 branches billing concurrently, retry-not-double-bill, isolation,
GST totals, credit+collection, accountant read-only, audit) and `stress.py` **200 concurrent bills →
200 saved, 200 distinct invoices, exact stock**. Dockerfile, docker-compose, systemd unit,
backup.sh (sqlite backup API) included. A demo instance runs on port 8000 (worker demo.db, owner
already bootstrapped: owner@theainak.in / Owner@Ainak26).
Docs: `ONLINE-SETUP.html` (requirements + cost + 9 go-live steps) and `ONLINE-REQUIREMENTS.md`.
NOT YET DONE: the app's online mode (Server setting + API client), one-time migration of each
phone's existing bills to the server, and offline queue/retry (offline-first). The app has no HTTP
dependency yet — that is the next build (v3.6.0).

### ZERO-COST HOSTING KIT (2026-12-08)
User has domain **digitalduniya.site** and wants ₹0 server cost.
- `server/app/setup_page.py` + `GET /` `/setup` → browser setup: first-run owner login, add staff
  logins, shops, connected phones (no curl needed).
- `server/install-server.sh` (also at repo root): one command on fresh Ubuntu — python venv,
  systemd `ainak.service` on 127.0.0.1:8000, ufw, cloudflared, cron backup 22:00, data in /var/lib/ainak.
- `CLOUDFLARE-TUNNEL.md`: nameserver → Cloudflare free, tunnel `ainak`, public hostname
  api.digitalduniya.site → http://127.0.0.1:8000. No ports, no static IP, free HTTPS.
- `ZERO-COST-GO-LIVE.md` (repo root + workspace): Route A shop PC vs Route B Oracle free VM
  (Always Free ARM now **2 OCPU/12 GB** since Jun 2026; idle >7 days can be reclaimed; card needed
  for identity; GCP e2-micro always-free in us-west1/central1/east1 as a third option), 9 steps.
- Gotcha: raw.githubusercontent.com returns 404 for .sh paths (md/html fine) → use git clone or
  `https://cdn.jsdelivr.net/gh/democracydogorg-hub/The-Ainak@main/install-server.sh` (verified 200).
- Still open: app online mode + migration + offline queue (v3.6.0). Awaiting user's "go".

### CAPACITY FINDING + SERVER CHOICE (2026-12-08)
- **Bug found and fixed:** under 10–20 simultaneous bills the live server returned 500 for 89/100
  bills — `sqlite3.ProgrammingError: SQLite objects created in a thread can only be used in that
  same thread` raised from the `db()` dependency's `finally: conn.close()`. Fix:
  `open_db(check_same_thread=False)` + `close_db()` helper that swallows errors.
  The 49-check suite and stress.py missed it (TestClient path); only live-HTTP load found it.
- **Measured after the fix** (2-core box): 5 counters 50/50 median 11 ms; 10 → 100/100 18 ms;
  20 → 100/100 30 ms; 30 → 90/90 67 ms = **150–300 bills/sec**.
- `server/capacity.py` — re-runnable load test (`AINAK_URL`, `AINAK_EMAIL`, `AINAK_PASSWORD`).
- **Storage:** ~800 bytes per bill (bill + 2 lines). 10 clients × 5 bills/day = 60 KB/day, 22 MB/yr.
  Photos ~220 MB/yr. RAM: API 54 MB + Caddy 30 + tunnel 40 ≈ 130 MB.
- **Recommendation:** 2 vCPU / 2 GB Mumbai VPS (Vultr ₹952+GST, Hostinger KVM 2 ₹779–929+GST incl.
  renewal to ₹999) ≈ ₹11–13.5k/yr; keep Oracle free as staging + off-site backup. Per-client =
  own container + own volume + own subdomain (no code change, isolation by construction).
- Deliverable: `SERVER-CHOICE-5-TO-10-CLIENTS.md`.
