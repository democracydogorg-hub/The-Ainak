#!/usr/bin/env bash
# Build and publish theainak.in to the platform server.
#   ./deploy.sh              -> build, then rsync to $AINAK_HOST:/srv/theainak
#   ./deploy.sh --local      -> build only
set -euo pipefail
cd "$(dirname "$0")"

echo "==> building"
python3 build_site.py

if [ "${1:-}" = "--local" ]; then
  echo "built only. open src/index.html or run: python3 build_site.py --serve"
  exit 0
fi

: "${AINAK_HOST:?set AINAK_HOST=user@server (or use --local)}"
DEST="${AINAK_DEST:-/srv/theainak}"

echo "==> uploading to $AINAK_HOST:$DEST"
ssh "$AINAK_HOST" "sudo mkdir -p $DEST && sudo chown \$USER $DEST"
rsync -av --delete --exclude '.DS_Store' src/ "$AINAK_HOST:$DEST/"

echo "==> reloading the web server"
ssh "$AINAK_HOST" "cd /opt/platform && docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile" || \
  echo "   (caddy reload failed — check the container name, the files are already uploaded)"

echo "==> checking https://theainak.in"
curl -s -o /dev/null -w "  %{http_code} in %{time_total}s\n" https://theainak.in/ || true
