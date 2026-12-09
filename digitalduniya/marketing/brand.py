"""Digital Duniya — brand system, one source of truth.

Every ad, brochure and PDF in this kit is generated from this file, so changing
a price or a phone number here changes it everywhere. Run `python3 build.py`.
"""
from __future__ import annotations

import pathlib

HERE = pathlib.Path(__file__).resolve().parent
FONTS = HERE / "fonts"
OUT = HERE / "out"

# ── identity ────────────────────────────────────────────────────────────────
BRAND = "Digital Duniya"
TAGLINE = "Software that runs the shop."
TAGLINE_HI = "दुकान चलाए, आप नहीं।"
DOMAIN = "digitalduniya.site"
SITE = "https://" + DOMAIN
PRODUCT = "The Ainak"
PRODUCT_SUB = "Optical Retail ERP"
CITY = "Varanasi"
MAKER = "Abhishek · Digital Duniya"

# ── contact (edit these) ────────────────────────────────────────────────────
PHONE = "+91 00000 00000"          # ← replace with the real WhatsApp number
PHONE_RAW = "910000000000"         # digits only, for wa.me links
EMAIL = "hello@digitalduniya.site"
WHATSAPP_LINK = f"https://wa.me/{PHONE_RAW}?text=Namaste%2C%20mujhe%20The%20Ainak%20ka%20demo%20chahiye"
ADDRESS = "Godowlia, Varanasi, Uttar Pradesh"

# ── colours ─────────────────────────────────────────────────────────────────
INK = "#0d0d14"
INK_SOFT = "#15151f"
CARD = "#1b1b27"
LINE = "#2c2c3d"
GOLD = "#f5b921"
GOLD_SOFT = "#ffd97a"
CYAN = "#4fd1c5"
GREEN = "#38a169"
RED = "#e53e3e"
TEXT = "#eceaf3"
MUTED = "#9a97ad"
PAPER = "#ffffff"
PAPER_SOFT = "#f6f4ef"

# ── the offer (single source of truth for every document) ────────────────────
PLANS = [
    {
        "name": "Counter",
        "who": "One shop · one or two counters",
        "price": "₹4,999",
        "period": "per year",
        "setup": "₹2,000 one-time",
        "points": [
            "GST and non-GST bills, thermal + A4 print",
            "Stock with frames, lenses, sunglasses, solutions",
            "Day report and cash summary on the phone",
            "Customer and prescription records",
            "Nightly backup included",
            "Hindi support on WhatsApp",
        ],
    },
    {
        "name": "Multi-branch",
        "who": "2–6 branches with a Head Office",
        "price": "₹14,999",
        "period": "per year",
        "setup": "₹5,000 one-time",
        "highlight": True,
        "points": [
            "Everything in Counter, for every branch",
            "HO to branch stock transfers with one click",
            "Owner dashboard: all branches, live",
            "Separate login for every person, role-limited",
            "Purchase bills with supplier invoice photo",
            "GST, day, month and profit reports",
            "Dues, credit bills and payment collection",
        ],
    },
    {
        "name": "Setup & Training",
        "who": "One-time, every client",
        "price": "₹2,000–5,000",
        "period": "one-time",
        "setup": "",
        "points": [
            "Catalogue load: frames, lenses, brands, rates",
            "Opening stock at each branch",
            "Staff training at the counter, in Hindi",
            "Phones and printer set up before we leave",
        ],
    },
]

ADDONS = [
    ("Extra branch", "₹2,000 / year", "7th branch and beyond"),
    ("WhatsApp bill to customer", "₹1,000 / year", "PDF bill on the customer's WhatsApp"),
    ("AMC + priority support", "₹2,000 / year", "Same-day answer, updates, backup check"),
    ("Data migration", "₹1,500 one-time", "Existing Excel/Tally customer list, opening stock"),
]

FEATURES = [
    ("Billing", "GST bills with your logo, thermal or A4, credit and advance bills, returns", "बिलिंग"),
    ("Stock", "Live stock at every branch, low-stock alerts, transfers from HO", "स्टॉक"),
    ("Purchase", "Supplier bills with invoice photo, cost updates, payables", "खरीद"),
    ("Reports", "Day, month, GST summary, profit per branch, best sellers", "रिपोर्ट"),
    ("Accounts", "Receivables, dues, collections, expenses, cash in hand", "हिसाब"),
    ("Owner view", "Every branch on one screen, from anywhere", "मालिक"),
]

PROOF = [
    ("6", "branches handled in one live test"),
    ("200", "bills saved in a simultaneous-burst test"),
    ("49", "automatic checks passed"),
    ("0", "bills lost or double-counted"),
]

TRUST = [
    "Your data stays yours — export any time, in one file",
    "Daily automatic backup, two copies, restore tested",
    "Works on the phone you already have",
    "Hindi support on WhatsApp, by the person who built it",
    "No per-bill charge. No per-user charge. Ever.",
]

FAQS = [
    ("Do I need new hardware?",
     "No. The app runs on an Android phone you already use. A ₹1,500 thermal printer "
     "and a normal A4 printer are all a counter needs."),
    ("What if the internet stops?",
     "The app keeps the bill on the phone and sends it the moment the line returns. "
     "Nothing is lost. For a shop with frequent cuts we add a UPS and a 4G backup line."),
    ("Who owns my data?",
     "You do. Every bill, customer and stock record can be exported in one file, any day, "
     "without asking us. If you stop using the software, you keep the data."),
    ("Will my staff find it difficult?",
     "The counter screen is built for a busy shop: search the frame, add lens and coating, "
     "print. Training is at your counter, in Hindi, and takes about an hour."),
    ("Can I see all my branches?",
     "Yes. The owner dashboard shows every branch's sales, dues and stock as they happen, "
     "and you can open it on any phone."),
    ("Is there any hidden charge?",
     "No. The yearly fee is the fee. Extra branches, WhatsApp bills and AMC are listed in "
     "the price sheet, and nothing else is charged."),
]

NEXT_STEPS = [
    ("1", "Demo", "20 minutes at your shop, on your own frames and prices. No charge."),
    ("2", "Trial", "We load your catalogue and opening stock and run one branch for 5 days free."),
    ("3", "Go live", "Training at the counter, then all branches, on a day you choose."),
    ("4", "Support", "WhatsApp support, nightly backup, and a review call after one month."),
]


# ── css helpers ─────────────────────────────────────────────────────────────
def font_faces() -> str:
    faces = [
        ("Poppins", "Poppins-Regular.ttf", 400),
        ("Poppins", "Poppins-Medium.ttf", 500),
        ("Poppins", "Poppins-SemiBold.ttf", 600),
        ("Poppins", "Poppins-Bold.ttf", 700),
        ("Poppins", "Poppins-ExtraBold.ttf", 800),
        ("NotoDev", "NotoSansDevanagari-Regular.ttf", 400),
        ("NotoDev", "NotoSansDevanagari-Bold.ttf", 700),
    ]
    out = []
    for family, filename, weight in faces:
        out.append(
            f"@font-face{{font-family:'{family}';font-weight:{weight};"
            f"src:url('file://{FONTS / filename}');}}"
        )
    return "\n".join(out)


BASE_CSS = f"""
{font_faces()}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{font-family:'Poppins','NotoDev','DejaVu Sans',sans-serif;color:{TEXT};
     background:{INK};-webkit-font-smoothing:antialiased}}
.hi{{font-family:'NotoDev','Poppins',sans-serif}}
.gold{{color:{GOLD}}} .cyan{{color:{CYAN}}} .muted{{color:{MUTED}}}
a{{color:inherit;text-decoration:none}}
"""

EYE_SVG = f"""<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg">
  <circle cx="50" cy="50" r="46" fill="{INK}"/>
  <circle cx="50" cy="50" r="46" fill="none" stroke="{GOLD}" stroke-width="4"/>
  <circle cx="50" cy="50" r="30" fill="none" stroke="{CYAN}" stroke-width="3" opacity=".55"/>
  <circle cx="50" cy="50" r="16" fill="{GOLD}"/>
  <circle cx="50" cy="50" r="7" fill="{INK}"/>
  <circle cx="44" cy="44" r="3.2" fill="#fff" opacity=".85"/>
</svg>"""


def eye(size: int = 64) -> str:
    return f'<div style="width:{size}px;height:{size}px">{EYE_SVG}</div>'


def logo_row(size: int = 48, dark: bool = True) -> str:
    name_colour = TEXT if dark else INK
    return f"""
    <div style="display:flex;align-items:center;gap:12px">
      {eye(size)}
      <div>
        <div style="font-weight:800;font-size:{int(size*0.42)}px;letter-spacing:-.3px;
                    color:{name_colour};line-height:1.1">{BRAND}</div>
        <div style="font-size:{int(size*0.24)}px;color:{MUTED};letter-spacing:.4px">
          {PRODUCT} · {PRODUCT_SUB}</div>
      </div>
    </div>"""
