# The Ainak — Staging client test handover

**Purpose:** controlled client acceptance testing on the isolated staging environment. This is not a production launch or a claim of full feature parity.

## Environment

- **Client staging app:** https://test.theainak.in
- **Worker fallback URL:** https://the-ainak-cloudflare-staging.democracydog-org.workers.dev/
- **Git branch:** `cloudflare-staging`
- **Worker:** `the-ainak-cloudflare-staging`
- **D1:** `the-ainak-staging`
- **Production site/Worker:** do not change or use for this test. `theainak.in` is not the staging app.
- **Production D1:** not present in the Cloudflare account list reviewed so far. A separate production database may be set up later when funded and approved.

## Current state

- GitHub Actions staging run **#15 succeeded**, including staging migration/deploy/secret steps.
- The deployed app has cache version v6, central invoice-contact API routing, and the Rx PDF footer-scope fix.
- A user confirmed the PDF opened after reopening the staging app. The GST invoice visual breakdown, central/branch footer contents, and the full client-device acceptance checklist are **not yet verified**.
- Local synthetic-data acceptance tests pass for assigned manager/billing logins, branch isolation, MRP/cost privacy, HO P&L restrictions, HO purchase/transfer, branch returns and owner disposition, contact permissions, backup export, GST/no-GST totals, and staff lifecycle. Local tests do not replace client testing on the staging URL.
- One annotation warning appears on the successful Actions run. All deployment steps succeeded; review the warning if it affects testing.

## Before inviting testers — owner checklist

- [ ] Create temporary client-test accounts with unique login IDs. Assign each billing/manager login to exactly one test branch. Share credentials privately, never in this document or in chat.
- [ ] Use only fictional customer names, phone numbers, prescriptions, suppliers, and invoices during testing.
- [ ] Check whether the test invoice created during phone troubleshooting reached the staging D1 or remains in the phone's offline queue. It contained identifiable customer/prescription details. Do not share those records or the same phone profile with testers. If synced, remove/reset those staging test records before client use; first verify no other records need retention.
- [ ] If doing the staging reset, use **only** `DEMO-RESET-STAGING.sql` on the isolated staging D1 and confirm the target is `the-ainak-staging`. This reset is destructive to staging operational/test data and audit history; it preserves the six branch rows and owner login. Never use it on production.
- [ ] For a tester's clean device, use a separate browser profile or device. Do not clear the existing user's browser storage until pending offline bills have been checked and safely resolved.
- [ ] Keep `theainak.in`, `the-ainak-cloudflare`, and any production database untouched.

## Client scenarios

### 1. Login and branch privacy
- Sign in with the test billing account assigned to Branch A. Confirm its branch is selected and it cannot view Branch B stock/sales or HO P&L.
- Sign in separately with the Branch B test account. Confirm Branch B data only.
- Sign in with the owner/HO test account and confirm HO-only screens are available.
- Do not use a single branch login to switch between branches.

### 2. Branch billing, GST and non-GST
- Create a synthetic GST bill and a separate synthetic non-GST bill.
- Confirm non-GST PDF says **NON-GST BILL** and hides GST column/rate/tax and branch GSTIN.
- Confirm GST PDF shows the applicable GST rate/amount and branch GSTIN.
- Reconcile subtotal/tax, discount, grand total, paid, and balance due against the bill screen.
- Confirm The Ainak branding, billed-to/payment band, item details, amount in words/declaration, readable eye-test/Rx area, and footer at the page bottom.
- Confirm branch name/address/phone and HO-managed customer-care number, support email, and website `https://theainak.in` appear in the footer. Check central contacts after the owner saves them in Settings.
- Test print/PDF, customer call action, and WhatsApp share using a synthetic phone number.
- If any PDF fails, note the invoice mode, whether Rx fields were populated, browser/PWA route, and exact error. Do not send a PDF or screenshot with real customer data.

### 3. HO inventory and returns
- At HO, receive a synthetic purchase, then transfer stock to a test branch.
- Confirm branch stock changes and branch staff see consumer MRP but not HO purchase cost.
- As a branch manager, request a return for selected stock and confirm requested quantities become unavailable while in transit.
- As owner at HO, review each line, accept a quantity, and select saleable/quarantine/write-off disposition.
- Confirm accepted saleable units enter HO sellable stock, quarantine/write-off do not, and unaccepted remainder returns to the branch.
- Attempt branch-to-branch transfer; it must be denied.

### 4. Operations and recovery
- Test offline bill saving and reconnect sync with a synthetic bill; confirm no duplicate bill or stock decrement.
- Test sales history, permitted returns, payment collection/delivery, reports, audit, and owner backup export according to role.
- Test on the actual Android PWA and in Chrome. Confirm the app is online before creating the test bill.

## Issue report template

For each issue, record: test date/time; browser/PWA and phone model; role and synthetic branch code; scenario; expected result; actual result/error; and whether online/offline. Redact customer names, phone numbers, prescriptions, access tokens, passwords, and database IDs from screenshots.

## Boundaries

- Client testers must use staging credentials and synthetic data only. No live sales, customer records, or production passwords.
- `test.theainak.in` is the staging hostname attached to `the-ainak-cloudflare-staging`, verified against `the-ainak-staging`.
- Do not point `app.theainak.in` to staging. The public app subdomain is a later production task with a separate D1/production configuration after funding and approval.
- The Cloudflare nameserver switch removed the unparsable GoDaddy root `@ A Parked` record from the imported zone; verify/restore the correct root hosting record separately before relying on `theainak.in`. Do not guess the target.
- Deployment success does not prove legal GST invoice compliance, complete parity, or production readiness. Collect issues and sign-off before planning production.
