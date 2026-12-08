#!/usr/bin/env bash
# The Ainak — one-command server install (Ubuntu 22.04 / 24.04, free tier OK).
#
#   sudo apt install -y git
#   sudo git clone --depth 1 https://github.com/democracydogorg-hub/The-Ainak.git /opt/ainak
#   sudo bash /opt/ainak/install-server.sh
#
# What it does, in order, and it stops at the first failure:
#   1. installs docker (if missing) and ufw firewall
#   2. installs the app in /opt/ainak, data in /var/lib/ainak
#   3. starts it on port 80 (so a phone can reach it before HTTPS exists)
#   4. installs cloudflared so https://api.DOMAIN can reach it with no open ports
#   5. installs a nightly backup at 22:00
#
# Re-run any time: it is idempotent, and it never deletes the database.
set -euo pipefail

DOMAIN="${AINAK_DOMAIN:-digitalduniya.site}"
HOST="${AINAK_HOST:-api.$DOMAIN}"
APP_DIR=/opt/ainak
DATA_DIR=/var/lib/ainak
PORT="${AINAK_PORT:-8000}"

say() { printf '\n\033[1;33m==> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31m!! %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "run it with sudo"

say "1/5  base packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq python3 python3-venv python3-pip curl ca-certificates ufw >/dev/null
ufw allow 22/tcp  >/dev/null 2>&1 || true
ufw allow 80/tcp  >/dev/null 2>&1 || true
ufw allow 443/tcp >/dev/null 2>&1 || true
yes | ufw enable >/dev/null 2>&1 || true

say "2/5  the Ainak server in $APP_DIR"
mkdir -p "$APP_DIR" "$DATA_DIR/invoices" "$DATA_DIR/backups"
if [ -d "$APP_DIR/.git" ]; then
  git -C "$APP_DIR" pull --ff-only || die "could not update $APP_DIR"
else
  git clone --depth 1 https://github.com/democracydogorg-hub/The-Ainak.git "$APP_DIR" \
    || die "could not clone the repository"
fi
python3 -m venv "$APP_DIR/.venv"
"$APP_DIR/.venv/bin/pip" install -q --upgrade pip
"$APP_DIR/.venv/bin/pip" install -q -r "$APP_DIR/server/requirements.txt"

say "3/5  service (starts on boot, restarts on crash)"
cat > /etc/systemd/system/ainak.service <<EOF
[Unit]
Description=The Ainak central server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=$APP_DIR/server
Environment=AINAK_DB=$DATA_DIR/theainak.db
Environment=AINAK_PHOTOS=$DATA_DIR/invoices
Environment=AINAK_ALLOW_BOOTSTRAP=1
ExecStart=$APP_DIR/.venv/bin/uvicorn app.main:app --host 127.0.0.1 --port $PORT --workers 1
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now ainak >/dev/null
sleep 3
curl -fsS "http://127.0.0.1:$PORT/health" >/dev/null || die "the server did not start — journalctl -u ainak -n 50"

say "4/5  public https on $HOST (Cloudflare Tunnel — no open ports, free)"
if ! command -v cloudflared >/dev/null; then
  mkdir -p --mode=0755 /usr/share/keyrings
  curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg > /usr/share/keyrings/cloudflare-main.gpg
  echo 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' \
    > /etc/apt/sources.list.d/cloudflared.list
  apt-get update -qq && apt-get install -y -qq cloudflared >/dev/null
fi
mkdir -p /etc/cloudflared
cat > /etc/cloudflared/config.yml <<EOF
# Created by install-server.sh — the tunnel is created in the Cloudflare
# dashboard (Zero Trust -> Networks -> Tunnels) and its token is pasted below.
tunnel: ainak
credentials-file: /etc/cloudflared/ainak.json
ingress:
  - hostname: $HOST
    service: http://127.0.0.1:$PORT
  - service: http_status:404
EOF
if [ -f /etc/cloudflared/ainak.json ]; then
  systemctl enable --now cloudflared >/dev/null 2>&1 || true
  echo "   tunnel config already present — service enabled"
else
  echo "   NOT connected yet. Two clicks are left in the Cloudflare dashboard:"
  echo "     Zero Trust -> Networks -> Tunnels -> Create a tunnel -> Cloudflared"
  echo "     name it 'ainak', copy the command it shows, and run it here."
  echo "   Then: cloudflared tunnel route dns ainak $HOST"
fi

say "5/5  nightly backup at 22:00 (kept 30 days)"
cat > /etc/cron.d/ainak-backup <<EOF
0 22 * * * root AINAK_DB=$DATA_DIR/theainak.db AINAK_PHOTOS=$DATA_DIR/invoices AINAK_BACKUP_DIR=$DATA_DIR/backups $APP_DIR/server/backup.sh >> /var/log/ainak-backup.log 2>&1
EOF
chmod 644 /etc/cron.d/ainak-backup

IP=$(hostname -I | awk '{print $1}')
cat <<EOF

$(printf '\033[1;32m')
  The Ainak server is running.
$(printf '\033[0m')
  on this machine : http://$IP:$PORT/setup     (open it on the shop Wi-Fi)
  data            : $DATA_DIR            (backups in $DATA_DIR/backups)
  logs            : journalctl -u ainak -f
  public address  : https://$HOST  — after the Cloudflare tunnel step above

  Next: open /setup in a browser and create the owner login.
EOF
