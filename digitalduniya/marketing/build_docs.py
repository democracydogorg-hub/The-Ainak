"""Client documents — brochure, proposal, price sheet and service agreement.

Run:  python3 build_docs.py
Out:  out/The-Ainak-Brochure.pdf           6 pages, for handing over
      out/The-Ainak-Client-Proposal.pdf     the paid/leave-behind document
      out/Digital-Duniya-Price-Sheet.pdf    one page, prices + add-ons
      out/Service-Agreement-Template.pdf    fill-in agreement with signatures
"""
from __future__ import annotations

from weasyprint import HTML

from brand import (ADDONS, ADDRESS, BRAND, CITY, CYAN, DOMAIN, EMAIL, FAQS, FEATURES, GOLD,
                   NEXT_STEPS, PHONE, PLANS, PRODUCT, PRODUCT_SUB, PROOF, SITE, TAGLINE,
                   TAGLINE_HI, TRUST, OUT)
from docs_css import PRINT_CSS

DOCS = OUT / "docs"
DOCS.mkdir(parents=True, exist_ok=True)

EYE = """<svg viewBox="0 0 100 100" width="{w}" height="{w}">
  <circle cx="50" cy="50" r="46" fill="#0d0d14" stroke="#f5b921" stroke-width="4"/>
  <circle cx="50" cy="50" r="30" fill="none" stroke="#4fd1c5" stroke-width="3" opacity=".55"/>
  <circle cx="50" cy="50" r="16" fill="#f5b921"/>
  <circle cx="50" cy="50" r="7" fill="#0d0d14"/>
  <circle cx="44" cy="44" r="3.2" fill="#fff" opacity=".85"/>
</svg>"""


def eye(w: int = 60) -> str:
    return EYE.format(w=w)


def head(title: str, kicker: str = "") -> str:
    k = f'<div class="tiny muted" style="letter-spacing:1pt;text-transform:uppercase">{kicker}</div>' if kicker else ""
    return f"{k}<h2>{title}</h2>"


def write(html: str, name: str, pdf_name: str) -> None:
    path = DOCS / pdf_name
    HTML(string=html).write_pdf(str(path))
    print(f"  {path.relative_to(OUT.parent)}  {path.stat().st_size // 1024} KB")
    src = DOCS / (pdf_name.replace(".pdf", ".html"))
    src.write_text(html, encoding="utf-8")


def page(inner: str) -> str:
    return f'<div class="page">{inner}</div>'


def cover(kind: str, subtitle: str, for_line: str = "") -> str:
    return f"""
<div class="cover">
  <div class="mark-row">{eye(64)}
    <div>
      <div style="font-size:17pt;font-weight:800;color:#eceaf3">{BRAND}</div>
      <div style="font-size:8.5pt;color:#9a97ad;letter-spacing:.6pt">
        {PRODUCT} · {PRODUCT_SUB}</div>
    </div>
  </div>
  <div style="font-size:9pt;letter-spacing:2pt;color:{GOLD};margin-top:34mm;
              text-transform:uppercase">{kind}</div>
  <h1 style="margin-top:5mm">{subtitle}</h1>
  <div class="sub">{for_line}</div>
  <div class="band">
    <div class="hi" style="font-size:13pt;color:{GOLD}">{TAGLINE_HI}</div>
    <div style="font-size:9.5pt;color:#b9b6c8;margin-top:2mm">{TAGLINE}</div>
  </div>
  <table style="width:100%;margin-top:16mm;border-collapse:collapse">
    <tr>
      <td style="border:0;border-top:1pt solid #3a3a4a;border-bottom:1pt solid #3a3a4a;
                 padding:5mm 3mm;width:33.3%">
        <div style="font-size:15pt;font-weight:800;color:{GOLD}">Billing</div>
        <div style="font-size:8pt;color:#b9b6c8">GST bills from the phone</div></td>
      <td style="border:0;border-top:1pt solid #3a3a4a;border-bottom:1pt solid #3a3a4a;
                 padding:5mm 3mm;width:33.3%">
        <div style="font-size:15pt;font-weight:800;color:{GOLD}">Stock</div>
        <div style="font-size:8pt;color:#b9b6c8">live, branch by branch</div></td>
      <td style="border:0;border-top:1pt solid #3a3a4a;border-bottom:1pt solid #3a3a4a;
                 padding:5mm 3mm;width:33.3%">
        <div style="font-size:15pt;font-weight:800;color:{GOLD}">Owner view</div>
        <div style="font-size:8pt;color:#b9b6c8">every branch, one screen</div></td>
    </tr>
  </table>
  <div style="margin-top:12mm;font-size:9pt;color:#b9b6c8;line-height:1.8">
    Billing at the counter · live stock per branch · supplier bills with photo ·
    GST and profit reports · dues and collections · one dashboard for the owner
  </div>
  <div style="margin-top:10mm;font-size:9.5pt;color:{GOLD};font-weight:700">
    Plans from ₹4,999 per year · free 20-minute demo at your shop
  </div>
  <div class="foot">
    {DOMAIN} &nbsp;·&nbsp; {PHONE} &nbsp;·&nbsp; {EMAIL}<br>{ADDRESS}
  </div>
</div>"""


def facts_row() -> str:
    cells = "".join(f'<td><div class="n">{n}</div><div class="l">{label}</div></td>'
                    for n, label in PROOF)
    return f'<table class="facts"><tr>{cells}</tr></table>'


def plan_cards() -> str:
    cards = ""
    for plan in PLANS[:2]:
        hot = " hot" if plan.get("highlight") else ""
        pts = "".join(f"<li>{p}</li>" for p in plan["points"])
        setup = f'<div class="small muted">+ {plan["setup"]}</div>' if plan.get("setup") else ""
        cards += f"""
        <td style="width:50%"><div class="price-card{hot}">
          <div class="name">{plan['name']}</div>
          <div class="amount">{plan['price']}</div>
          <div class="small muted">{plan['period']} · {plan['who']}</div>
          {setup}
          <ul>{pts}</ul>
        </div></td>"""
    return f'<table class="cols"><tr>{cards}</tr></table>'


# ═════════════════════════════════════════════════════════════════════ brochure
def brochure() -> None:
    body = cover(
        "Product brochure",
        "One app for the whole shop.",
        "Billing · Stock · Purchase · Branches · GST · Accounts — made for optical "
        "retail in Varanasi.",
    )

    # 2 — the problem, in the owner's words
    body += page(f"""
      {head("What a shop actually deals with", "The problem")}
      <p>The shop runs on four things that never sit in one place: a bill book, a stock
      register, the owner's memory and a page of dues. Everything is correct until someone
      asks a simple question.</p>
      <table class="zebra">
        <thead><tr><th style="width:46%">The question</th><th>Where the answer lives today</th></tr></thead>
        <tbody>
          <tr><td>How much did Sigra sell today?</td><td>A cash box, a bill book, and a phone call</td></tr>
          <tr><td>Is this frame still in stock — in which branch?</td><td>Someone walks to the shelf and looks</td></tr>
          <tr><td>Who owes us money, and since when?</td><td>A page in a diary, sometimes two diaries</td></tr>
          <tr><td>What is the GST for this month?</td><td>The accountant rebuilds it from bills</td></tr>
          <tr><td>Did the evening cash match the bills?</td><td>It is checked the next morning</td></tr>
        </tbody>
      </table>
      <div class="note"><b>{PRODUCT}</b> puts all five answers in one app, on the phone the
      counter already has. One bill updates the stock, the day's total, the customer's dues
      and the GST figure at the same time — because they are one record, not four.</div>

      {head("Six things, done properly", "What you get")}
      <table class="cols">
        <tr>
          <td style="width:50%">
            <h3>Billing</h3><p class="small">GST and non-GST bills with your shop's name and
            GSTIN, thermal or A4. Advance orders, credit bills, returns and exchanges. Service
            lines for fitting and repair that never touch stock.</p>
            <h3>Stock</h3><p class="small">Every frame, lens, sunglass and solution counted per
            branch. Low-stock alerts, and transfers from Head Office to a branch with one
            action — both sides update.</p>
            <h3>Purchase</h3><p class="small">Supplier bills with the invoice photograph
            attached, cost price updated, payables tracked by supplier.</p>
          </td>
          <td style="width:50%">
            <h3>Reports</h3><p class="small">Day close, month, GST summary, profit per branch,
            best-selling models, staff-wise billing. Print or send on WhatsApp.</p>
            <h3>Accounts</h3><p class="small">Receivables and dues by customer, collections,
            expenses by head, cash in hand per counter.</p>
            <h3>Owner view</h3><p class="small">Every branch's sales, dues and stock on one
            screen, from anywhere, updated as bills are made.</p>
          </td>
        </tr>
      </table>

    """)

    # 3 — prices
    addons = "".join(f"<tr><td>{n}</td><td class='num'>{p}</td><td class='small muted'>{d}</td></tr>"
                     for n, p, d in ADDONS)
    body += page(f"""
      <div class="box dark" style="margin-bottom:6mm">
        <h3 style="margin-top:0">Built for the way a real shop works</h3>
        <table class="cols"><tr>
          <td style="width:50%;color:#dcdae8" class="small">
            <b style="color:{GOLD}">A bill is never lost.</b> The phone keeps the bill first,
            then sends it. Lose the network mid-bill and nothing disappears.<br><br>
            <b style="color:{GOLD}">No double billing.</b> A retried bill is recognised and
            not counted twice — tested with 200 bills sent at the same moment.
          </td>
          <td style="width:50%;color:#dcdae8" class="small">
            <b style="color:{GOLD}">Branches cannot see each other's books.</b> Each person's
            login only reaches what their role allows.<br><br>
            <b style="color:{GOLD}">Every action is recorded.</b> Who billed, who cancelled,
            who gave a discount, and when.
          </td>
        </tr></table>
      </div>
      {head("Prices, with nothing hidden", "The offer")}
      {plan_cards()}
      <h3>Optional, only if you need it</h3>
      <table class="zebra">
        <thead><tr><th>Add-on</th><th class="num">Price</th><th>What it covers</th></tr></thead>
        <tbody>{addons}</tbody>
      </table>
      <div class="box gold">
        <b>No per-bill charge. No per-user charge.</b> A busy day costs you the same as a
        quiet one. The yearly fee is the fee; you can leave at any renewal with your data in
        your hand.
      </div>
      {facts_row()}
      <p class="small muted">Those four facts are from our own test run before this
      brochure was printed: six branches billing at the same time, a 200-bill burst to
      check nothing is lost or counted twice, and 49 automatic checks of the rules
      (stock, roles, GST, dues). We will happily re-run them in front of you.</p>

      {head("How it starts — and what it asks of you", "Next steps")}
      <table class="zebra">
        <tbody>
          {''.join(f"<tr><td style='width:8mm' class='bold gold'>{n}</td><td style='width:26mm' class='bold'>{t}</td><td>{d}</td></tr>" for n, t, d in NEXT_STEPS)}
        </tbody>
      </table>
      <table class="cols"><tr>
        <td style="width:50%">
          <h3>What you need</h3>
          <ul class="small">
            <li>An Android phone at the counter (one you already own is fine)</li>
            <li>A working internet connection — 2G is enough</li>
            <li>A thermal printer (₹1,500) if you print bills, plus an A4 printer</li>
            <li>Your frame/lens list, or we type it in with you</li>
          </ul>
        </td>
        <td style="width:50%">
          <h3>What we do</h3>
          <ul class="small">
            <li>Load your catalogue, brands and rates</li>
            <li>Enter opening stock branch by branch</li>
            <li>Train the staff at the counter, in Hindi</li>
            <li>Take a nightly backup and check it</li>
          </ul>
        </td>
      </tr></table>
      <div class="warn"><b>Being straight with you:</b> this is software, not a magic
      accountant. It records what your staff enter. It needs a working internet line to show
      other branches live; if the line is down the counter keeps billing, and the day is sent
      when the line returns. We will tell you plainly what it cannot do before you pay.</div>
    """)

    # 4 — questions
    faq = "".join(f"<div class='clause'><div class='bold'>{q}</div><div class='small'>{a}</div></div>"
                  for q, a in FAQS)
    trust = "".join(f"<li>{t}</li>" for t in TRUST)
    body += page(f"""
      {head("Straight answers", "Questions owners ask")}
      {faq}
      <div class="box">
        <h3 style="margin-top:0">Our promises</h3>
        <ul class="small">{trust}</ul>
      </div>
      <div class="box dark" style="margin-top:6mm">
        <div class="hi" style="font-size:14pt;color:{GOLD}">देखना चाहेंगे?</div>
        <div style="font-size:10pt;margin-top:2mm">20 minutes at your shop, on your own
        frames and prices. No charge, no obligation.</div>
        <div style="margin-top:5mm;font-size:11pt;font-weight:700">{PHONE} &nbsp;·&nbsp; {WHATSAPP_TEXT}</div>
        <div style="font-size:9pt;color:#b9b6c8;margin-top:1mm">{DOMAIN}</div>
      </div>
      <p class="tiny muted" style="margin-top:6mm">
        {BRAND} · {ADDRESS} · {EMAIL} · Brochure edition, December 2026. Prices valid for 90
        days, then confirmed in writing. Figures from our internal test run are indicative of
        behaviour, not a guarantee of any particular sales result.</p>
    """)

    write(f"<html><head><meta charset='utf-8'><style>{PRINT_CSS}</style></head><body>{body}</body></html>",
          "brochure", "The-Ainak-Brochure.pdf")


WHATSAPP_TEXT = f"WhatsApp {PHONE}"


# ════════════════════════════════════════════════════════════════════ proposal
def proposal() -> None:
    body = cover(
        "Client proposal",
        "A billing and stock system\nfor your shop.",
        "Prepared for: <span class='blank' style='border-color:#555'>&nbsp;</span> &nbsp; "
        "Date: <span class='blank short' style='border-color:#555'>&nbsp;</span>",
    )

    body += page(f"""
      {head("What we understood", "Section 1")}
      <p>You run an optical retail business in and around {CITY}. Bills are written at the
      counter, stock is tracked by looking at the shelf, and the month's numbers are put
      together afterwards. When there is more than one shop, the owner depends on phone calls
      to know what happened today.</p>
      <p>The work below fixes exactly that — not a general "digital transformation".</p>

      <table class="zebra">
        <thead><tr><th style="width:40%">Today</th><th>With {PRODUCT}</th></tr></thead>
        <tbody>
          <tr><td>Bill written in a book, copied later</td><td>Bill printed from the phone; stock, dues and GST update together</td></tr>
          <tr><td>Stock known only by walking to the shelf</td><td>Live stock per branch, low-stock alerts, HO transfers</td></tr>
          <tr><td>Dues remembered or written on a page</td><td>Customer-wise dues, part payments, reminders</td></tr>
          <tr><td>Month-end GST rebuilt from bills</td><td>GST summary ready any day, by rate and branch</td></tr>
          <tr><td>Owner calls each branch for the day's figure</td><td>All branches on one screen, as it happens</td></tr>
          <tr><td>One shared password for everyone</td><td>Separate login per person, role-limited, with an audit trail</td></tr>
        </tbody>
      </table>

      {head("Scope of work", "Section 2")}
      <h3>Included</h3>
      <ul>
        <li>Software for billing, stock, purchase, transfers, dues, expenses and reports, on
            Android phones and a web screen at Head Office</li>
        <li>Catalogue setup: frames, lenses, coatings, sunglasses, solutions, brands and rates</li>
        <li>Opening stock entered branch by branch</li>
        <li>Staff training at the counter, in Hindi (about one hour per counter)</li>
        <li>Separate login for every person; owner dashboard for all branches</li>
        <li>Nightly automatic backup and a monthly restore check</li>
        <li>Support on WhatsApp during business hours</li>
      </ul>
      <h3>Not included (available separately, always quoted first)</h3>
      <ul class="small">
        <li>Accounting/Tally integration, e-invoicing with IRN/QR, e-way bills</li>
        <li>Printers, computers, routers, UPS or internet connection</li>
        <li>Data entry of historical bills older than the current financial year</li>
        <li>Custom reports not in the printed list — we quote before starting</li>
      </ul>
    """)

    body += page(f"""
      {head("Cost", "Section 3")}
      {plan_cards()}
      <h3>Also available</h3>
      <table class="zebra">
        <thead><tr><th>Add-on</th><th class="num">Price</th><th>What it covers</th></tr></thead>
        <tbody>{''.join(f"<tr><td>{n}</td><td class='num'>{p}</td><td class='small muted'>{d}</td></tr>" for n, p, d in ADDONS)}</tbody>
      </table>
      <div class="box">
        <b>Payment terms.</b> 50% on signing, 50% on go-live. Yearly fee from the go-live
        date, renewable annually. GST charged as applicable; invoice in your business name.
        No charge per bill, per user or per branch beyond the plan.
      </div>
      <h3>Timeline</h3>
      <table class="zebra">
        <thead><tr><th style="width:22mm">Day</th><th>What happens</th><th style="width:32mm">Whose side</th></tr></thead>
        <tbody>
          <tr><td class="bold">Day 0</td><td>Demo at your shop (20 minutes, no charge)</td><td>Us</td></tr>
          <tr><td class="bold">Day 1–2</td><td>Agreement signed, catalogue and price list collected</td><td>Both</td></tr>
          <tr><td class="bold">Day 3–5</td><td>Catalogue loaded, opening stock entered, one branch running free</td><td>Us</td></tr>
          <tr><td class="bold">Day 6</td><td>Staff training at the counter; phones and printer set up</td><td>Both</td></tr>
          <tr><td class="bold">Day 7</td><td>Go live on one branch; first night's backup checked</td><td>Us</td></tr>
          <tr><td class="bold">Day 8–14</td><td>Remaining branches switched at your pace</td><td>Both</td></tr>
          <tr><td class="bold">Day 30</td><td>Review call: what is working, what to change</td><td>Both</td></tr>
        </tbody>
      </table>

      {head("Your data, backups and leaving", "Section 4")}
      <ul class="small">
        <li>The data belongs to you. Any day, we export every bill, customer and stock record
            into one file for you.</li>
        <li>A backup is taken every night, kept for 30 days, and stored in two places. We test
            a restore once a month.</li>
        <li>If you stop, we give you the final export and delete our copy on written request.</li>
        <li>Access is per person. We never share one password between staff.</li>
      </ul>
      <div class="note"><b>What this system will not do:</b> it will not find customers for
      you, file your GST return, or correct entries that staff do not make. It is a record of
      what happens in your shop, kept accurately and available to you immediately.</div>

      <div class="sig">
        <h3>Acceptance</h3>
        <p class="small">To proceed, sign below and return one copy. This proposal, together
        with the service agreement, forms the contract.</p>
        <table><tr>
          <td>Client name &amp; signature<br><br><br>Date</td>
          <td>For {BRAND}<br><br><br>Date</td>
        </tr></table>
      </div>
    """)
    write(f"<html><head><meta charset='utf-8'><style>{PRINT_CSS}</style></head><body>{body}</body></html>",
          "proposal", "The-Ainak-Client-Proposal.pdf")


# ═════════════════════════════════════════════════════════════════ price sheet
def price_sheet() -> None:
    addons = "".join(f"<tr><td>{n}</td><td class='num bold'>{p}</td><td class='small muted'>{d}</td></tr>"
                     for n, p, d in ADDONS)
    cards = ""
    for plan in PLANS:
        hot = " hot" if plan.get("highlight") else ""
        pts = "".join(f"<li>{p}</li>" for p in plan["points"][:6])
        setup = f'<div class="small muted">+ {plan["setup"]}</div>' if plan.get("setup") else ""
        cards += f"""
        <td style="width:33.3%"><div class="price-card{hot}">
          <div class="name">{plan['name']}</div>
          <div class="amount" style="font-size:18pt">{plan['price']}</div>
          <div class="small muted">{plan['period']}</div>{setup}
          <div class="small muted" style="margin-top:2mm">{plan['who']}</div>
          <ul>{pts}</ul>
        </div></td>"""
    body = f"""
    <div style="display:flex;align-items:center;gap:4mm;margin-bottom:6mm">
      {eye(52)}
      <div>
        <div style="font-size:14pt;font-weight:800">{BRAND} — price sheet</div>
        <div class="small muted">{PRODUCT} · {PRODUCT_SUB} · December 2026</div>
      </div>
      <div class="right" style="margin-left:auto;font-size:8pt;color:#6d6a7c">
        {PHONE}<br>{DOMAIN}
      </div>
    </div>
    <table class="cols"><tr>{cards}</tr></table>
    <h3>Add-ons (only if needed)</h3>
    <table class="zebra">
      <thead><tr><th>Add-on</th><th class="num">Price</th><th>Notes</th></tr></thead>
      <tbody>{addons}</tbody>
    </table>
    <table class="cols"><tr>
      <td style="width:50%">
        <div class="box" style="margin:0">
          <b>Included in every plan</b>
          <ul class="small" style="margin-bottom:0">
            <li>Nightly backup, kept 30 days, two copies</li>
            <li>Separate login per person</li>
            <li>Hindi support on WhatsApp</li>
            <li>Free updates</li>
            <li>Data export any time</li>
          </ul>
        </div>
      </td>
      <td style="width:50%">
        <div class="box gold" style="margin:0">
          <b>Payment</b>
          <ul class="small" style="margin-bottom:0">
            <li>50% on signing, 50% on go-live</li>
            <li>Yearly fee renews on the go-live date</li>
            <li>GST extra as applicable</li>
            <li>No per-bill, per-user or hidden charge</li>
          </ul>
        </div>
      </td>
    </tr></table>
    <p class="tiny muted" style="margin-top:4mm">{BRAND} · {ADDRESS} · {EMAIL} ·
    Prices valid 90 days from the date above. This sheet is not a tax invoice.</p>
    """
    write(f"<html><head><meta charset='utf-8'><style>{PRINT_CSS}</style></head><body>{body}</body></html>",
          "price-sheet", "Digital-Duniya-Price-Sheet.pdf")


# ══════════════════════════════════════════════════════════════════ agreement
def agreement() -> None:
    def clause(n: int, title: str, text: str) -> str:
        return f"""<div class="clause"><span class="n">{n}.</span>
        <b>{title}.</b> <span class="small">{text}</span></div>"""

    clauses = [
        ("Definitions",
         "“Software” means the The Ainak application and the accompanying server software "
         "supplied by the Service Provider. “Client Data” means all bills, customer records, "
         "stock records and other information entered by the Client or its staff. “Services” "
         "means installation, configuration, training, hosting and support described in the "
         "annexure."),
        ("Licence",
         "The Service Provider grants the Client a non-exclusive, non-transferable licence to "
         "use the Software for the Client's own business during the Term. The Software is "
         "licensed, not sold. The Client shall not resell, sub-licence, rent, reverse "
         "engineer or copy the Software except for backup purposes."),
        ("Ownership of data",
         "All Client Data belongs to the Client. The Service Provider holds it only to provide "
         "the Services and shall not sell, share or use it for any other purpose. On written "
         "request, and in any case within 15 days of termination, the Service Provider shall "
         "supply the Client Data in a usable electronic format and thereafter delete its "
         "working copies, except copies required by law or retained in backups for a period "
         "not exceeding 90 days."),
        ("Backups",
         "The Service Provider shall take an automated backup of the Client Data at least once "
         "every 24 hours, retain backups for 30 days and store them in two separate locations. "
         "Backups are a protection against failure, not a substitute for the Client's own "
         "records. The Client may request a restore at any time."),
        ("Fees and payment",
         "The Client shall pay the licence fee and one-time setup fee stated in the annexure. "
         "Fifty percent is payable on signing and fifty percent on go-live. The yearly fee is "
         "payable in advance on each anniversary of the go-live date. Invoices are payable "
         "within 7 days. GST is charged as applicable."),
        ("Late payment",
         "If an invoice remains unpaid 15 days after the due date, the Service Provider may "
         "suspend access after giving 7 days' written notice. Access is restored on payment. "
         "Suspension does not affect the Client's right to an export of its data."),
        ("Term and renewal",
         "The Term begins on the go-live date and continues for 12 months. It renews for "
         "further 12-month terms unless either party gives 30 days' written notice before "
         "renewal. Fees for a renewal term may be revised with 60 days' notice."),
        ("Service levels",
         "The Service Provider shall use reasonable skill and care to keep the Software "
         "available during business hours and shall acknowledge support messages on WhatsApp "
         "within 4 business hours. No uptime percentage is guaranteed. Scheduled maintenance "
         "will be notified in advance where practicable."),
        ("Client responsibilities",
         "The Client shall provide a working internet connection and Android devices, ensure "
         "that each staff member uses their own login and keeps it confidential, enter data "
         "accurately, and inform the Service Provider promptly of any error, unauthorised "
         "access or device loss. The Client is responsible for statutory records, tax filings "
         "and the accuracy of GST rates, prices and stock it enters."),
        ("Acceptable use",
         "The Software shall not be used for any unlawful purpose, to store data the Client "
         "has no right to hold, or in a manner that interferes with other clients of the "
         "Service Provider."),
        ("Confidentiality",
         "Each party shall keep confidential the other's business information obtained under "
         "this agreement. This obligation continues for two years after termination."),
        ("Intellectual property",
         "The Software, its design, source code and trademarks remain the property of the "
         "Service Provider. The Client retains ownership of its own name, logo, and the "
         "content of its bills and records."),
        ("Third-party services",
         "The Services depend on third-party providers for internet connectivity, domain "
         "name resolution and server hosting. The Service Provider is not liable for failures "
         "of those providers, but shall use reasonable efforts to restore service and shall "
         "maintain backups as described in clause 4."),
        ("Limitation of liability",
         "The Service Provider's total liability under this agreement, whether in contract, "
         "tort or otherwise, shall not exceed the fees paid by the Client in the 12 months "
         "preceding the claim. The Service Provider is not liable for loss of profit, loss of "
         "business, or indirect or consequential loss. Nothing in this clause limits liability "
         "that cannot be limited by law."),
        ("No warranty of business outcome",
         "The Service Provider does not warrant that use of the Software will increase sales "
         "or profit. Figures or examples shown in demonstrations, brochures or proposals "
         "describe the Software's behaviour in tests and are not a promise of results."),
        ("Force majeure",
         "Neither party is liable for delay or failure caused by events beyond its reasonable "
         "control, including power failure, internet or telecom failure, natural events, "
         "strike, or government action."),
        ("Termination",
         "Either party may terminate for material breach that remains uncured 15 days after "
         "written notice. The Client may terminate at the end of a Term with 30 days' notice. "
         "Fees already paid for the current Term are not refundable except where the Service "
         "Provider terminates without cause, in which case the unexpired portion is refunded "
         "on a pro-rata basis."),
        ("Governing law and jurisdiction",
         "This agreement is governed by the laws of India. The courts at Varanasi, Uttar "
         "Pradesh have exclusive jurisdiction."),
        ("Notices and entire agreement",
         "Notices may be given on WhatsApp or email to the numbers and addresses in the "
         "annexure. This agreement with its annexure is the entire agreement and replaces any "
         "earlier discussion. Amendments must be in writing and signed by both parties."),
    ]

    body = f"""
    <div style="display:flex;align-items:center;gap:4mm;margin-bottom:5mm">
      {eye(48)}
      <div>
        <div style="font-size:13pt;font-weight:800">{BRAND} — service agreement</div>
        <div class="small muted">{PRODUCT} software licence, setup and support</div>
      </div>
    </div>
    <div class="box">
      <table style="margin:0">
        <tr><td style="width:34%;border:0" class="small muted">Service Provider</td>
            <td style="border:0"><b>{BRAND}</b>, proprietor Abhishek, {ADDRESS}<br>
            <span class="small">{EMAIL} · {PHONE}</span></td></tr>
        <tr><td class="small muted">Client</td>
            <td><span class="blank" style="min-width:80mm">&nbsp;</span></td></tr>
        <tr><td class="small muted">Client address</td>
            <td><span class="blank" style="min-width:80mm">&nbsp;</span></td></tr>
        <tr><td class="small muted">Client GSTIN</td>
            <td><span class="blank short">&nbsp;</span> &nbsp; Phone <span class="blank short">&nbsp;</span></td></tr>
        <tr><td class="small muted">Plan</td>
            <td><span class="cb"></span>Counter &nbsp;&nbsp; <span class="cb"></span>Multi-branch
            &nbsp;&nbsp; Branches: <span class="blank tiny">&nbsp;</span></td></tr>
        <tr><td class="small muted">Go-live date</td>
            <td><span class="blank short">&nbsp;</span> &nbsp; Date of signing
            <span class="blank short">&nbsp;</span></td></tr>
      </table>
    </div>
    <p class="small">This agreement is made between the parties named above. The Client agrees
    to the terms below and in the annexure, and the Service Provider agrees to supply the
    Services described.</p>
    {''.join(clause(i + 1, t, x) for i, (t, x) in enumerate(clauses))}
    """

    # annexure + signature page
    body += page(f"""
      {head("Annexure A — fees and services", "Commercials")}
      <table class="zebra">
        <thead><tr><th>Item</th><th class="num">Amount</th><th>When</th></tr></thead>
        <tbody>
          <tr><td>Licence fee — plan <span class="blank tiny">&nbsp;</span></td>
              <td class="num">₹<span class="blank tiny">&nbsp;</span></td><td>Yearly, in advance</td></tr>
          <tr><td>Setup and training (one-time)</td>
              <td class="num">₹<span class="blank tiny">&nbsp;</span></td><td>50% on signing, 50% on go-live</td></tr>
          <tr><td>Extra branches (<span class="blank tiny">&nbsp;</span> × ₹2,000)</td>
              <td class="num">₹<span class="blank tiny">&nbsp;</span></td><td>Yearly, in advance</td></tr>
          <tr><td>Add-ons (specify)</td>
              <td class="num">₹<span class="blank tiny">&nbsp;</span></td><td>Yearly, in advance</td></tr>
          <tr><td class="bold">GST</td><td class="num bold">As applicable</td><td>On invoice</td></tr>
          <tr><td class="bold">Total payable on signing</td><td class="num bold">₹<span class="blank tiny">&nbsp;</span></td><td>—</td></tr>
        </tbody>
      </table>
      <h3>Services included</h3>
      <ul class="small">
        <li>Software licence for the number of branches stated above, unlimited users and bills</li>
        <li>Catalogue and opening stock setup, staff training at the counter</li>
        <li>Automated nightly backup, 30-day retention, two locations</li>
        <li>Support on WhatsApp during business hours; bug fixes at no charge</li>
        <li>Data export on request, at any time</li>
      </ul>
      <h3>Not included</h3>
      <ul class="small">
        <li>Devices, printers, internet connection, UPS or electricity</li>
        <li>Tally/accounting integration, e-invoicing, e-way bills</li>
        <li>Data entry of historical records beyond the current financial year</li>
        <li>Custom reports or changes quoted separately and confirmed in writing</li>
      </ul>
      <div class="warn"><b>Client acknowledgement:</b> I have seen the demonstration, I
      understand what the Software does and does not do, and I understand that I am
      responsible for the accuracy of the data my staff enter and for my statutory filings.</div>

      <div class="sig">
        <p class="small">Signed by the parties on the date written below.</p>
        <table><tr>
          <td style="width:48%">For the Client<br><br><br>
              Name: <span class="blank short">&nbsp;</span><br><br>
              Signature &amp; stamp<br><br>Date: <span class="blank short">&nbsp;</span></td>
          <td style="width:4%"></td>
          <td style="width:48%">For {BRAND}<br><br><br>
              Name: <span class="blank short">&nbsp;</span><br><br>
              Signature &amp; stamp<br><br>Date: <span class="blank short">&nbsp;</span></td>
        </tr></table>
      </div>
      <p class="tiny muted" style="margin-top:8mm">Two copies signed, one kept by each party.
      This template is a commercial document prepared by the Service Provider; it is not legal
      advice, and the Service Provider may have it reviewed by a lawyer.</p>
    """)
    write(f"<html><head><meta charset='utf-8'><style>{PRINT_CSS}</style></head><body>{body}</body></html>",
          "agreement", "Service-Agreement-Template.pdf")


if __name__ == "__main__":
    print("documents:")
    brochure()
    proposal()
    price_sheet()
    agreement()
