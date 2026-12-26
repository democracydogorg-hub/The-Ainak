AINAK STAGING CLIENT-TEST BUNDLE — NOT PRODUCTION

This package overlays the latest deployable PWA into the existing pwa/ asset folder and includes additive migrations 0002-0004 plus a separate staging-only Wrangler config/workflow. This keeps one deployed PWA path; files are only applied on the cloudflare-staging branch. It contains no credentials or secrets. The existing production wrangler.toml is not included and must remain unchanged. The workflow checks for Worker name the-ainak-cloudflare-staging and targets the staging D1 variable only; never deploy this patch to main or production.

Authentication compatibility: PBKDF2-SHA256 uses 100000 iterations, the Cloudflare Workers WebCrypto maximum. The prior 210000 setting caused /auth/bootstrap to fail before writing a user.

Migration 0003 creates three clearly synthetic DEMO ONLY products, with 20 units per demo SKU at every active branch. Migration 0004 provides branch-manager return requests and owner-reviewed HO receipt/disposition (saleable, quarantine, write-off). Branch-returned quantities are removed from branch-available stock while in transit; unaccepted quantities are restored to the branch. Quarantine is never included in sellable stock.

DEMO-RESET-STAGING.sql is destructive: it clears staging operational/test records, return/quarantine records, and DEMO-* catalogue/stock while retaining branch rows and owner logins. Use only on the isolated staging D1 before any real data is imported. It is not a production cleanup script.

Local Wrangler/D1 end-to-end checks passed for owner/manager/billing account management, branch MRP visibility with cost privacy, role-restricted purchases/P&L, and GST/no-GST branch bill totals. The repeatable local suite is tests/e2e_local_acceptance.py. This does not validate a remote staging deployment or client devices.

ZIP-based GitHub Actions workflow: first upload .github/workflows/deploy-cloudflare-staging.yml to the cloudflare-staging branch. Upload this complete ZIP to that branch's repository root as ainak-cloudflare-staging-patch.zip. In GitHub Settings > Environments > staging, add secrets CLOUDFLARE_API_TOKEN, CLOUDFLARE_ACCOUNT_ID, BOOTSTRAP_SECRET and variable D1_DATABASE_ID. Never paste any secret into chat. Then run Actions > Apply and deploy Ainak staging bundle on the cloudflare-staging branch and type APPLY-AND-DEPLOY-STAGING. The workflow unpacks and commits the source to that branch, applies staging D1 migrations, deploys the separate staging Worker/PWA, then installs the bootstrap secret on that first deployment. It refuses to run from any branch other than cloudflare-staging.

Client handover is conditional. Test role restrictions, purchases/transfers, branch returns, billing, offline/reconnect, returns/delivery, reports, audit and backups in staging. Do not claim full feature parity or production readiness until each acceptance test passes.
