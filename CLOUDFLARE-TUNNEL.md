# Free public address: `api.digitalduniya.site` → the shop server

Cloudflare Tunnel gives you **https, a real domain, no static IP, no port forwarding, no cost**.
Traffic leaves the server outward to Cloudflare; nothing is opened on your router.

## One-time, in the Cloudflare dashboard (5 minutes)

1. **Add the domain**: dash.cloudflare.com → *Add a domain* → `digitalduniya.site` →
   **Free** plan → Continue.
2. Cloudflare shows **two nameservers**, e.g. `ada.ns.cloudflare.com`, `bob.ns.cloudflare.com`.
3. Go to **your registrar** (where you bought `digitalduniya.site`) → DNS / Nameservers →
   replace them with those two → save.
4. Wait until Cloudflare shows the domain as **Active** (minutes to a few hours).
5. **Zero Trust** → *Networks* → *Tunnels* → **Create a tunnel** → choose **Cloudflared** →
   name it `ainak` → on the install page pick **Debian/Ubuntu** and copy the command
   (it looks like `sudo cloudflared service install eyJhIjoi...`).
6. Run that command **on the shop server**. It writes `/etc/cloudflared/ainak.json` and starts
   the service.
7. Back in the tunnel → **Public hostname** → *Add a public hostname*:
   - Subdomain: `api` · Domain: `digitalduniya.site`
   - Service: **HTTP** · URL: `127.0.0.1:8000`
   → Save. (This also creates the DNS record; no A record is needed.)

Test: `https://api.digitalduniya.site/health` must answer
`{"ok":true,"shops":6,...}`.

## Or from the command line on the server

```bash
cloudflared tunnel login                                   # opens a browser, pick the domain
cloudflared tunnel create ainak                            # writes ainak.json
cloudflared tunnel route dns ainak api.digitalduniya.site   # creates the CNAME
sudo systemctl enable --now cloudflared                    # after /etc/cloudflared/config.yml
```

## Why this instead of a static IP

| | Cloudflare Tunnel | Port-forward + static IP |
|---|---|---|
| Cost | ₹0 | ₹300–800/month for the broadband add-on |
| HTTPS certificate | automatic | you install certbot |
| Router changes | none | port forward + DDNS |
| Server IP exposed | never | yes |
| Works behind CGNAT / 4G | yes | no |

## Keep it safe

- The API already requires a login token on every call.
- Keep `/etc/cloudflared/ainak.json` secret — it is the key to the tunnel.
- Do **not** add a public hostname for anything else on that machine (no SSH, no admin panel).
- Optional: in Cloudflare → *Security* → *WAF*, add a rate-limit rule on `/auth/login`
  (5 tries/minute) to slow down password guessing.

## Second free line of defence

Even if the tunnel is down, the same server is reachable on the shop's own Wi-Fi at
`http://<server-ip>:8000`. Keep that address printed at each counter as the fallback.
