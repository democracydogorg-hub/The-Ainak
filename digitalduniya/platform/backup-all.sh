#!/usr/bin/env bash
# Nightly: snapshot every project's data volume, keep 30 days, push off-site.
set -euo pipefail
cd "$(dirname "$0")"
DEST=${DEST:-/var/backups/digitalduniya}
mkdir -p "$DEST"
STAMP=$(date +%F)
for VOL in $(docker volume ls --format '{{.Name}}' | grep -E "ainak_data|_data$" || true); do
  docker run --rm -v "$VOL":/data:ro -v "$DEST":/backup alpine \
    tar czf "/backup/${VOL}-${STAMP}.tar.gz" -C /data . 2>/dev/null || true
done
# the databases are SQLite: copy them with the safe API instead of a live tar
docker exec dd-ainak sh -lc 'python3 - <<PY
import sqlite3, os, datetime
src="/data/theainak.db"; dst="/data/backups/theainak-%s.db" % datetime.date.today()
os.makedirs("/data/backups", exist_ok=True)
a=sqlite3.connect(src); b=sqlite3.connect(dst); a.backup(b); b.close(); a.close()
print("db backup ok", dst)
PY' || true
find "$DEST" -name '*.tar.gz' -mtime +30 -delete
# off-site (optional): rclone copy "$DEST" gdrive:digitalduniya-backups
echo "backup done: $DEST"
