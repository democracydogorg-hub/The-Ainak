# theainak.in — the shop, and the software

A static, hand-built website for **The Ainak** (optical retail, Varanasi) that also sells
**The Ainak EMS**, the retail software the shops run on.

No frameworks, no build server, no database. Plain HTML + one CSS file + one JS file + local
fonts and images. It loads in well under a second on a 4G phone and works with JavaScript off.

```
python3 build_site.py            # rebuild src/  (pages, css, js, images copied in)
python3 build_site.py --serve    # + serve on http://0.0.0.0:8080 for a look
```

## Pages

| File | What it is |
|---|---|
| `index.html` | home: hero, the promise, three services, EMS panel, promises, journal teaser |
| `shop.html` | frames catalogue with filters, lenses, contact lenses, brands |
| `eye-test.html` | what an eye test involves + the booking form (posts to WhatsApp) |
| `services.html` | six services in detail |
| `branches.html` | the three branches + the team |
| `ems.html` | **The Ainak EMS** — the software pitch, proof numbers, honest limits |
| `journal.html` | notes/SEO articles |
| `contact.html` | contact form + branch cards + map |
| `404.html` | friendly not-found |

## How it is built (and why)

- **Content lives in `content/data.py`** — branches, services, frames, team, software points,
  prices. Change a phone number in one place and every page updates.
- **`content/components.py`** — header, footer, the eye mark, icons, JSON-LD schema.
- **`content/theme.css`** — one design system: ivory paper, deep ink, brass; Playfair Display for
  voice, Inter for interface. All tokens in `:root`.
- **`content/site.js`** — sticky header, mobile drawer, scroll reveals, frame filters, and the
  booking form that opens WhatsApp with the message pre-filled. ~4 KB, no dependencies.
- **Reveal animations only run when JS is present** (`html.js`), so crawlers and previews see
  every word.
- **Images** are pre-resized to WebP (480/600/900/1600) with `srcset`, plus a JPEG fallback.
  Fonts are self-hosted variable WOFF2 (Playfair 38 KB, Inter 83 KB).

## Deploy — free, on the same machine as the software

The domain `theainak.in` points at Cloudflare; Cloudflare Tunnel reaches the box; Caddy serves
these files. Nothing is opened on the router.

```bash
# on the server
sudo mkdir -p /srv/theainak && sudo chown $USER /srv/theainak
rsync -av --delete src/ /srv/theainak/
```

`Caddyfile` (inside the platform's Caddy container):

```
http://theainak.in, http://www.theainak.in {
	root * /srv/theainak
	file_server
	encode zstd gzip
	header /assets/* Cache-Control "public, max-age=31536000, immutable"
	header /content/* Cache-Control "public, max-age=604800"
	try_files {path} {path}/ /404.html
}
```

Then in Cloudflare: a tunnel public hostname `theainak.in` and `www` → `http://caddy:80`, and the
wildcard CNAME already answers for the subdomain. Publish it:

```bash
cd /opt/platform && docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile
```

Rebuild + deploy in one line after an edit:

```bash
python3 build_site.py && rsync -av --delete src/ server:/srv/theainak/
```

## Before it goes live — replace these

| In `content/data.py` | What to put |
|---|---|
| `PHONE`, `PHONE_RAW` | the shop's real number (`+91 98765 43210` is a placeholder) |
| `EMAIL` | the real inbox |
| `BRANCHES` | real addresses, phone per branch, Google Maps embed per branch |
| `TEAM` | real optometrist names and qualifications (the initials are placeholders) |
| `FRAMES` | real stock and prices — or keep it as a "representative selection" |
| `STATS` | only numbers you can defend |
| `SOCIAL` / map links | Google Business Profile URL, Instagram |

**Photos:** the four images in `assets/src/` are AI-generated interiors and still life. Replace
them with **photographs of the actual shop, staff and eyewear** before launch — a real photo of
your counter will outsell any stock image. Keep the same filenames so the build picks them up.

## SEO & local search

- `sitemap.xml` and `robots.txt` are generated.
- Every page has a canonical URL, Open Graph tags and a description.
- **JSON-LD `Optician` schema for all three branches** — name, address, phone, opening hours,
  price range. This is what puts a shop into local search results and Google Maps panels.
- After launch: add the site to **Google Search Console**, add each branch to **Google Business
  Profile** (the single biggest local-SEO lever for a shop), and link the two.

## Honest notes

- **The numbers in the copy** (18,000+ eye tests, 400+ frames, 3 branches) are placeholders.
  Put your own in `STATS`, or remove them — a shopkeeper's website with fake numbers is worse
  than one with none.
- **The EMS proof figures** (200-bill burst, 49 checks) are real: they come from the test run in
  `ainak/server/`. Re-run `server/capacity.py` on the live server before quoting them again.
- The site is static on purpose. No login, no forms stored on the server, no cookies, nothing to
  hack. The only interactive thing is a form that composes a WhatsApp message on the visitor's
  own phone.
