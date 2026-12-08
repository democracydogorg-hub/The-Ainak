# The Ainak on a Windows laptop

**Version 3.3.0 · desktop build** — the same shops, bills, eye tests, stock and reports as the
Android app, running as a normal Windows program (`theainak.exe`) with the data stored on the
laptop. No internet, no server, no browser.

> Read this once before installing. Sections 1–3 get the program onto the laptop; section 4 is
> what the counter does every day; section 5 is backups and moving data between devices.

## 1. What you receive

| File | What it is |
|---|---|
| `The-Ainak-3.3.0-windows.zip` | The built program (when a Windows build has been made for you) |
| `The-Ainak-3.3.0-source.zip` | The full Flutter source + the batch scripts, if you prefer to build it yourself |
| `scripts\build-windows.bat` | One double-click build: makes the .exe on a Windows PC |
| `scripts\package-windows.bat` | Zips the built app for a pen drive |
| `The-Ainak-Operations-Guide-v3.3.0.pdf` | The day-to-day shop manual (same for phone and laptop) |
| `The-Ainak-Windows-Setup-v3.3.0.pdf` | This document |
| `The-Ainak-v3.3.0-universal.apk` | The Android build, if the phone/tablet should run the same books |

A Windows `.exe` can only be compiled on Windows (Microsoft's toolchain rule). If you have the
zip that already contains `theainak.exe`, skip to **section 3**.

## 2. Build it yourself (one time, 15–30 minutes)

1. Install **Flutter for Windows** from `https://docs.flutter.dev/get-started/install/windows`
   (it also installs Git). Accept the default location, then open a **new** Command Prompt.
2. Run `flutter doctor`. You need the line **Visual Studio — develop for Windows** to show a
   green tick. Flutter's page links the Visual Studio installer; in it tick
   **Desktop development with C++** (about 2 GB download).
3. Unzip `The-Ainak-3.3.0-source.zip` to, say, `C:\TheAinak-src`.
4. Double-click `scripts\build-windows.bat`. The first build takes 3–8 minutes.
5. The finished program is in `build\windows\x64\runner\Release\`.

> If `flutter doctor` complains about anything else, fix that line first — the build script stops
> with a clear message instead of half-building.

## 3. Install on the shop laptop

1. Copy the **whole** `Release` folder to `C:\TheAinak` (not just the .exe — the folder holds the
   engine and the app's data files).
2. Make a shortcut: right-click `theainak.exe` → **Send to → Desktop (create shortcut)**.
   Rename it *The Ainak*.
3. Open it. First launch asks you to **create the owner login** (name, email-style id, password of
   6+ characters). That login opens all six shops plus Head Office, exactly like the phone.
4. `Setup → Edit this shop's details` → address, phone, GSTIN, UPI id for the branch that owns
   this laptop, then **Save**.
5. Windows Firewall may ask for network access on first run — the app never uses the network, so
   you can click **Cancel** safely.

> **Windows 10 or 11, 64-bit, 4 GB RAM** is the minimum. No admin rights are needed when the
> folder lives in `C:\TheAinak` or in your own user folder.

## 4. Where things live on Windows

| What | Where |
|---|---|
| Bills, stock, customers, eye tests | `%APPDATA%\TheAinak\theainak\theainak.db` (one file) |
| Every PDF the app prints (invoices, Rx slips, reports) | `Desktop\The Ainak\` (or Documents if there is no Desktop folder) |
| Backups you make from Setup | same `Desktop\The Ainak\` folder |
| Restore | Setup → Restore from a backup file → paste the full path, e.g. `C:\Users\Owner\Desktop\The Ainak\theainak-backup-2026-11-02T09-15-00.db` |

To see the database folder: press `Win + R`, type `%APPDATA%\TheAinak\theainak` and press Enter.

## 5. Using it on a laptop

Everything from the printed operations guide applies. The differences are only in the buttons:

| On the phone | On the laptop |
|---|---|
| Share / save PDF (share sheet: WhatsApp, Drive, print) | The PDF is placed in `Desktop\The Ainak` and that folder opens — attach it to WhatsApp Web / mail, or print it |
| Print | Same: open the PDF from that folder and press `Ctrl + P` |
| Backup database (share sheet) | Setup → Backup database → the copy is written to the same folder and the folder opens |
| Pinch / swipe | Mouse wheel scrolls; `Esc` closes a dialog; `Enter` in a form moves on |

**Billing on a laptop is faster with the keyboard:** in the Billing → NEW search box, type the SKU
or the first letters of the item, press `Enter` to add the item, then continue. The eye-test sheet,
GST bracket / no-GST choice, advance payment and the `SAVED` delivery queue all work exactly as on
the phone.

A good arrangement for a shop with both devices:

- **Windows laptop at the counter** for billing and printing on A4.
- **Android phone for the owner / HO** for purchases, transfers and reports while moving between
  branches.
- Move data between them with **Setup → Backup database** on one and **Restore** on the other
  (see section 6).

## 6. One shop, two devices — how the books stay honest

The app is fully offline, so **each device keeps its own database**. Nothing syncs by itself.

| Situation | What to do |
|---|---|
| Laptop is the only billing machine | Nothing — everything is on the laptop. Back up weekly. |
| Phone + laptop both used | Choose **one** machine as the master (usually the counter laptop). At the end of the day: Backup on the laptop → copy the `.db` file to the phone (WhatsApp to yourself / USB) → on the phone Setup → Restore → paste the path. The phone then shows the laptop's day. |
| Owner wants reports on the phone | Same restore, once a day or once a week. Reports are read-only, so restoring over the phone never damages the laptop's file. |
| New laptop, old laptop dies | Install the app, then Setup → Restore from the last backup file. Everything returns: bills, stock, customers, Rx, logins, shops. |

> **Never restore a backup onto the machine that is ahead of it** — it would put that machine back
> in time. Always restore from the newest file, and keep the weekly copies until the month is filed.

## 7. Everyday sequence on the laptop

1. Open **The Ainak** → sign in → pick the branch (the picker shows the six shops + Head Office).
2. **Home** shows today's sales, collected, outstanding, stock value and low-stock warnings.
3. **Billing → NEW** for a walk-in sale; **Billing → NEW** with *Advance received* for an order to
   deliver later; **Billing → SAVED** to deliver it.
4. Each saved bill's PDF goes to `Desktop\The Ainak`; print it, hand it over, file or WhatsApp it.
5. End of day: **Home** figures for the day → **Reports** → GST summary / sales register for the
   month if it is the month end.
6. Close the program. One backup: **Setup → Backup database**.

## 8. Things that are deliberately different on a laptop

- **No WhatsApp share button.** Windows has no share sheet in this build; the PDF is saved and the
  folder opens instead. Use WhatsApp Web or mail to send it.
- **No portrait lock.** The window is 1280 × 860 by default, minimum 1024 × 700, and remembers
  nothing else — resize it as you like. On a small 1366 × 768 laptop the app still fits.
- **Printing** goes through the normal Windows PDF/print dialog, so any printer installed on the
  laptop (A4 laser, thermal) works; set A4 for invoices and A5 for Rx slips if your printer asks.
- **The Android APK is unchanged** and can be installed on a tablet as well; the two builds share
  the same database format, so a backup file moves freely between phone, tablet and laptop.

## 9. If something goes wrong

| What you see | What to do |
|---|---|
| `theainak.exe` opens and closes at once | The whole `Release` folder must be copied, not only the exe. Re-copy the folder. |
| "Windows protected your PC" (blue box) | Click **More info → Run anyway**. The build is unsigned — signing certificates are a paid extra. |
| Antivirus quarantines the exe | Add `C:\TheAinak` to the antivirus exclusion list. |
| Build script says *Visual Studio not found* | Install Visual Studio 2022 with **Desktop development with C++** (section 2, step 2). |
| Build fails on `flutter pub get` | The PC is offline. Connect once; afterwards the build works offline. |
| Bills are missing after moving to a new laptop | You restored an older backup. Restore the newest `.db` file you have. |
| GSTIN missing on the invoice | Setup → Edit this shop's details → fill GSTIN → Save. Old bills keep their old data. |
| "Head Office does not bill customers" | The chosen shop is HO. Sign in again and pick a branch. |

## 10. Keeping the shop safe

- **Weekly:** Setup → Backup database, then copy that `.db` file to Google Drive or a pen drive.
- **Monthly:** after the GST return is filed, keep that month's backup in a folder named by month.
- **The laptop is the only copy.** A dead hard disk with no backup means the bills are gone — the
  backup is the insurance, and it is one button.

> The Ainak — Vision & Beyond · Optical Retail ERP v3.3.0 · Windows desktop build
