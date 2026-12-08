#!/usr/bin/env bash
# Put an exported client onto a machine.
#
#   ./import-client.sh client1 ./exports/client1-2026-12-08.tar.gz
#
# Creates the volume, unpacks the database and photos into it, then starts the
# service if docker-compose defines it (see the template in this folder).
set -euo pipefail

CLIENT=${1:?usage: import-client.sh <client> <export.tar.gz>}
ARCHIVE=${2:?usage: import-client.sh <client> <export.tar.gz>}
SERVICE=${SERVICE:-ainak-$CLIENT}
VOL=${VOL:-${CLIENT}_data}

[ -f "$ARCHIVE" ] || { echo "!! $ARCHIVE not found"; exit 1; }
tar tzf "$ARCHIVE" >/dev/null || { echo "!! $ARCHIVE is not a valid tar.gz"; exit 1; }

echo "==> 1/3  creating volume $VOL"
docker volume create "$VOL" >/dev/null

echo "==> 2/3  unpacking"
docker run --rm -v "$VOL":/data -v "$(cd "$(dirname "$ARCHIVE")" && pwd)":/in:ro alpine \
  sh -c "cd /data && tar xzf /in/$(basename "$ARCHIVE") --strip-components=1"

echo "==> 3/3  starting $SERVICE"
if docker compose config --services 2>/dev/null | grep -qx "$SERVICE"; then
  docker compose up -d "$SERVICE"
  docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile 2>/dev/null || true
  sleep 3
  echo
  echo "check:  curl -s https://$CLIENT.digitalduniya.site/health"
else
  echo "   !! '$SERVICE' is not in docker-compose.yml yet."
  echo "      Add this service, then re-run:"
  cat <<TEMPLATE

  $SERVICE:
    image: ainak-server:latest        # or build: /opt/ainak/server
    container_name: dd-$CLIENT
    restart: unless-stopped
    environment:
      AINAK_DB: /data/theainak.db
      AINAK_PHOTOS: /data/invoices
      AINAK_ALLOW_BOOTSTRAP: "0"      # 1 only for a brand-new client
    volumes:
      - $VOL:/data
    networks: [edge]
TEMPLATE
fi
