#!/usr/bin/env bash
# Nightly backup of the live database (safe while the server is running: it uses
# SQLite's own backup command, not a file copy).
set -euo pipefail
DB="${AINAK_DB:-/var/lib/ainak/theainak.db}"
OUT="${AINAK_BACKUP_DIR:-/var/lib/ainak/backups}"
KEEP_DAYS="${KEEP_DAYS:-30}"
mkdir -p "$OUT"
STAMP=$(date +%Y%m%d-%H%M)
python3 - "$DB" "$OUT/theainak-$STAMP.db" <<'PY'
import sqlite3, sys
src, dst = sys.argv[1], sys.argv[2]
s = sqlite3.connect(src); d = sqlite3.connect(dst)
with d: s.backup(d)
d.close(); s.close()
print("backup written:", dst)
PY
cp -r "${AINAK_PHOTOS:-/var/lib/ainak/invoices}" "$OUT/photos-$STAMP" 2>/dev/null || true
find "$OUT" -name 'theainak-*' -mtime +"$KEEP_DAYS" -delete
find "$OUT" -name 'photos-*' -mtime +"$KEEP_DAYS" -type d -exec rm -rf {} + 2>/dev/null || true
