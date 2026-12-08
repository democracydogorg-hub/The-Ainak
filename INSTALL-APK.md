# The Ainak — Optical ERP **v3.3.0** (offline app · Android + Windows)

**This is a complete, self-contained app.** There is no server, no internet
requirement and no subscription. Login ids and passwords live inside the app,
bills and stock are saved in a database on the device, and every bill can be
printed or saved as a GST invoice PDF.

> **New in v3.3.0**
> * **Windows laptop support.** The same app now builds and runs as a normal
>   Windows program (`theainak.exe`) — same shops, billing, eye tests, stock,
>   GST reports and PDFs, data stored on the laptop.
> * **Operations guide inside the app** — *All features → Operations guide*:
>   the counter instructions, offline, no printing needed.
> * PDFs on a laptop are saved to **Desktop\The Ainak** (or Documents) and the
>   folder opens — print with Ctrl+P, attach to WhatsApp Web / mail.
> * Backups on Windows are written to that same folder; restore takes the full
>   file path.
> * Android APK still supports phones and tablets; the database format is the
>   same on both, so backup files move between phone, tablet and laptop.
> * Everything from v3.2.0 carried over: NEW/SAVED billing, editable/removable
>   lines, eye-test Rx on the bill, GST bracket / no-GST, zero demo data, no
>   credentials on screen, restored logo branding.

## 1. Download the files (v3.3.0)

| File | Use it for | Google Drive |
|---|---|---|
| **The-Ainak-v3.3.0-universal.apk** (30.5 MB) | Phones & tablets, Android 7+ | https://drive.google.com/file/d/1cKyw1ZzRWISUOWG0FSRaRcyoS6t41I7t/view |
| **The-Ainak-v3.3.0-source.zip** (1.8 MB) | Windows build kit: full Flutter source + `windows-kit\scripts\*.bat` + both guides | https://drive.google.com/file/d/1B1cq7Ifo7Yt8eFFXh1vF_q64jI-IKfVS/view |
| **The-Ainak-Windows-Setup-v3.3.0.pdf** (4 pp) | How to build/install/run on a Windows laptop | https://drive.google.com/file/d/1qYHtIld2Clifq12WtZLS_p0tRB5JehYT/view |
| **The-Ainak-Operations-Guide-v3.3.0.pdf** (10 pp) | The day-to-day shop manual (counter, HO, backups, GST) | https://drive.google.com/file/d/1ZVHeLJj_an4SkAijWlRYrCIhjQw6ehn0/view |

Direct download (skips the Drive viewer):
- APK: `https://drive.usercontent.google.com/download?id=1cKyw1ZzRWISUOWG0FSRaRcyoS6t41I7t&export=download&confirm=t`
- Source/Windows kit: `https://drive.usercontent.google.com/download?id=1B1cq7Ifo7Yt8eFFXh1vF_q64jI-IKfVS&export=download&confirm=t`

Sizes / MD5 (confirm the file arrived whole):
- `The-Ainak-v3.3.0-universal.apk` — 30,524,847 bytes — `e159c420b11f217c1799a43aca14b136`
- `The-Ainak-v3.3.0-source.zip` — 1,800,027 bytes (zip-tested OK)

## 2. Install on an Android phone or tablet

1. Tap the APK link → **⤓ download arrow** → wait for “Download complete”.
2. Open **Files → Downloads**. The file must be `The-Ainak-v3.3.0-universal.apk`,
   about **30 MB** (a few-KB file means a failed download — retry).
3. Tap it → **Install** → if Play Protect says *unknown app*, choose
   **More details → Install anyway**.
4. Open **The Ainak** → first launch asks you to **create the owner login**
   (name, email-style id, password 6+ characters). Nothing is pre-filled and no
   password is ever displayed.
5. Pick a shop → the counter is ready. (Full sequence: Operations Guide §1.)

> Upgrading from v3.2.0: install over it — same signing key, so bills, stock and
> logins are kept. Take a backup first anyway (Setup → Backup database).

## 3. Run it on a Windows laptop

Windows programs must be compiled on Windows, so the app ships as **source +
one double-click build script** (this is Flutter's rule, not a limitation of the app).

1. Install **Flutter for Windows** (`https://docs.flutter.dev/get-started/install/windows`)
   and **Visual Studio 2022 with “Desktop development with C++”** — `flutter doctor`
   must show a green tick for *Visual Studio*.
2. Unzip `The-Ainak-v3.3.0-source.zip` to, say, `C:\TheAinak-src`.
3. Double-click `windows-kit\scripts\build-windows.bat` (3–8 minutes the first time).
4. Copy the whole `flutter-ainak\build\windows\x64\runner\Release\` folder to
   `C:\TheAinak` and run **theainak.exe**.
5. `windows-kit\scripts\package-windows.bat` zips it for a pen drive.

Full detail, file locations, two-device workflow and troubleshooting:
**The-Ainak-Windows-Setup-v3.3.0.pdf**.

## 4. First hour, from zero (same on phone and laptop)

1. **Setup → Edit this shop's details** → address, phone, GSTIN, UPI id → Save.
   Repeat for each branch (you must be signed in to that branch).
2. **All features → Products** → add your real frames/lenses with cost, MRP,
   GST %, reorder level. (Delete a wrong item from the same screen.)
3. Sign in to **Head Office** → **Purchase from supplier** for opening stock →
   **Transfer stock HO → branch** to push it to the shops.
4. **Setup → Add a login** for each staff member: role (owner / manager /
   billing / accountant) and home shop.
5. Make one test bill on the counter: **Billing → NEW** → item → eye test →
   *Save & bill now* → PDF. Then erase the test data at the end
   (Setup → Erase all business data) or re-enter from a clean backup.

## 5. Billing rules the app enforces

* **NEW** = order taken, part payment (advance) allowed → waits in **SAVED**.
* **SAVED** = delivery: the full balance must be entered before the bill can be
  handed over; then the bill becomes PAID and the final invoice PDF is produced.
* Every line's rate / GST / qty is editable, and lines can be deleted, inside the bill.
* GST: per-item rates, or a whole-bill bracket (0/5/12/18/28 %), or **No GST**
  (prints as BILL OF SUPPLY / cash memo).
* Eye test (Rx) is captured in full detail with the bill and prints both as a
  power box on the invoice and as an A5 Rx slip.
* Head Office buys and transfers; it cannot bill customers.

## 6. Data, backup, safety

| Device | Database file | PDFs |
|---|---|---|
| Android | `/data/data/in.theainak.app/databases/theainak.db` | app documents folder, shared out |
| Windows | `%APPDATA%\TheAinak\theainak\theainak.db` | `Desktop\The Ainak\` |

* **Backup:** Setup → Backup database (weekly, minimum). Keep the file on Drive.
* **Restore:** Setup → Restore from a backup file → full path of the `.db`.
* **Start over:** Setup → Erase all business data (type `ERASE`) — keeps shops,
  logins and settings, clears bills/stock/products/customers/Rx.
* Each device keeps its own database; nothing syncs by itself. To move the books
  between phone and laptop, backup on one and restore on the other.

## 7. Support notes

- App id `in.theainak.app`, minSdk 24 (Android 7), targetSdk 36.
- Signing certificate SHA-256 `6394054466d918e49814f09b1538b15cc3e96bb223772398e5e63e39ad901d2f`
  (same as v3.2.0 → upgrades install over the old app).
- 18 automated tests cover billing maths, GST, advance→delivery, HO transfers,
  no-overselling, PDF rendering and the desktop layout (`flutter test`).
- "Package appears to be invalid" is always an incomplete download — check the
  size and MD5 above and re-download.

> The Ainak — Vision & Beyond · Optical Retail ERP v3.3.0 · Godowlia, Varanasi
