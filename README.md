# The Ainak — Optical Retail ERP (v3.4.0)

Offline billing, GST invoices, eye tests, stock and HO→branch transfers for the six-shop
network in Varanasi. Android + Windows, no server, no internet.

- **Logins** — see `AINAK-LOGINS.md` (owner / Head Office / accountant + one per branch)
- **Build the APK** — see `BUILD-APK.md`; the workflow in `.github/workflows/build-apk.yml`
  builds a signed APK on push or on demand
- **Project state & decisions** — see `HANDOVER.md`

Tests: `flutter test test/offline_test.dart test/access_test.dart`
