# Push The Ainak to GitHub in 3 commands (Windows)

Your repo **https://github.com/democracydogorg-hub/The-Ainak** is empty (only a README).
Everything below is ready — no coding, no Sandbox build.

## 0. What you need on the PC

- **Git for Windows** → `https://git-scm.com/download/win` (next-next-finish)
- The file **`The-Ainak-v3.4.0-github.zip`** (1.5 MB) — download it from this workspace
- Your **`theainak.keystore`** file (the one used for v3.3.0). …If you cannot find it, skip
  step 3: the build still runs and gives a working *debug* APK (the phones must uninstall
  v3.3.0 once — back up first).

## 1. Unzip and open a Command Prompt there

Right-click the zip → **Extract All** → open the extracted folder `The-Ainak`.
In the address bar type `cmd` and press Enter. A black window opens **in that folder**.

Check you are in the right place — this must list `pubspec.yaml`:

```bat
dir
```

## 2. Push the code

```bat
git init
git add .
git commit -m "The Ainak v3.4.0"
git branch -M main
git remote add origin https://github.com/democracydogorg-hub/The-Ainak.git
git push -u origin main --force
```

When it asks for a password, paste a **Personal Access Token** (not your GitHub password):
GitHub → your picture → **Settings → Developer settings → Personal access tokens →
Tokens (classic) → Generate new token** → tick **repo** → copy the token → paste it.

## 3. Give the build the signing key

**A. Make the key into one line.** In the folder that holds `theainak.keystore`:

```bat
certutil -encode -f theainak.keystore keystore.b64
notepad keystore.b64
```

Delete the first line (`-----BEGIN CERTIFICATE-----`) and the last line
(`-----END CERTIFICATE-----`). What is left is one long line — select it all, Copy.

**B. Add two secrets** in GitHub → your repo → **Settings → Secrets and variables → Actions
→ New repository secret**:

| Name | Value |
|---|---|
| `KEYSTORE_B64` | the long line you copied |
| `KEY_PASSWORD` | the keystore password (the old default was `theainak123`) |

## 4. Build the APK

GitHub → your repo → **Actions** tab → **Build Ainak APK** (left side) →
**Run workflow** → green **Run workflow** button.

- Takes about **8–10 minutes**.
- It runs the billing/GST/access tests first, then builds and signs the APK.
- When it is green, open the run → scroll to **Artifacts** → download
  **The-Ainak-v3.4.0-universal** → inside is `The-Ainak-v3.4.0-universal.apk`.
- Upload that file to Google Drive and share the link with the shops.

## 5. Install on the phones

1. Copy the APK to the phone (Drive link → download arrow).
2. Tap it → **Install** → *Play Protect* → **More details → Install anyway**.
3. It installs **over v3.3.0** — bills, stock and logins are kept (same signing key).
4. Open the app: the logins are already there —
   **`owner@theainak.in` / `ho@theainak.in` / `accounts@theainak.in` / `nar@theainak.in` /
   `ash@…` / `chh@…` / `jam@…` / `sig@…`**, password **`Ainak@2026`**.
5. **Change the passwords** (owner: Setup → Change my password; staff: Setup → Reset a staff
   password), then **Setup → Hide the login list on sign-in**.
6. Hand each counter its slip from **`AINAK-LOGINS.md`**.

---

## If something goes wrong

| What you see | What to do |
|---|---|
| `Repository not found` on push | The token has no **repo** scope, or the URL has a typo |
| Actions run is red at *Dependencies* | Re-run it once; if it repeats, open the log — send it to me |
| Artifact is a **debug** APK (`app-debug.apk`) | `KEYSTORE_B64` was missing — add the secret and re-run |
| Phone says **App not installed** | The APK was signed with a different key. Back up (Setup → Backup database), uninstall, install fresh, restore |
| Phone says **Package appears to be invalid** | The download was incomplete — check the size and re-download |

## If you want me to do it for you

I cannot push to GitHub from this chat (the GitHub app is not connected to this conversation),
and I cannot build the APK here — the sandbox has 2 GB RAM and Gradle is killed every time.
Once the repo has the code, the **Actions** build does the work in the cloud, which is why this
route is the fastest way to a signed APK today.
