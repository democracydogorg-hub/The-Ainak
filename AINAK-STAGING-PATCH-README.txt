The Ainak staging patch bundle — centered Rx table correction

Target only: branch cloudflare-staging; Worker the-ainak-cloudflare-staging; D1 the-ainak-staging; assets /pwa.

This update fixes the generated PDF eye-test layout. The previous generated invoice compressed multiple Rx parameters into combined text lines. The corrected output uses a centered bordered Rx table with Parameter, Right Eye (OD), and Left Eye (OS) columns and separate rows for SPH, CYL, AXIS, Near/Add, and vision values. PD, lens selection, and notes remain distinct. This release also changes Near/Add controls to positive-only +1.00 through +3.50 in 0.25 steps (with matching Worker validation), provides a searchable scrollable stock-transfer SKU list, and improves mobile responsiveness: Rx defaults at SPH/CYL 0.00, AXIS 90°, ADD +1.00 with mouse-wheel/keyboard stepping (mobile uses the native picker); explicit tab switching; guarded bill-save/PDF busy states; network request timeouts; bounded catalogue/stock/queue rendering; actionable PDF asset errors; and a PWA cache bump. It contains no customer records or credentials. See BUGFIX-AND-UX-AUDIT-REPORT.md for confirmed fixes, remaining risks, and synthetic staging acceptance steps.

Staging re-deploy:
1) Upload this archive itself, named exactly ainak-cloudflare-staging-patch.zip, to the repository root on cloudflare-staging and commit the upload.
2) Confirm the staging environment uses only the existing the-ainak-staging D1 and its protected Cloudflare secrets.
3) Run Actions > Apply and deploy Ainak staging bundle on cloudflare-staging with confirmation APPLY-AND-DEPLOY-STAGING.
4) Review all workflow steps; stop on any failure. Migration application is pending-only and should report no-op/already applied if 0006 is recorded.
5) Open https://test.theainak.in in a fresh browser context and create a new synthetic invoice with synthetic eye-test values. Compare generated PDF's centered OD/OS table against the supplied layout. Do not reuse/upload invoices that contain real customer information.

This workflow targets staging only. Production, theainak.in, app.theainak.in, and any production database are not changed.
