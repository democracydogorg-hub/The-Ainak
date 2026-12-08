#!/usr/bin/env bash
# Add a brand-new client in one command: service + volume + route.
#
#   ./new-client.sh client4 "Sharma Optics"
#
# Then open https://client4.digitalduniya.site/setup and create their owner login.
set -euo pipefail

CLIENT=${1:?usage: new-client.sh <subdomain> ["Client name"]}
NAME=${2:-$CLIENT}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SERVICE="ainak-$CLIENT"
VOL="${CLIENT}_data"
cd "$ROOT"

grep -q "^  $SERVICE:" docker-compose.yml && { echo "!! $SERVICE already exists"; exit 1; }

echo "==> 1/3  adding the service to docker-compose.yml"
python3 - "$SERVICE" "$CLIENT" "$VOL" "$NAME" <<'PY'
import sys
service, client, vol, name = sys.argv[1:5]
block = f"""
  # ── {name} ────────────────────────────────────────────────────────────────
  {service}:
    image: ainak-server:latest
    container_name: dd-{client}
    restart: unless-stopped
    environment:
      AINAK_DB: /data/theainak.db
      AINAK_PHOTOS: /data/invoices
      AINAK_ALLOW_BOOTSTRAP: "1"
    volumes:
      - {vol}:/data
    networks: [edge]
"""
p = "docker-compose.yml"
s = open(p).read()
marker = "\nnetworks:"
s = s.replace(marker, block + marker, 1)
s = s.replace("\nvolumes:\n", f"\nvolumes:\n  {vol}:\n", 1)
open(p, "w").write(s)
print("   compose updated")
PY

echo "==> 2/3  adding the route to Caddyfile"
python3 - "$CLIENT" "$NAME" <<'PY'
import sys
client, name = sys.argv[1:3]
block = f"""
# ── {name} ──
http://{client}.digitalduniya.site {{
	reverse_proxy ainak-{client}:8000
}}
"""
p = "Caddyfile"
s = open(p).read()
marker = "\n# ── catch-all"
s = s.replace(marker, block + marker, 1)
open(p, "w").write(s)
print("   route added")
PY

echo "==> 3/3  starting (DNS already answers: *.digitalduniya.site is a wildcard)"
docker compose up -d "$SERVICE"
docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile 2>/dev/null || true
sleep 3
echo
echo "client ready → https://$CLIENT.digitalduniya.site/setup"
echo "   (first visit creates their owner login; hand out staff logins from that page)"
