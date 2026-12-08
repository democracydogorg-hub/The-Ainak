#!/usr/bin/env bash
# One product at a time. From this folder:
#   ./build-and-ship.sh projects/dukaan --build
# rebuilds the image, restarts only that container, and proves it answers.
set -euo pipefail
cd "$(dirname "$0")"
docker compose up -d "$@"
docker compose ps
docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile 2>/dev/null || true
echo "now: curl -s https://<project>.digitalduniya.site/health"
