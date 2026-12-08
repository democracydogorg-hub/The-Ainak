#!/usr/bin/env bash
# Push The Ainak v3.4.0 to GitHub and (optionally) set the signing secrets.
# Run it yourself with your own token — nothing here phones home.
#
#   GITHUB_TOKEN=ghp_xxx ./go-live.sh
#
# Two optional variables:
#   KEYSTORE_FILE=/path/to/theainak.keystore   -> uploaded as the KEYSTORE_B64 secret
#   KEY_PASSWORD=theainak123                   -> uploaded as the KEY_PASSWORD secret
#
# Requires: git, curl, base64, python3 (for the secret encryption)

set -euo pipefail

OWNER=democracydogorg-hub
REPO=The-Ainak
PKG_DIR="$(cd "$(dirname "$0")" && pwd)/The-Ainak"

: "${GITHUB_TOKEN:?set GITHUB_TOKEN to a classic token with repo + workflow scopes}"
API="https://api.github.com"
AUTH=(-H "Authorization: Bearer $GITHUB_TOKEN" -H "Accept: application/vnd.github+json")

say() { printf '\n\033[1m%s\033[0m\n' "$*"; }

say "1/5  checking the token"
curl -sf "${AUTH[@]}" "$API/user" | python3 -c 'import sys,json; d=json.load(sys.stdin); print("  signed in as", d["login"])'
curl -sf "${AUTH[@]}" "$API/repos/$OWNER/$REPO" >/dev/null && echo "  repo $OWNER/$REPO found"

say "2/5  pushing the code"
cd "$PKG_DIR"
git init -q 2>/dev/null || true
git add -A
git -c user.email=build@theainak.in -c user.name="The Ainak" commit -q -m "The Ainak v3.4.0" || echo "  (nothing new to commit)"
git branch -M main
git remote remove origin 2>/dev/null || true
git remote add origin "https://x-access-token:$GITHUB_TOKEN@github.com/$OWNER/$REPO.git"
git push -q -f origin main
git remote set-url origin "https://github.com/$OWNER/$REPO.git"   # keep the token out of .git/config
echo "  pushed to https://github.com/$OWNER/$REPO"

# ---------------------------------------------------------------- secrets
# GitHub secrets are sealed with the repo public key (libsodium sealed box).
seal() {
  python3 - "$1" "$2" <<'PY'
import base64, sys
from nacl import public
value, key_b64 = sys.argv[1], sys.argv[2]
pk = public.PublicKey(base64.b64decode(key_b64))
sealed = public.SealedBox(pk).encrypt(value.encode())
print(base64.b64encode(sealed).decode())
PY
}

put_secret() {
  local name=$1 value=$2
  local key_b64 key_id enc
  key_b64=$(curl -sf "${AUTH[@]}" "$API/repos/$OWNER/$REPO/actions/secrets/public-key" | jq -r .key)
  key_id=$(curl -sf "${AUTH[@]}" "$API/repos/$OWNER/$REPO/actions/secrets/public-key" | jq -r .key_id)
  enc=$(seal "$value" "$key_b64")
  curl -sf -X PUT "${AUTH[@]}" \
    "$API/repos/$OWNER/$REPO/actions/secrets/$name" \
    -d "{\"encrypted_value\":\"$enc\",\"key_id\":\"$key_id\"}" >/dev/null \
    && echo "  secret $name set" \
    || echo "  !! could not set $name (a classic token usually cannot write secrets — add it in the web UI)"
}

say "3/5  signing secrets"
if [[ -n "${KEYSTORE_FILE:-}" && -f "${KEYSTORE_FILE:-}" ]]; then
  put_secret KEYSTORE_B64 "$(base64 -w0 "$KEYSTORE_FILE")"
  put_secret KEY_PASSWORD "${KEY_PASSWORD:-theainak123}"
else
  echo "  skipped (set KEYSTORE_FILE to sign the APK). The build will still run unsigned/debug."
fi

say "4/5  starting the build"
curl -sf -X POST "${AUTH[@]}" \
  -d '{"ref":"main"}' \
  "$API/repos/$OWNER/$REPO/actions/workflows/build-apk.yml/dispatches" \
  && echo "  workflow dispatched"

say "5/5  watch it here"
echo "  https://github.com/$OWNER/$REPO/actions"
echo "  The signed APK appears under Artifacts as The-Ainak-v3.4.0-universal."
