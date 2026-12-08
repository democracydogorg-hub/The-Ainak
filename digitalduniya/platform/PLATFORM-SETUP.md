# One machine, every project — `digitalduniya.site`

```
internet → Cloudflare (free HTTPS + DNS) → one tunnel → Caddy → project containers
```

## One-time (20 minutes)

1. **Cloudflare**: add `digitalduniya.site`, swap nameservers at the registrar, wait for *Active*.
2. **Tunnel**: Zero Trust → Networks → Tunnels → *Create a tunnel* → Cloudflared → name
   `digitalduniya` → copy the token command, or download the credentials JSON to
   `platform/cloudflared/credentials.json`.
3. **Wildcard DNS** (once, for ever): DNS → *Add record* → Type **CNAME** · Name **\*** ·
   Target `<TUNNEL-ID>.cfargotunnel.com` · Proxy **on**. Plus one for the apex.
   From now on **every new subdomain works without touching DNS**.
4. **Tunnel ingress**: `cloudflared/config.yml` already sends `*.digitalduniya.site` → `caddy:80`.
5. **Start**:
   ```bash
   cd /opt/platform
   docker compose up -d --build
   docker compose ps
   curl -s -o /dev/null -w "%{http_code}\n" https://ainak.digitalduniya.site/health
   ```

## Add project #2 (15 minutes)

1. Put the app in `projects/<name>/` with its own `Dockerfile` (any stack: Python, Node, PHP, Go).
2. In `docker-compose.yml`, copy the commented `api2:` service, rename, point `build:` at the
   folder, give it its own volume for data.
3. In `Caddyfile`, copy the commented `app3.` block, change the hostname and the container:port.
4. `docker compose up -d --build && docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile`
5. That is all — DNS and the tunnel already answer for `*.digitalduniya.site`.

## Projects and their addresses

| Address | Project | Status |
|---|---|---|
| `digitalduniya.site` | index page (this scaffold) | live |
| `ainak.digitalduniya.site` | The Ainak, staff/owner screen | live |
| `api.digitalduniya.site` | The Ainak API used by the phones | live |
| `site2.` `app3.` … | your next products | template ready |

## Rules that keep this cheap and quiet

- **Every project gets its own volume** (`/data`) and its own subdomain. Nothing shares a database.
- **Never open ports** on the router/firewall; the tunnel only goes outbound.
- **Backups**: one cron entry tars every volume nightly, then `rclone` sends it to Drive.
- **Memory budget** on a 2 OCPU / 12 GB free VM: Ainak ~200 MB, Caddy ~30 MB, tunnel ~40 MB.
  Fifteen small projects fit; beyond that, move a project to its own VPS (₹400–800/month).
- **One project crashing must not take the others down** — that is why each is its own container.

## Adding and moving clients — the three scripts

```bash
# a brand-new client (service + volume + route, wildcard DNS already answers)
./scripts/new-client.sh client4 "Sharma Optics"
#   -> then open https://client4.digitalduniya.site/setup and create their owner login

# take ONE client out of this server, safely, while they keep billing
./scripts/export-client.sh client1
#   -> exports/client1-2026-12-08.tar.gz  (sqlite online-backup + photos + manifest)

# put them on another machine
./scripts/import-client.sh client1 exports/client1-2026-12-08.tar.gz
```

Moving a client between servers (Oracle -> paid VPS, or to their own box) is those three commands
plus a tunnel restart. The wildcard `*.digitalduniya.site` answers on both machines, so **no DNS
work, no URL change for the shop**.
