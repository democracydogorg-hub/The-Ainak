"""Shared HTML pieces: head, header, footer, icons, the glasses illustration."""
from __future__ import annotations

from content.data import (ADDRESS_CITY, BRAND, BRANCHES, DOMAIN, EMAIL, HOURS, PHONE, SITE,
                  TAGLINE, WHATSAPP)

# ── the eye + lens mark, inline SVG so it scales and costs no request ────────
EYE = """
<svg viewBox="0 0 100 100" class="brand__eye" aria-hidden="true">
  <circle cx="50" cy="50" r="47" fill="#14130f" stroke="#b08a3e" stroke-width="3"/>
  <circle cx="50" cy="50" r="31" fill="none" stroke="#2c8e88" stroke-width="2.5" opacity=".55"/>
  <circle cx="50" cy="50" r="17" fill="#b08a3e"/>
  <circle cx="50" cy="50" r="7.5" fill="#14130f"/>
  <circle cx="44" cy="43" r="3.4" fill="#fffdf8" opacity=".9"/>
</svg>"""


def icon(name: str, size: int = 20) -> str:
    paths = {
        "arrow": '<path d="M5 12h14M13 6l6 6-6 6"/>',
        "phone": '<path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 1.9.7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2z"/>',
        "whatsapp": '<path d="M20.5 3.5A11.4 11.4 0 0 0 3.6 17.3L2 22l4.8-1.6A11.4 11.4 0 1 0 20.5 3.5zM12 20a8 8 0 0 1-4.1-1.1l-.3-.2-2.8.9.9-2.7-.2-.3A8 8 0 1 1 12 20zm4.4-5.9c-.2-.1-1.4-.7-1.6-.8s-.4-.1-.5.1-.6.8-.7 1-.3.2-.5.1a6.5 6.5 0 0 1-1.9-1.2 7.2 7.2 0 0 1-1.3-1.7c-.1-.3 0-.4.1-.5l.4-.5.2-.4v-.4l-.7-1.6c-.2-.4-.4-.4-.5-.4h-.5a1 1 0 0 0-.7.3 2.9 2.9 0 0 0-.9 2.2 5.1 5.1 0 0 0 1 2.7 11.5 11.5 0 0 0 4.4 3.9c1.6.6 2.3.7 3.1.6a2.6 2.6 0 0 0 1.7-1.2 2.1 2.1 0 0 0 .2-1.2c-.1-.1-.2-.2-.4-.3z"/>',
        "pin": '<path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0z"/><circle cx="12" cy="10" r="3"/>',
        "clock": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.5 2"/>',
        "mail": '<rect x="2.5" y="4.5" width="19" height="15" rx="2.5"/><path d="M3 6l9 7 9-7"/>',
        "check": '<path d="M4 12.5l5 5L20 6.5"/>',
        "star": '<path d="M12 3l2.7 5.7 6.3.8-4.6 4.3 1.2 6.2L12 17.1 6.4 20l1.2-6.2L3 9.5l6.3-.8z"/>',
        "eye": '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7-10-7-10-7z"/><circle cx="12" cy="12" r="3"/>',
        "plus": '<path d="M12 5v14M5 12h14"/>',
        "minus": '<path d="M5 12h14"/>',
        "code": '<path d="M9 18l-6-6 6-6M15 6l6 6-6 6"/>',
        "grid": '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
        "shield": '<path d="M12 2.5l8 3.5v6c0 5-3.4 8.6-8 9.5-4.6-.9-8-4.5-8-9.5v-6z"/><path d="M9 12l2 2 4-4"/>',
        "glasses": '<circle cx="6.5" cy="14" r="4"/><circle cx="17.5" cy="14" r="4"/><path d="M10.5 14h3M2.5 13L4 8.5M21.5 13L20 8.5"/>',
    }
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" '
            f'stroke="currentColor" stroke-width="1.6" stroke-linecap="round" '
            f'stroke-linejoin="round" aria-hidden="true">{paths[name]}</svg>')


def glasses_art(seed: int = 0, colour: str = "#2a2721") -> str:
    """A simple, elegant pair of spectacles — different shape per seed."""
    shapes = [
        # round
        '<circle cx="34" cy="60" r="26"/><circle cx="126" cy="60" r="26"/>',
        # rectangular
        '<rect x="8" y="38" width="52" height="44" rx="10"/><rect x="100" y="38" width="52" height="44" rx="10"/>',
        # cat eye
        '<path d="M8 62c0-20 14-30 28-26s22 22 22 26-12 18-26 18S8 72 8 62z"/>'
        '<path d="M152 62c0-20-14-30-28-26s-22 22-22 26 12 18 26 18 24-8 24-18z"/>',
        # aviator
        '<path d="M6 46h56c2 22-12 38-28 38S4 68 6 46z"/><path d="M154 46h-56c-2 22 12 38 28 38s30-16 28-38z"/>',
    ]
    shape = shapes[seed % len(shapes)]
    return f"""
<svg viewBox="0 0 160 120" fill="none" stroke="{colour}" stroke-width="4"
     stroke-linejoin="round" aria-hidden="true">
  {shape}
  <path d="M60 58q10-8 40 0" stroke-width="3.5"/>
  <path d="M8 52L2 40M152 52l6-12" stroke-width="3"/>
</svg>"""



def jsonld() -> str:
    """LocalBusiness + WebSite schema — what makes a shop show up in a local search."""
    import json
    branches = []
    for b in BRANCHES:
        branches.append({
            "@type": "Optician",
            "name": f"{BRAND} — {b['name']}",
            "image": f"{SITE}/assets/img/{b['image']}-900.webp",
            "telephone": PHONE,
            "address": {"@type": "PostalAddress", "streetAddress": b["address"],
                        "addressLocality": "Varanasi", "addressRegion": "Uttar Pradesh",
                        "addressCountry": "IN"},
            "openingHours": "Mo-Sa 10:00-20:30, Su 11:00-17:00",
            "priceRange": "₹₹",
            "url": f"{SITE}/branches.html#{b['slug']}",
        })
    data = {
        "@context": "https://schema.org",
        "@graph": [
            {"@type": "WebSite", "name": BRAND, "url": SITE,
             "potentialAction": {"@type": "SearchAction",
                                 "target": f"{SITE}/shop.html?q={{query}}"}},
            {"@type": "Organization", "name": BRAND, "url": SITE,
             "logo": f"{SITE}/assets/img/favicon.svg",
             "contactPoint": {"@type": "ContactPoint", "telephone": PHONE,
                              "contactType": "customer service",
                              "areaServed": "IN", "availableLanguage": ["hi", "en"]}},
            *branches,
        ],
    }
    return ('<script type="application/ld+json">'
            + json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "</script>")


def head(page: dict) -> str:
    title = page.get("title", f"{BRAND} — eyewear and eye care in Varanasi")
    desc = page.get("desc", "Eye testing, frames, lenses and contact lenses across three "
                            "branches in Varanasi. Book a free eye test at The Ainak.")
    og_image = f"{SITE}/assets/img/hero-interior-900.webp"
    return f"""<!DOCTYPE html>
<html lang="en-IN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
<link rel="canonical" href="{SITE}/{page.get('path', '')}">
<meta name="theme-color" content="#14130f">
<meta property="og:type" content="website">
<meta property="og:site_name" content="{BRAND}">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{desc}">
<meta property="og:image" content="{og_image}">
<meta property="og:url" content="{SITE}/{page.get('path', '')}">
<meta name="twitter:card" content="summary_large_image">
<link rel="preload" href="../assets/fonts/playfair-var.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="../assets/fonts/inter-var.woff2" as="font" type="font/woff2" crossorigin>
<link rel="icon" href="../assets/img/favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="../content/theme.css">
<script>document.documentElement.classList.add('js');</script>
{page.get('extra_css', '')}
{jsonld()}
</head>
<body class="{page.get('body_class', '')}">
<a class="skip" href="#main">Skip to content</a>"""


NAV = [
    ("index.html", "Home", ""),
    ("shop.html", "Frames", "shop"),
    ("eye-test.html", "Eye test", "eye-test"),
    ("branches.html", "Branches", "branches"),
    ("ems.html", "EMS software", "ems"),
    ("journal.html", "Journal", "journal"),
    ("contact.html", "Contact", "contact"),
]


def header(active: str = "") -> str:
    links = "\n".join(
        f'<a href="{href}"{" aria-current=\"page\"" if key == active else ""}>{label}</a>'
        for href, label, key in NAV)
    drawer_links = "\n".join(
        f'<a class="drawer__link" href="{href}">{label}<small>{i:02d}</small></a>'
        for i, (href, label, key) in enumerate(NAV[1:], start=2))
    return f"""
<div class="topbar">
  <div class="wrap">
    <div class="topbar__left"><span class="topbar__dot"></span>Three branches open today · {HOURS}</div>
    <div class="topbar__right">
      <span class="hide-sm">{ADDRESS_CITY}</span>
      <a href="tel:{PHONE.replace(' ', '')}">{PHONE}</a>
    </div>
  </div>
</div>
<header class="hdr" id="hdr">
  <div class="wrap">
    <a class="brand" href="index.html" aria-label="{BRAND} home">
      {EYE}
      <span>{BRAND}<small>Opticians · Varanasi</small></span>
    </a>
    <nav class="nav" aria-label="Main">{links}</nav>
    <div class="hdr__cta">
      <a class="btn btn--brass" href="eye-test.html">{icon('eye', 17)} Book eye test</a>
      <button class="burger" id="burger" aria-label="Open menu" aria-expanded="false"
              aria-controls="drawer"><span></span></button>
    </div>
  </div>
</header>
<div class="drawer" id="drawer" aria-hidden="true">
  <div class="drawer__head">
    <a class="brand" href="index.html">{EYE}<span>{BRAND}</span></a>
    <button class="burger" id="drawer-close" aria-label="Close menu"><span></span></button>
  </div>
  {drawer_links}
  <div class="drawer__foot">
    <div class="btn-row">
      <a class="btn btn--brass" href="eye-test.html">Book an eye test</a>
      <a class="btn btn--ghost" href="{WHATSAPP}">WhatsApp us</a>
    </div>
    <p class="small muted" style="margin-top:1.2rem">{PHONE} · {EMAIL}</p>
  </div>
</div>"""


def footer(active: str = "") -> str:
    branches = "\n".join(
        f'<li><a href="branches.html#{b["slug"]}">{b["name"]} — {b["address"].split(",")[0]}</a></li>'
        for b in BRANCHES)
    return f"""
<footer class="ftr">
  <div class="wrap">
    <div class="ftr__top">
      <div>
        <a class="brand" href="index.html" style="color:var(--paper)">{EYE}
          <span>{BRAND}<small style="color:#8d887e">Opticians · Varanasi</small></span></a>
        <p class="small" style="margin-top:1.2rem;max-width:30ch;color:#a8a29a">
          {TAGLINE} Eye testing, frames and lenses across three branches — and the software
          that runs them.</p>
        <div class="btn-row" style="margin-top:1.4rem">
          <a class="btn btn--brass" href="eye-test.html">Book eye test</a>
          <a class="btn btn--outline-light" href="{WHATSAPP}">{icon('whatsapp', 16)} WhatsApp</a>
        </div>
      </div>
      <div>
        <h4>Shop</h4>
        <ul>
          <li><a href="shop.html">Frames &amp; sunglasses</a></li>
          <li><a href="eye-test.html">Eye testing</a></li>
          <li><a href="shop.html#lenses">Lenses</a></li>
          <li><a href="shop.html#contact-lenses">Contact lenses</a></li>
          <li><a href="branches.html">Branches</a></li>
        </ul>
      </div>
      <div>
        <h4>Software</h4>
        <ul>
          <li><a href="ems.html">The Ainak EMS</a></li>
          <li><a href="ems.html#features">What it does</a></li>
          <li><a href="ems.html#proof">Proof &amp; tests</a></li>
          <li><a href="contact.html?topic=ems">Ask for a demo</a></li>
        </ul>
      </div>
      <div>
        <h4>Visit</h4>
        <ul>{branches}</ul>
        <ul style="margin-top:1rem">
          <li><a href="tel:{PHONE.replace(' ', '')}">{PHONE}</a></li>
          <li><a href="mailto:{EMAIL}">{EMAIL}</a></li>
          <li class="small muted">{HOURS}</li>
        </ul>
      </div>
    </div>
    <div class="ftr__bot">
      <span>© <span id="yr">2026</span> {BRAND} · {DOMAIN} · All rights reserved</span>
      <span>Eye testing by qualified optometrists · Registered in Uttar Pradesh</span>
    </div>
  </div>
</footer>
<script src="../content/site.js" defer></script>"""
