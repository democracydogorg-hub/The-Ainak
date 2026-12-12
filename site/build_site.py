"""Build theainak.in — static pages, self-hosted fonts, responsive images.

    python3 build_site.py          # writes src/*.html
    python3 build_site.py --serve  # writes, then serves on :8080 for preview
"""
from __future__ import annotations

import http.server
import socketserver
import sys
import threading
import webbrowser
from pathlib import Path

from content.components import (EYE, footer, glasses_art, head, header, icon)
from content.data import (ADDRESS_CITY, BRANDS, BRANCHES, DOMAIN, EMAIL, EMS_FACTS, EMS_HEADLINE,
                          EMS_KICKER, EMS_NAME, EMS_POINTS, EMS_PROOF, EMS_SUB, FRAME_FILTERS,
                          FRAMES, HOURS, JOURNAL, LINES, PHONE, PHONE_RAW, PROMISES, SERVICES,
                          SITE, STATS, TAGLINE, TAGLINE_HI, TEAM, WHATSAPP)

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
SRC.mkdir(exist_ok=True)


def write(name: str, html: str) -> None:
    path = SRC / name
    path.write_text(html, encoding="utf-8")
    print(f"  src/{name:16} {len(html) // 1024:3d} KB")


def picture(base: str, alt: str, sizes: str = "100vw", widths=(480, 900, 1600),
            cls: str = "", eager: bool = False) -> str:
    srcset = ", ".join(f"../assets/img/{base}-{w}.webp {w}w" for w in widths)
    loading = 'eager' if eager else 'lazy'
    fetch = ' fetchpriority="high"' if eager else ''
    return (f'<img src="../assets/img/{base}-{widths[min(1, len(widths)-1)]}.webp" '
            f'srcset="{srcset}" sizes="{sizes}" alt="{alt}" class="{cls}" '
            f'loading="{loading}" decoding="async"{fetch}>')


def section(inner: str, cls: str = "", extra_id: str = "") -> str:
    id_attr = f' id="{extra_id}"' if extra_id else ""
    return f'<section class="section {cls}"{id_attr}>{inner}</section>'


# ═══════════════════════════════════════════════════════════════════ home
def page_home() -> str:
    hero_stats = "".join(
        f'<div class="hero__stat"><div class="n">{n}</div><div class="l">{l}</div></div>'
        for n, l in STATS)
    lines = "".join(f"<li>{l}</li>" for l in LINES)

    tiles = ""
    for svc in SERVICES[:3]:
        slug, title, sub, body, points, image = svc
        tiles += f"""
        <a class="tile rv" href="services.html#{slug}">
          {picture(image, title, sizes="(max-width:900px) 100vw, 33vw",
                   widths=(480, 900) if image != "hero-interior" else (480, 900, 1600))}
          <div class="tile__body">
            <span class="tile__tag">{sub}</span>
            <h3>{title}</h3>
            <p>{body[:110]}…</p>
          </div>
        </a>"""

    promises = "".join(
        f"""<div class="card rv rv-d{i % 3}">
              <h3>{t}</h3><p>{d}</p></div>"""
        for i, (t, d) in enumerate(PROMISES))

    journal = ""
    for i, (title, kind, teaser, read) in enumerate(JOURNAL):
        journal += f"""
        <a class="card rv rv-d{i}" href="journal.html">
          <span class="kicker" style="margin-bottom:.7rem">{kind}</span>
          <h3>{title}</h3>
          <p>{teaser[:150]}…</p>
          <p class="small muted" style="margin-top:1rem">{read}</p>
        </a>"""

    html = head({"title": f"{name_title()} — eyewear and eye care in Varanasi",
                 "desc": "Eye testing, frames, lenses and contact lenses across three branches "
                         "in Varanasi. Book a free eye test at The Ainak.",
                 "body_class": "page-home"})
    html += header("")
    html += f"""
<main id="main">
  <section class="hero">
    <div class="hero__media">
      {picture("hero-interior", "The Ainak eyewear boutique interior in Varanasi",
               sizes="100vw", widths=(900, 1600), eager=True)}
    </div>
    <div class="hero__scrim"></div>
    <div class="wrap hero__inner">
      <p class="kicker" style="color:var(--brass-glow)">Opticians · Varanasi · since 2016</p>
      <h1>See clearly.<br><em>Look like yourself.</em></h1>
      <p class="hero__lead">Eye testing by qualified optometrists, frames chosen for your
        face, and lenses cut in our own lab. Three branches, one standard.</p>
      <ul class="hero__lines">{lines}</ul>
      <div class="btn-row hero__cta">
        <a class="btn btn--brass" href="eye-test.html">{icon('eye', 17)} Book a free eye test</a>
        <a class="btn btn--outline-light" href="shop.html">Browse frames {icon('arrow', 16)}</a>
      </div>
    </div>
    <div class="wrap hero__foot">{hero_stats}</div>
    <div class="scroll-hint">Scroll</div>
  </section>

  <section class="section">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <p class="kicker">Why people come back</p>
          <h2>A prescription is a medical decision.<br>Not a sales opportunity.</h2>
        </div>
        <div class="rv rv-d1">
          <p class="lead">Most eyewear shops in this city are run like sweet shops — the faster
            the sale, the better. We opened in 2016 with a duller idea: test the eye properly,
            write the prescription honestly, and only then talk about frames.</p>
          <p class="lead">Nine years later, that is still the whole business plan.</p>
          <a class="link-arrow" href="eye-test.html" style="margin-top:1rem">What an eye test
            involves {icon('arrow', 15)}</a>
        </div>
      </div>
    </div>
  </section>

  <section class="section section--paper2">
    <div class="wrap">
      <div class="grid g3" style="align-items:end;margin-bottom:2.6rem">
        <div class="rv" style="grid-column:span 2">
          <p class="kicker">What we do</p>
          <h2>Three things, done properly.</h2>
        </div>
        <div class="rv rv-d1">
          <a class="link-arrow" href="services.html">All services {icon('arrow', 15)}</a>
        </div>
      </div>
      <div class="grid g3">{tiles}</div>
    </div>
  </section>

  {ems_block(compact=True)}

  <section class="section">
    <div class="wrap">
      <p class="kicker">Our promises</p>
      <h2 style="max-width:20ch;margin-bottom:2.6rem">Small promises we can actually keep.</h2>
      <div class="grid g4">{promises}</div>
    </div>
  </section>

  <section class="section section--paper2">
    <div class="wrap">
      <div class="grid g3" style="align-items:end;margin-bottom:2.4rem">
        <div class="rv" style="grid-column:span 2">
          <p class="kicker">From the journal</p>
          <h2>Notes on eyes, lenses and running a shop.</h2>
        </div>
        <div class="rv rv-d1"><a class="link-arrow" href="journal.html">All notes {icon('arrow', 15)}</a></div>
      </div>
      <div class="grid g3">{journal}</div>
    </div>
  </section>

  {cta_block()}
</main>"""
    html += footer()
    html += "</body></html>"
    return html


def name_title() -> str:
    return "The Ainak"


# ── shared blocks ──────────────────────────────────────────────────────────
def ems_block(compact: bool = False) -> str:
    proof = "".join(
        f'<div><div class="n">{n}</div><div class="l">{l}</div></div>' for n, l in EMS_PROOF)
    feats = "".join(
        f'<div><h4>{t}</h4><p>{d}</p></div>' for t, d in EMS_POINTS[:3 if compact else 6])
    facts = "".join(
        f'<tr><td class="bold">{a}</td><td class="muted">{b}</td></tr>' for a, b in EMS_FACTS)
    terminal = f"""
    <div class="terminal rv rv-d1">
      <div class="terminal__bar"><i></i><i></i><i></i><span>ainak · counter 1</span></div>
      <div class="terminal__body">
<span class="dim">09:41</span> <span class="p">ainak&gt;</span> new bill · Sigra<br>
<span class="dim">09:41</span> &nbsp;&nbsp;frame&nbsp;&nbsp; Ray-Ban RB2140 · ₹5,490<br>
<span class="dim">09:41</span> &nbsp;&nbsp;lens&nbsp;&nbsp;&nbsp; 1.60 anti-glare · ₹1,800<br>
<span class="dim">09:41</span> &nbsp;&nbsp;fitting ₹200 &nbsp;·&nbsp; GST 12%<br>
<span class="ok">09:41 ✓ bill saved on device</span><br>
<span class="ok">09:41 ✓ stock Lanka −1, Sigra −1</span><br>
<span class="ok">09:41 ✓ prescription saved · optometrist AN</span><br>
<span class="ok">09:41 ✓ synced to Head Office</span><br>
<span class="warn">09:42 ⚑ owner dashboard updated · 3 branches</span>
      </div>
    </div>"""
    return f"""
  <section class="section ems" id="ems">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <p class="kicker">{EMS_KICKER}</p>
          <h2>{EMS_HEADLINE}</h2>
          <p class="lead" style="margin-top:1.4rem">{EMS_SUB}</p>
          <div class="btn-row" style="margin-top:2rem">
            <a class="btn btn--brass" href="ems.html">See how it works {icon('arrow', 16)}</a>
            <a class="btn btn--outline-light" href="contact.html?topic=ems">Ask for a demo</a>
          </div>
        </div>
        {terminal}
      </div>
      <div class="ems__proof">{proof}</div>
      <div class="ems__feat">{feats}</div>
      {'' if compact else f'<table class="table" style="margin-top:2.4rem;color:#c9c3b7">{facts}</table>'}
    </div>
  </section>"""


def cta_block() -> str:
    return f"""
  <section class="section section--tight" style="background:var(--paper)">
    <div class="wrap">
      <div class="card rv" style="background:var(--ink);border:0;color:var(--paper);
           padding:clamp(2rem,5vw,4rem);border-radius:var(--radius-lg);position:relative;overflow:hidden">
        <div style="position:absolute;inset:0;background:
             radial-gradient(60% 90% at 90% 10%, rgba(176,138,62,.28), transparent 62%);
             pointer-events:none"></div>
        <div style="position:relative;display:grid;grid-template-columns:1.4fr .6fr;
             gap:2rem;align-items:end" class="cta-grid">
          <div>
            <p class="kicker" style="color:var(--brass-2)">No charge, no obligation</p>
            <h2 style="color:var(--paper);max-width:22ch">A proper eye test takes 30 minutes.
              Book one.</h2>
            <p class="lead" style="color:#c9c4ba;margin-top:1rem">Bring your old glasses if you
              have them. We will tell you honestly whether you need new ones.</p>
          </div>
          <div class="btn-row" style="justify-content:flex-end">
            <a class="btn btn--brass" href="eye-test.html">Book eye test</a>
            <a class="btn btn--outline-light" href="{WHATSAPP}">{icon('whatsapp', 16)} WhatsApp</a>
          </div>
        </div>
      </div>
    </div>
  </section>"""


# ═══════════════════════════════════════════════════════════════════ shop
def page_shop() -> str:
    filters = "".join(
        f'<button class="chip{" is-active" if i == 0 else ""}" '
        f'data-filter="{"all" if i == 0 else f.lower()}">{f}</button>'
        for i, f in enumerate(FRAME_FILTERS))
    cards = ""
    for idx, (name, brand, kind, price, material) in enumerate(FRAMES):
        tags = f"{kind} {material}".lower()
        cards += f"""
        <article class="frame rv" data-tags="{tags}">
          <div class="frame__art">{glasses_art(seed=idx % 4)}</div>
          <div class="frame__body">
            <div class="frame__name">{name}</div>
            <div class="frame__meta">{brand} · {kind}</div>
            <div class="frame__price"><span class="muted">frame only</span>
              <b>₹{price:,}</b></div>
          </div>
        </article>"""
    brands = "".join(f'<span class="chip" style="cursor:default">{b}</span>' for b in BRANDS)

    html = head({"title": f"Frames & sunglasses — {name_title()}, Varanasi",
                 "desc": "400+ frames in store: titanium, acetate, rimless, prescription "
                         "sunglasses. Brands and local makers, prices on every shelf.",
                 "path": "shop.html"})
    html += header("shop")
    html += f"""
<main id="main">
  <section class="section section--tight" style="padding-top:clamp(3rem,6vw,5rem)">
    <div class="wrap">
      <p class="kicker">The frame studio</p>
      <div class="split" style="align-items:end">
        <h1 style="max-width:16ch">400 frames. <em class="italic" style="color:var(--brass)">
          One right answer.</em></h1>
        <div>
          <p class="lead">We fit to your face width, bridge and prescription first, then show
            you what will actually suit you. Bring your prescription, or get tested here first —
            either way, no pressure to buy today.</p>
          <div class="btn-row" style="margin-top:1.4rem">
            <a class="btn" href="eye-test.html">Book eye test</a>
            <a class="btn btn--ghost" href="{WHATSAPP}">Ask about a frame</a>
          </div>
        </div>
      </div>
    </div>
  </section>

  <section class="section section--paper2" style="padding-top:clamp(2rem,4vw,3rem)">
    <div class="wrap">
      <div style="display:flex;justify-content:space-between;align-items:center;gap:1rem;
                  flex-wrap:wrap;margin-bottom:1.4rem">
        <div class="filters" style="margin:0">{filters}</div>
        <span class="muted small" id="frame-count">{len(FRAMES)} frames</span>
      </div>
      <div class="frames" id="frames">{cards}</div>
      <p class="small muted" style="margin-top:2rem">A representative selection. Stock changes
        weekly — WhatsApp us the shape you want and we will send photographs of what is on the
        shelf today.</p>
    </div>
  </section>

  <section class="section" id="lenses">
    <div class="wrap">
      <div class="split split--rev">
        <div class="rv">
          <p class="kicker">Lenses</p>
          <h2>Cut in our own lab, fitted to your face.</h2>
          <p class="lead" style="margin-top:1.2rem">A good lens in the wrong position is a bad
            lens. We measure pupillary distance, fitting height and frame wrap before the order
            goes in — which is why the first week of progressives feels normal, not nauseating.</p>
          <ul class="ruled" style="margin-top:1.6rem">
            <li><span class="t">Single vision</span><span class="d">From ₹700 · 1.56 to 1.74 index</span></li>
            <li><span class="t">Progressives</span><span class="d">From ₹3,500 · fitting included</span></li>
            <li><span class="t">Coatings</span><span class="d">Anti-glare, blue-light, photochromic</span></li>
            <li><span class="t">Warranty</span><span class="d">Scratch replacement in writing</span></li>
          </ul>
        </div>
        <div class="rv rv-d1">
          {picture("eyewear-still", "Three premium frames on slate",
                   sizes="(max-width:1024px) 100vw, 46vw", widths=(700, 1400))}
        </div>
      </div>
    </div>
  </section>

  <section class="section section--paper2" id="contact-lenses">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          {picture("storefront", "The Ainak storefront in the evening",
                   sizes="(max-width:1024px) 100vw, 46vw", widths=(600, 1200))}
        </div>
        <div class="rv rv-d1">
          <p class="kicker">Contact lenses</p>
          <h2>Fitted, taught, and followed up.</h2>
          <p class="lead" style="margin-top:1.2rem">A contact lens is a medical device that sits
            on your eye. We trial it, teach you to handle it, and call you two weeks later.</p>
          <ul class="ruled" style="margin-top:1.6rem">
            <li><span class="t">Soft &amp; toric</span><span class="d">Daily, monthly, astigmatism</span></li>
            <li><span class="t">Keratoconus</span><span class="d">Specialist fitting by appointment</span></li>
            <li><span class="t">Hygiene</span><span class="d">Solution guidance, replacement reminders</span></li>
          </ul>
        </div>
      </div>
    </div>
  </section>

  <section class="section">
    <div class="wrap">
      <p class="kicker">Brands on our shelves</p>
      <h2 style="margin-bottom:2rem">Known names, and makers you have not met yet.</h2>
      <div class="filters" style="gap:.6rem">{brands}</div>
    </div>
  </section>

  {cta_block()}
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ eye test
def page_eye_test() -> str:
    steps = [
        ("A short conversation", "Headaches, screen time, driving at night, an old prescription "
         "that never felt right — symptoms first, numbers after."),
        ("Vision and refraction", "Computer-assisted, then checked by hand. We do not stop at "
         "\u201cwhich is better, one or two\u201d."),
        ("Eye health check", "Pressure, retina and external eye — the part a machine alone "
         "cannot do. Anything unusual is referred, in writing."),
        ("The prescription, explained", "What each number means, what will change in your "
         "vision, and what it will cost — before you choose anything."),
    ]
    step_html = "".join(f'<div class="step rv"><div><h3>{t}</h3><p style="margin-top:.4rem;'
                        f'color:var(--text-soft)">{d}</p></div></div>' for t, d in steps)

    html = head({"title": f"Book an eye test — {name_title()}, Varanasi",
                 "desc": "Free 30-minute eye test by qualified optometrists at Godowlia, Sigra "
                         "or Lanka. Children from age 4. Prescription is yours to keep.",
                 "path": "eye-test.html"})
    html += header("eye-test")
    html += f"""
<main id="main">
  <section class="section section--tight" style="padding-top:clamp(3rem,6vw,5rem)">
    <div class="wrap">
      <p class="kicker">Eye testing</p>
      <div class="split" style="align-items:end">
        <h1 style="max-width:18ch">Thirty minutes. <em class="italic" style="color:var(--brass)">
          No charge.</em></h1>
        <div>
          <p class="lead">A test at The Ainak is a check-up, not a sales pitch. If your current
            glasses are fine, we will say so and hand your prescription back unchanged.</p>
          <div class="btn-row" style="margin-top:1.4rem">
            <a class="btn btn--brass" href="#book">Book a slot</a>
            <a class="btn btn--ghost" href="tel:{PHONE.replace(' ', '')}">{icon('phone', 16)} {PHONE}</a>
          </div>
        </div>
      </div>
    </div>
  </section>

  <section class="section section--paper2" style="padding-top:0">
    <div class="wrap">
      <div class="split">
        <div>
          <p class="kicker">What happens</p>
          <h2 style="margin-bottom:1.6rem">Four steps, in this order.</h2>
          <div class="steps">{step_html}</div>
        </div>
        <div class="rv rv-d1">
          {picture("exam-room", "The optometry testing room with phoropter",
                   sizes="(max-width:1024px) 100vw, 46vw", widths=(600, 1200))}
          <div class="card" style="margin-top:1.4rem">
            <h3>Bring these</h3>
            <ul class="ruled" style="margin-top:.6rem">
              <li><span class="d">Your current glasses or lenses</span></li>
              <li><span class="d">Any previous prescription</span></li>
              <li><span class="d">A list of medicines, if you take any</span></li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  </section>

  <section class="section" id="book">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <p class="kicker">Book</p>
          <h2>Pick a branch, pick a time.</h2>
          <p class="lead" style="margin-top:1.2rem">Fill this in and press the button — it opens
            WhatsApp with your details already written. We reply during shop hours with the
            closest slot.</p>
          <div class="card" style="margin-top:2rem;background:var(--paper-2)">
            <h3 style="margin-bottom:1rem">Or simply walk in</h3>
            <p class="small muted" style="margin-bottom:1rem">{HOURS}</p>
            <ul class="ruled">
              {''.join(f'<li><span class="t">{b["name"]}</span><span class="d">{b["address"]}</span></li>' for b in BRANCHES)}
            </ul>
          </div>
        </div>
        <div class="rv rv-d1">
          <form class="card" id="booking" data-whatsapp="{PHONE_RAW}" novalidate>
            <div class="field">
              <label for="name">Your name</label>
              <input id="name" name="name" type="text" autocomplete="name" required>
            </div>
            <div class="field">
              <label for="phone">Phone (WhatsApp)</label>
              <input id="phone" name="phone" type="tel" autocomplete="tel" required>
            </div>
            <div class="grid g2" style="gap:1rem">
              <div class="field">
                <label for="branch">Branch</label>
                <select id="branch" name="branch">
                  {''.join(f'<option>{b["name"]}</option>' for b in BRANCHES)}
                </select>
              </div>
              <div class="field">
                <label for="when">Preferred time</label>
                <select id="when" name="when">
                  <option>Any time</option><option>Morning 10–1</option>
                  <option>Afternoon 1–5</option><option>Evening 5–8:30</option>
                </select>
              </div>
            </div>
            <div class="field">
              <label for="topic">This is for</label>
              <select id="topic" name="topic">
                <option>Eye test</option><option>New glasses</option>
                <option>Contact lenses</option><option>Children's eye test</option>
                <option>Repair or adjustment</option><option>EMS software demo</option>
              </select>
            </div>
            <div class="field">
              <label for="message">Anything we should know</label>
              <textarea id="message" name="message"
                placeholder="Age, if it is for a child · old prescription · symptoms"></textarea>
            </div>
            <button class="btn btn--brass" type="submit" style="width:100%">
              {icon('whatsapp', 17)} Send on WhatsApp</button>
            <p class="form-note" id="form-note">No login, no spam. Your number is used only to
              confirm the appointment.</p>
          </form>
        </div>
      </div>
    </div>
  </section>

  <section class="section section--paper2">
    <div class="wrap">
      <p class="kicker">Questions we get asked</p>
      <h2 style="margin-bottom:2rem">Honest answers.</h2>
      <div class="grid g2">
        {faq_card("Is the eye test really free?",
                  "Yes. Testing is free whether or not you buy glasses here, and the "
                  "prescription is yours to take anywhere.")}
        {faq_card("How young can a child be tested?",
                  "From about four years old, using picture charts and play-based tests. If a "
                  "child cannot sit still, we try again another day rather than force it.")}
        {faq_card("How long does it take?",
                  "About 30 minutes for a full test. If you are choosing frames and lenses on the "
                  "same visit, allow an hour.")}
        {faq_card("Do you test for eye pressure and retina?",
                  "Yes, as part of the routine check. Anything that needs a specialist is "
                  "referred in writing — we do not treat eye disease here.")}
        {faq_card("Will you push me to buy glasses?",
                  "No. If your current pair is still right for you, we will clean it, adjust it "
                  "and send you home.")}
        {faq_card("Can I get new glasses the same day?",
                  "Single-vision lenses are usually ready in 2–4 hours at Godowlia, same day at "
                  "the other branches. Progressives take 2–3 days.")}
      </div>
    </div>
  </section>
</main>"""
    html += footer()
    html += "</body></html>"
    return html


def faq_card(q: str, a: str) -> str:
    return f'<div class="card rv card--flat"><h3>{q}</h3><p>{a}</p></div>'


# ═══════════════════════════════════════════════════════════════════ services
def page_services() -> str:
    blocks = ""
    for i, (slug, title, sub, body, points, image) in enumerate(SERVICES):
        reverse = " split--rev" if i % 2 else ""
        pts = "".join(f"<li><span class='d'>{p}</span></li>" for p in points)
        blocks += f"""
        <section class="section{' section--paper2' if i % 2 else ''}" id="{slug}">
          <div class="wrap">
            <div class="split{reverse}">
              <div class="rv">
                <p class="kicker">{sub}</p>
                <h2>{title}</h2>
                <p class="lead" style="margin-top:1.2rem">{body}</p>
                <ul class="ruled" style="margin-top:1.6rem">{pts}</ul>
              </div>
              <div class="rv rv-d1">
                {picture("exam-room" if image == "exam-room" else image,
                         f"{title} at The Ainak",
                         sizes="(max-width:1024px) 100vw, 46vw",
                         widths=(400, 600, 1200) if image == "exam-room" else (400, 700, 1400))}
              </div>
            </div>
          </div>
        </section>"""

    html = head({"title": f"Services — eye testing, lenses, frames — {name_title()}",
                 "desc": "Eye testing, lenses, frames and sunglasses, contact lenses, "
                         "children's vision and repairs across three branches in Varanasi.",
                 "path": "services.html"})
    html += header("")
    html += f"""
<main id="main">
  <section class="section section--tight">
    <div class="wrap">
      <p class="kicker">Everything we do</p>
      <h1 style="max-width:18ch">Six services. <em class="italic" style="color:var(--brass)">
        No upselling.</em></h1>
      <p class="lead" style="margin-top:1.4rem">Eye care is a small, closed loop: test the eye,
        make the lens, fit the frame, check it again. We do all four, in the same building.</p>
    </div>
  </section>
  {blocks}
  {cta_block()}
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ branches
def page_branches() -> str:
    cards = ""
    for b in BRANCHES:
        cards += f"""
        <article class="split" id="{b['slug']}" style="margin-bottom:clamp(3rem,6vw,5rem)">
          <div class="rv">
            {picture(b['image'], f'The Ainak {b["name"]} branch',
                     sizes="(max-width:1024px) 100vw, 46vw", widths=(400, 600, 1200))}
          </div>
          <div class="rv rv-d1">
            <p class="kicker">{b['label']}</p>
            <h2>{b['name']}</h2>
            <p class="lead" style="margin-top:1rem">{b['note']}</p>
            <ul class="ruled" style="margin-top:1.4rem">
              <li><span class="t">{icon('pin', 16)}</span><span class="d">{b['address']}</span></li>
              <li><span class="t">{icon('phone', 16)}</span><span class="d">
                <a href="tel:{b['phone'].replace(' ', '')}">{b['phone']}</a></span></li>
              <li><span class="t">{icon('clock', 16)}</span><span class="d">{b['hours']}</span></li>
            </ul>
            <div class="btn-row" style="margin-top:1.4rem">
              <a class="btn" href="eye-test.html">Book at {b['name']}</a>
              <a class="btn btn--ghost" href="{b['map'].replace('&output=embed', '')}"
                 target="_blank" rel="noopener">Directions</a>
            </div>
          </div>
        </article>"""
    html = head({"title": f"Branches — {name_title()}, Varanasi",
                 "desc": "Three branches in Varanasi: Godowlia, Sigra and Lanka. Eye testing "
                         "seven days, same-day lenses, free adjustments.",
                 "path": "branches.html"})
    html += header("branches")
    html += f"""
<main id="main">
  <section class="section section--tight">
    <div class="wrap">
      <p class="kicker">Three branches</p>
      <h1 style="max-width:20ch">One shop is a shop. <em class="italic" style="color:var(--brass)">
        Three is a promise.</em></h1>
      <p class="lead" style="margin-top:1.4rem">Whichever branch you walk into, the eye test,
        the standard and the pricing are the same. Your prescription is on file at all three.</p>
    </div>
  </section>
  <section class="section" style="padding-top:0">
    <div class="wrap">{cards}</div>
  </section>
  <section class="section section--paper2">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <p class="kicker">The team</p>
          <h2>The people who will look at your eyes.</h2>
          <p class="lead" style="margin-top:1.2rem">Qualified optometrists and dispensing
            opticians — not sales staff who learned three questions about lenses.</p>
        </div>
        <div class="rv rv-d1">
          <ul class="ruled">
            {''.join(f'<li><span class="t">{role}</span><span class="d"><b>{name}</b> · {exp}<br>{quote}</span></li>' for role, name, exp, quote, initials in TEAM)}
          </ul>
        </div>
      </div>
    </div>
  </section>
  {cta_block()}
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ EMS
def page_ems() -> str:
    proof = "".join(f'<div><div class="n">{n}</div><div class="l">{l}</div></div>'
                    for n, l in EMS_PROOF)
    feats = "".join(f'<div><h4>{t}</h4><p>{d}</p></div>' for t, d in EMS_POINTS)
    facts = "".join(f'<tr><td style="width:34%"><b>{a}</b></td><td class="muted">{b}</td></tr>'
                    for a, b in EMS_FACTS)
    html = head({"title": f"{EMS_NAME} — the optical retail software we built",
                 "desc": "The Ainak EMS: optical billing with prescriptions, live multi-branch "
                         "stock, lens orders, GST reports and an owner dashboard. Built and "
                         "tested in Varanasi.",
                 "path": "ems.html",
                 "body_class": "page-ems"})
    html += header("ems")
    html += f"""
<main id="main">
  <section class="hero" style="min-height:auto">
    <div class="hero__media">
      {picture("exam-room", "Optometry equipment", sizes="100vw", widths=(600, 1200), eager=True)}
    </div>
    <div class="hero__scrim"></div>
    <div class="wrap hero__inner" style="padding-block:clamp(5rem,10vw,8rem) clamp(2rem,4vw,3rem)">
      <p class="kicker" style="color:var(--brass-glow)">{EMS_KICKER}</p>
      <h1 style="max-width:20ch">The software behind the counter
        <em>is ours.</em></h1>
      <p class="hero__lead">{EMS_SUB}</p>
      <div class="btn-row hero__cta">
        <a class="btn btn--brass" href="contact.html?topic=ems">Ask for a demo</a>
        <a class="btn btn--outline-light" href="#features">What it does {icon('arrow', 16)}</a>
      </div>
    </div>
    <div class="wrap hero__foot">{proof.replace('class="n"', 'class="n"').replace('<div><div class="n">', '<div class="hero__stat"><div class="n">').replace('</div><div class="l">', '</div><div class="l">').replace('</div></div>', '</div></div>')}</div>
  </section>

  <section class="section" id="features">
    <div class="wrap">
      <p class="kicker">What it does</p>
      <h2 style="max-width:22ch;margin-bottom:2.4rem">Six problems an optical shop actually has.</h2>
      <div class="ems__feat" style="border-color:var(--line);background:var(--line)">{feats}</div>
    </div>
  </section>

  <section class="section section--paper2">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <p class="kicker">Why it is different</p>
          <h2>Most billing software thinks you sell boxes.</h2>
          <p class="lead" style="margin-top:1.2rem">An optical sale is a prescription, a frame,
            a lens, a fitting and a follow-up — five things that must stay connected for years.
            Generic software splits them the moment the bill prints.</p>
          <p class="lead">EMS keeps them as one record. The next time that customer walks in,
            the optometrist sees the last four prescriptions, and the counter sees the frame
            they bought.</p>
        </div>
        <div class="rv rv-d1">
          <table class="table">{facts}</table>
        </div>
      </div>
    </div>
  </section>

  <section class="section ems" id="proof">
    <div class="wrap">
      <p class="kicker">Proof, not adjectives</p>
      <h2 style="max-width:24ch">We tested it the way a shop actually breaks software.</h2>
      <p class="lead" style="margin-top:1.2rem;max-width:60ch">Three branches billing at the same
        moment, a burst of 200 bills sent together, a network dropped mid-bill, and a staff
        member trying to open another branch's books. Here is what happened.</p>
      <div class="ems__proof">{proof}</div>
      <div class="grid g2">
        <div class="card" style="background:#17150f;border-color:rgba(247,243,234,.14)">
          <h3 style="color:var(--paper)">What we checked, 49 times</h3>
          <ul class="ruled" style="margin-top:.6rem">
            <li><span class="d">Stock and money move in one transaction — never one without the other</span></li>
            <li><span class="d">A retried bill is recognised, not billed twice</span></li>
            <li><span class="d">A branch cannot see or touch another branch's books</span></li>
            <li><span class="d">Accountant can read everything and change nothing</span></li>
          </ul>
        </div>
        <div class="card" style="background:#17150f;border-color:rgba(247,243,234,.14)">
          <h3 style="color:var(--paper)">What it will not do</h3>
          <ul class="ruled" style="margin-top:.6rem">
            <li><span class="d">File your GST return — it prepares the summary, your CA files it</span></li>
            <li><span class="d">Run without internet forever — it queues bills, it is not a
              second server</span></li>
            <li><span class="d">Fix entries your staff do not make</span></li>
            <li><span class="d">Replace your accountant. Ever.</span></li>
          </ul>
        </div>
      </div>
    </div>
  </section>

  <section class="section">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <p class="kicker">Who it is for</p>
          <h2>Shops like ours.</h2>
          <p class="lead" style="margin-top:1.2rem">If you run one optical shop, two, or six with
            a head office, EMS fits without a consultant. If you need something custom, we will
            say so honestly instead of pretending.</p>
          <div class="btn-row" style="margin-top:1.6rem">
            <a class="btn btn--brass" href="contact.html?topic=ems">Ask for a demo</a>
            <a class="btn btn--ghost" href="journal.html">Read why we built it</a>
          </div>
        </div>
        <div class="rv rv-d1">
          <div class="card">
            <h3>Deployment, in plain words</h3>
            <ul class="ruled" style="margin-top:.8rem">
              <li><span class="t">Your data</span><span class="d">Stays yours. One export file, any day.</span></li>
              <li><span class="t">Hardware</span><span class="d">Android phone at the counter + a thermal printer.</span></li>
              <li><span class="t">Setup</span><span class="d">Catalogue and opening stock loaded by us.</span></li>
              <li><span class="t">Backup</span><span class="d">Nightly, two copies, restore tested monthly.</span></li>
              <li><span class="t">Support</span><span class="d">WhatsApp, in Hindi, by the person who built it.</span></li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  </section>
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ journal
def page_journal() -> str:
    posts = ""
    for title, kind, teaser, read in JOURNAL:
        posts += f"""
        <article class="card rv">
          <span class="kicker" style="margin-bottom:.7rem">{kind}</span>
          <h3 style="font-size:1.5rem">{title}</h3>
          <p style="margin-top:.8rem">{teaser}</p>
          <p class="small muted" style="margin-top:1.2rem">{read} · coming soon</p>
        </article>"""
    html = head({"title": f"Journal — {name_title()}", "desc": "Notes on eye care, lenses and "
                 "running an optical shop in Varanasi.", "path": "journal.html"})
    html += header("journal")
    html += f"""
<main id="main">
  <section class="section section--tight">
    <div class="wrap">
      <p class="kicker">Journal</p>
      <h1 style="max-width:18ch">Notes from a shop that tests eyes all day.</h1>
      <p class="lead" style="margin-top:1.4rem">Plain writing about lenses, screens, children's
        eyes and the boring parts of running three branches.</p>
    </div>
  </section>
  <section class="section" style="padding-top:0">
    <div class="wrap"><div class="grid g3">{posts}</div></div>
  </section>
  <section class="section section--paper2">
    <div class="wrap wrap-narrow" style="text-align:center">
      <h2>One email a month, when there is something worth saying.</h2>
      <p class="lead" style="margin:1rem auto 1.6rem">No offers, no festival discounts. Just
        notes like the ones above.</p>
      <div class="btn-row" style="justify-content:center">
        <a class="btn btn--brass" href="{WHATSAPP}">Ask to be added on WhatsApp</a>
      </div>
    </div>
  </section>
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ contact
def page_contact() -> str:
    html = head({"title": f"Contact — {name_title()}, Varanasi",
                 "desc": "Call, WhatsApp or visit The Ainak at Godowlia, Sigra or Lanka in "
                         "Varanasi. Book an eye test or ask for an EMS demo.",
                 "path": "contact.html"})
    html += header("contact")
    branch_cards = "".join(f"""
      <div class="card card--flat">
        <span class="kicker" style="margin-bottom:.5rem">{b['label']}</span>
        <h3>{b['name']}</h3>
        <p class="small muted" style="margin-top:.5rem">{b['address']}</p>
        <p class="small" style="margin-top:.8rem">
          <a class="link-arrow" href="tel:{b['phone'].replace(' ', '')}">{b['phone']}</a></p>
        <p class="tiny muted" style="margin-top:.6rem">{b['hours']}</p>
      </div>""" for b in BRANCHES)
    html += f"""
<main id="main">
  <section class="section section--tight">
    <div class="wrap">
      <p class="kicker">Contact</p>
      <h1 style="max-width:16ch">Come in, or send a message.</h1>
      <p class="lead" style="margin-top:1.2rem">We answer WhatsApp during shop hours — usually
        within the hour. {HOURS}.</p>
    </div>
  </section>
  <section class="section" style="padding-top:0">
    <div class="wrap">
      <div class="split">
        <div class="rv">
          <form class="card" id="booking" data-whatsapp="{PHONE_RAW}" novalidate>
            <div class="field">
              <label for="name">Your name</label>
              <input id="name" name="name" type="text" autocomplete="name" required>
            </div>
            <div class="field">
              <label for="phone">Phone (WhatsApp)</label>
              <input id="phone" name="phone" type="tel" autocomplete="tel" required>
            </div>
            <div class="grid g2" style="gap:1rem">
              <div class="field">
                <label for="branch">Branch</label>
                <select id="branch" name="branch">
                  {''.join(f'<option>{b["name"]}</option>' for b in BRANCHES)}
                </select>
              </div>
              <div class="field">
                <label for="topic">Topic</label>
                <select id="topic" name="topic">
                  <option>Eye test</option><option>New glasses</option>
                  <option>Contact lenses</option><option>Repair</option>
                  <option>EMS software demo</option><option>Something else</option>
                </select>
              </div>
            </div>
            <div class="field">
              <label for="message">Message</label>
              <textarea id="message" name="message"></textarea>
            </div>
            <button class="btn btn--brass" type="submit" style="width:100%">
              {icon('whatsapp', 17)} Send on WhatsApp</button>
            <p class="form-note" id="form-note">This opens WhatsApp with your message ready to
              send. Nothing is stored on this website.</p>
          </form>
        </div>
        <div class="rv rv-d1">
          <div class="card" style="background:var(--ink);color:var(--paper);border:0">
            <h3 style="color:var(--paper)">Reach us directly</h3>
            <ul class="ruled" style="margin-top:.8rem">
              <li><span class="t" style="color:#a8a29a">Phone</span>
                  <span class="d"><a href="tel:{PHONE.replace(' ', '')}">{PHONE}</a></span></li>
              <li><span class="t" style="color:#a8a29a">WhatsApp</span>
                  <span class="d"><a href="{WHATSAPP}">Message us</a></span></li>
              <li><span class="t" style="color:#a8a29a">Email</span>
                  <span class="d"><a href="mailto:{EMAIL}">{EMAIL}</a></span></li>
              <li><span class="t" style="color:#a8a29a">Hours</span>
                  <span class="d">{HOURS}</span></li>
            </ul>
          </div>
          <div class="grid" style="margin-top:1.4rem;gap:1rem">{branch_cards}</div>
        </div>
      </div>
    </div>
  </section>
  <section class="section section--paper2" style="padding-block:0">
    <div style="height:clamp(280px,42vw,460px);width:100%;filter:grayscale(.35) contrast(1.05)">
      <iframe title="The Ainak on the map" src="{BRANCHES[0]['map']}" width="100%" height="100%"
              style="border:0" loading="lazy" referrerpolicy="no-referrer-when-downgrade"></iframe>
    </div>
  </section>
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ 404
def page_404() -> str:
    html = head({"title": f"Page not found — {name_title()}"})
    html += header("")
    html += f"""
<main id="main">
  <section class="section" style="min-height:60vh;display:grid;place-items:center">
    <div class="wrap wrap-narrow" style="text-align:center">
      <p class="kicker" style="justify-content:center">404</p>
      <h1>That shelf is empty.</h1>
      <p class="lead" style="margin:1.2rem auto 2rem">The page you were looking for has moved or
        never existed. Try the frames, the eye test, or just message us.</p>
      <div class="btn-row" style="justify-content:center">
        <a class="btn btn--brass" href="index.html">Back to the shop</a>
        <a class="btn btn--ghost" href="shop.html">Browse frames</a>
      </div>
    </div>
  </section>
</main>"""
    html += footer()
    html += "</body></html>"
    return html


# ═══════════════════════════════════════════════════════════════════ assets
FAVICON = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
  <rect width="100" height="100" rx="22" fill="#14130f"/>
  <circle cx="50" cy="50" r="30" fill="none" stroke="#2c8e88" stroke-width="3" opacity=".5"/>
  <circle cx="50" cy="50" r="17" fill="#b08a3e"/>
  <circle cx="50" cy="50" r="7" fill="#14130f"/>
  <circle cx="44" cy="44" r="3" fill="#fffdf8" opacity=".9"/>
</svg>"""

ROBOTS = "User-agent: *\nAllow: /\nSitemap: https://theainak.in/sitemap.xml\n"


def sitemap(pages: list[str]) -> str:
    urls = "\n".join(
        f"  <url><loc>{SITE}/{'' if p == 'index.html' else p}</loc>"
        f"<changefreq>monthly</changefreq></url>" for p in pages)
    return (f'<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n{urls}\n</urlset>\n')


def sync_assets() -> None:
    """Mirror css/js/images into src/ so the built folder deploys on its own."""
    import shutil
    (SRC / "content").mkdir(exist_ok=True)
    for name in ("theme.css", "site.js"):
        shutil.copy2(ROOT / "content" / name, SRC / "content" / name)
    dest_assets = SRC / "assets"
    if dest_assets.exists():
        shutil.rmtree(dest_assets)
    shutil.copytree(ROOT / "assets", dest_assets)
    print("  src/assets + src/content  mirrored")


def build() -> None:
    print("building theainak.in:")
    sync_assets()
    pages = {
        "index.html": page_home(),
        "shop.html": page_shop(),
        "eye-test.html": page_eye_test(),
        "services.html": page_services(),
        "branches.html": page_branches(),
        "ems.html": page_ems(),
        "journal.html": page_journal(),
        "contact.html": page_contact(),
        "404.html": page_404(),
    }
    for name, html in pages.items():
        write(name, html)
    (ROOT / "assets" / "img" / "favicon.svg").write_text(FAVICON, encoding="utf-8")
    write("robots.txt", ROBOTS)
    write("sitemap.xml", sitemap(list(pages)))
    print("done")


def serve(port: int = 8080) -> None:
    class Handler(http.server.SimpleHTTPRequestHandler):
        def __init__(self, *a, **kw):
            super().__init__(*a, directory=str(SRC), **kw)

        def log_message(self, *a):
            pass

    socketserver.TCPServer.allow_reuse_address = True
    with socketserver.TCPServer(("0.0.0.0", port), Handler) as httpd:
        print(f"serving {SRC} on http://0.0.0.0:{port}")
        httpd.serve_forever()


if __name__ == "__main__":
    build()
    if "--serve" in sys.argv:
        import os
        port = int(os.environ.get("PORT", "8080"))
        threading.Thread(target=lambda: webbrowser.open(f"http://localhost:{port}"), daemon=True).start()
        serve(port)
