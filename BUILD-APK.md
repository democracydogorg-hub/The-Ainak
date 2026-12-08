# Build the APK — three ways, in order of speed

The app code is finished (v3.4.0, committed `ea5a6e7` + `8162470`). Only the Android build
step is left. **It cannot be built inside the Arena sandbox** — that machine has 2 GB RAM and
no swap, and Gradle is killed by the kernel (`dmesg`: *Out of memory: Killed process … java*).
This takes ~8 minutes on any normal laptop or in GitHub's free cloud.

---

## Way 1 — GitHub Actions (no laptop setup, ~10 min) ← recommended today

Builds the **signed** APK in the cloud and hands you a download link. Nothing to install.

1. Create a repo (private is fine) and push this `flutter-ainak` folder + the
   `.github/workflows/build-apk.yml` file that is already in the project.
2. Turn the keystore into text (on your Windows PC, in the folder that holds
   `theainak.keystore`):

   ```bat
   certutil -encode -f theainak.keystore keystore.b64
   ```

   Open `keystore.b64`, delete the `-----BEGIN/END CERTIFICATE-----` lines, keep one long line.
3. In GitHub: **Settings → Secrets and variables → Actions → New repository secret**
   - `KEYSTORE_B64` = that long line
   - `KEY_PASSWORD` = the keystore password (default in the project is `theainak123`)
4. **Actions → Build Ainak APK → Run workflow.** In ~10 minutes open the run and download
   the artefact `The-Ainak-v3.4.0-universal.apk`.
5. Upload it to Drive with the same name and share the link with the shops.

That APK is signed with your key and **installs straight over v3.3.0** — bills, stock and
logins are kept.

---

## Way 2 — Your own Windows laptop (~15 min, one time)

1. Install Flutter for Windows (`https://docs.flutter.dev/get-started/install/windows`) and
   run `flutter doctor` until the Android toolchain line is a green tick.
2. Put `theainak.keystore` in the project root (the folder that contains `pubspec.yaml`).
3. In a Command Prompt **inside that folder**:

   ```bat
   flutter pub get
   flutter build apk --release --target-platform android-arm,android-arm64,android-x64
   ```

4. The file appears at `build\app\outputs\flutter-apk\app-release.apk`.
   Rename it **`The-Ainak-v3.4.0-universal.apk`** and upload to Drive.

The build is already set to `versionCode 35`, `versionName 3.4.0`, and it signs with
`theainak.keystore` automatically when that file is present.

---

## Way 3 — Deliver *something working today*, right now (5 minutes)

If no build machine is available before the shops open, ship what already exists and set the
logins by hand. **This works today** with the v3.3.0 APK already on Drive:

| Step | Where |
|---|---|
| 1. Install **The-Ainak-v3.3.0-universal.apk** (already on Drive) | phone |
| 2. First launch → **create the owner login** (`owner@theainak.in`, password of your choice) | app |
| 3. **Setup → Add a login** for each staff member: role `manager` / `billing`, home shop = their branch | app |
| 4. **Setup → Add a login** for Head Office (role `manager`, shop `HEAD OFFICE`) and for the accountant (role `accountant`) | app |
| 5. Give each branch only its own login | — |

**What you give up by staying on v3.3.0** (fixed in v3.4.0): a branch login can still open
other shops' stock/report screens, and it can switch between branches. Billing, stock,
transfers, GST and PDFs all work normally. If the shops only need to *work* today, this is
acceptable for a day or two; install v3.4.0 over it as soon as it is built (same signing key,
data is kept).

---

## After the build — tell the shops

- Password on a fresh install for all logins: **`Ainak@2026`** — change it in
  **Setup → Change my password**.
- Give each counter its own slip from **`AINAK-LOGINS.md`**.
- Owner should tap **Setup → Hide the login list on sign-in** once every password is changed.

---

## If the build fails

| Message | Meaning |
|---|---|
| `Gradle build daemon disappeared` | Not enough RAM on that machine — use Way 1 (cloud) |
| `Keystore file not found` | `theainak.keystore` must sit in the project root, beside `pubspec.yaml` |
| `Package appears to be invalid` on the phone | The APK was debug-signed (built without the keystore) — rebuild with the keystore, or uninstall v3.3.0 first (loses data — back up first) |
| Wrong password / `App not installed` | A different signing key was used. Back up, uninstall, install fresh |
