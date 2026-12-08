#!/usr/bin/env bash
# Move ONE client out of a server, safely, while they keep billing.
#
#   ./export-client.sh client1            -> ./exports/client1-2026-12-08.tar.gz
#
# Produces a single file containing that client's database (copied with
# SQLite's online-backup API, so it is consistent even while bills are being
# written), their invoice photos, and a small manifest telling you exactly how
# to bring them back on another machine.
set -euo pipefail

CLIENT=${1:?usage: export-client.sh <client>   e.g. export-client.sh client1}
SERVICE=${SERVICE:-ainak-$CLIENT}
CONTAINER=${CONTAINER:-dd-$CLIENT}
STAMP=$(date +%F)
OUT=${OUT:-$(pwd)/exports}
mkdir -p "$OUT"

docker inspect "$CONTAINER" >/dev/null 2>&1 \
  || { echo "!! no container named $CONTAINER — is the client service running?"; exit 1; }

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/data"

echo "==> 1/4  copying the database with SQLite's online backup API"
docker exec "$CONTAINER" python3 - <<PY
import sqlite3, os
src = os.environ.get("AINAK_DB", "/data/theainak.db")
print("source:", src)
a = sqlite3.connect(src)
b = sqlite3.connect("/data/export-snapshot.db")
a.backup(b)
b.close(); a.close()
print("snapshot written")
PY
docker cp "$CONTAINER:/data/export-snapshot.db" "$WORK/data/theainak.db"
docker exec "$CONTAINER" rm -f /data/export-snapshot.db

echo "==> 2/4  copying invoice photos (this is the slow part)"
docker cp "$CONTAINER:/data/invoices/." "$WORK/data/invoices/" 2>/dev/null || echo "    (no photos)"

echo "==> 3/4  writing the manifest"
BILLS=$(python3 - "$WORK/data/theainak.db" <<'PY'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
for t in ("sales", "products", "shops", "users"):
    try:
        print(f"{t}={c.execute(f'select count(*) from {t}').fetchone()[0]}", end=" ")
    except Exception:
        pass
print()
PY
)
cat > "$WORK/manifest.txt" <<MANIFEST
client:      $CLIENT
service:     $SERVICE
container:   $CONTAINER
exported:    $(date -Iseconds)
host:        $(hostname)
counts:      $BILLS

TO RESTORE ON ANOTHER MACHINE
  1. copy the tar to the new server
  2. cd /opt/platform && ./scripts/import-client.sh $CLIENT $OUT/$CLIENT-$STAMP.tar.gz
  3. point $CLIENT.digitalduniya.site at the new tunnel (or just move the box)
  4. open https://$CLIENT.digitalduniya.site/health and check the bill count matches
MANIFEST

echo "==> 4/4  packing"
tar czf "$OUT/$CLIENT-$STAMP.tar.gz" -C "$WORK" data manifest.txt
ls -lh "$OUT/$CLIENT-$STAMP.tar.gz"
echo
echo "done. This one file is the whole client: database + photos + instructions."
echo "Copy it somewhere else too:  rclone copy $OUT/$CLIENT-$STAMP.tar.gz gdrive:ainak-clients"
