# The Ainak — Client staging test handover (draft; not yet ready to hand to client)

## Scope and status
- Purpose: isolated client acceptance testing only.
- Production Worker `the-ainak-cloudflare` and `theainak.in` must remain untouched.
- Branch: `cloudflare-staging`; staging Worker: `the-ainak-cloudflare-staging`; staging D1: `the-ainak-staging`.
- Owner account creation and sign-in are verified. A prior 500 was traced to PBKDF2 requesting 210,000 iterations; staging bundle corrected it to 100,000, Cloudflare Workers' WebCrypto maximum.
- Current staging has demo products/stock seeded and deployed. The new HO no-billing enforcement and branch-to-HO return-request/owner-receipt workflow are implemented locally but **not yet deployed/tested**.
- Do not present this draft as proof of full feature parity or production readiness.

## Roles and stock workflow requested by user
- Retail branches generate customer bills; HO must not sell or generate customer bills.
- HO records supplier purchases, creates central products, and sends stock to branches.
- Branch manager only submits selected return lines to HO; submitted quantities leave branch-available stock while in transit.
- Owner reviews each line at HO, accepts a quantity, and chooses disposition: saleable stock, quarantine (not sellable), or write-off. Unaccepted quantity is restored to the source branch.

## Billing, pricing, and reporting rules (added; local changes un-deployed)
- Branch billing has two explicit tax modes: with GST (GST charged and included in tax totals) and without GST (no GST charged). Confirm branch invoices show the chosen mode and GST breakdown correctly.
- HO-owned product MRP remains visible in branch stock/catalogue after HO transfer; branch users must never receive or see purchase cost.
- Enforce purchase-cost privacy in both `/stock` and `/products` API responses, not just by hiding UI fields.
- Profit & loss reporting is restricted to owner / Head Office roles; branch users must be denied by both UI and API.
- Isolated local Wrangler/D1 end-to-end checks now pass for owner-created branch manager/billing accounts; manager login; branch stock exposing MRP but not `cost_paise`; branch denial for purchase records and P&L; owner P&L access; GST/no-GST bill totals; owner modify and password reset; session revocation after edits/resets; and disabled-user login denial. Test script: `cloudflare/tests/e2e_local_acceptance.py`.
- These checks use local synthetic D1 only. Staging has not been deployed or tested for these latest changes; client-device acceptance remains required.

## Synthetic staging data
- Three SKUs prefixed `DEMO-`: classic optical frame, everyday sunglasses, single-vision lens pair.
- 20 units of each SKU at each of the six staging branches.
- No demo customers/suppliers/bills are preloaded.
- `DEMO-RESET-STAGING.sql` is destructive: it clears staging operational/test records, return/quarantine records, audit history, and `DEMO-*` products/stock, preserving the six branch rows and owner login. It is only for isolated staging before real data is entered. Never run against production.

## Tests verified so far
- GitHub Actions staging deploy/migrations passed; first-owner setup and owner login succeeded.
- Demo migration seed and reset SQL passed a local SQLite fixture test.
- PBKDF2 100,000 iteration path passes local syntax/crypto checks; real staging login succeeded after this fix.
- The local implementation of HO sales guard and return endpoints still needs integration/end-to-end testing and staging deployment.

## Client acceptance test blockers
- Deploy and verify HO cannot bill (UI and API), retail branch billing works, and sales sync respects stock.
- Create a temporary branch manager test login; verify branch return request, stock held in transit, HO owner review/disposition, accepted saleable stock at HO, quarantine not sellable, rejected remainder restored to branch.
- Then test supplier purchase, HO-to-branch transfer, billing/returns/delivery, reports, audit, backup/export, offline queue and reconnect sync.
- After testing, run the staging-only reset before any real dataset entry and re-check the empty/demo-free counts.
- Keep owner credentials safe. No self-service email/password reset is currently verified. Do not share passwords/secrets in chat.
