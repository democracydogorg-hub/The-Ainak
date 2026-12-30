The Ainak staging patch bundle

Target only: branch cloudflare-staging; Worker the-ainak-cloudflare-staging; D1 the-ainak-staging; assets /pwa from the existing PWA files.

This bundle contains the updated staging PWA and Worker sources, additive migration 0006, and the staging deployment workflow. It does not include production configs, production D1 identifiers, customer data, or credentials.

Deployment procedure:
1) In GitHub, open the Ainak repository and select branch cloudflare-staging.
2) Upload this archive's contents? No. Upload the ZIP itself named exactly ainak-cloudflare-staging-patch.zip to the repository root (Add file > Upload files) and commit that ZIP to cloudflare-staging.
3) Before running Actions, check repository Settings > Environments > staging. Verify vars.D1_DATABASE_ID identifies only the existing staging D1 the-ainak-staging. Verify secrets CLOUDFLARE_API_TOKEN, CLOUDFLARE_ACCOUNT_ID and BOOTSTRAP_SECRET are present and scoped to staging. Never paste secrets into chat or source.
4) Actions > Apply and deploy Ainak staging bundle > Run workflow. Select cloudflare-staging, enter APPLY-AND-DEPLOY-STAGING, then run.
5) Wait for all steps. The workflow safely extracts the bundle, commits the source to cloudflare-staging, checks source and staging target, applies pending migrations to the staging D1, deploys the staging Worker/PWA, and reapplies the staging-only bootstrap secret.
6) If any check fails, stop. Do not run migrations/deploy by hand, do not reset staging, and do not retry a failed migration until the D1 migration status and backups are checked.
7) After a successful run, use https://test.theainak.in in a fresh/private browser context. Test synthetic customer information only. Verify /health and /version via the deployed Worker API, sign-in with an existing staging owner account, branch permissions, GST/no-GST invoice PDF, prescription OD/OS + PD/lens centered layout, PDF download, WhatsApp template and share fallback, branch archive/restore, and existing billing/history. Do not use first-time setup on a populated D1.

No production domain, production D1, theainak.in apex, or app.theainak.in routing is changed by this workflow. Do not use real customer information in staging acceptance.
