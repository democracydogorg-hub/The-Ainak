"""The Ainak — site content, one source of truth.

Everything the browser shows is here: brand lines, branches, services, frames,
doctors, the software pitch. Build with `python3 build_site.py`.

Branches and doctors below are launch placeholders — replace the addresses,
phone numbers and names with the real ones before the domain goes live.
"""
from __future__ import annotations

BRAND = "The Ainak"
DOMAIN = "theainak.in"
SITE = "https://theainak.in"
TAGLINE = "Vision, beyond the frame."
TAGLINE_HI = "आँख से आगे।"
LINES = [
    "Eye testing by qualified optometrists",
    "Three branches across Varanasi",
    "The Ainak EMS — retail software, built here, running here",
]

PHONE = "+91 98765 43210"
PHONE_RAW = "919876543210"
WHATSAPP = f"https://wa.me/{PHONE_RAW}"
EMAIL = "hello@theainak.in"
ADDRESS_CITY = "Varanasi, Uttar Pradesh"
HOURS = "Mon–Sat · 10:00 – 20:30 · Sunday 11:00 – 17:00"

# ── branches (replace with real addresses/phones/maps) ───────────────────────
BRANCHES = [
    {
        "slug": "godowlia",
        "name": "Godowlia",
        "label": "The flagship",
        "address": "Godowlia Crossing, Varanasi 221001",
        "phone": PHONE,
        "hours": HOURS,
        "map": "https://www.google.com/maps?q=Godowlia,+Varanasi&output=embed",
        "note": "Eye testing seven days · frame studio · lens lab on site",
        "image": "hero-interior",
    },
    {
        "slug": "sigra",
        "name": "Sigra",
        "label": "Family branch",
        "address": "Sigra Main Road, near IP Mall, Varanasi 221010",
        "phone": PHONE,
        "hours": HOURS,
        "map": "https://www.google.com/maps?q=Sigra,+Varanasi&output=embed",
        "note": "Kid's eyewear · contact lens fitting · evening appointments",
        "image": "eyewear-still",
    },
    {
        "slug": "lanka",
        "name": "Lanka",
        "label": "Campus branch",
        "address": "Lanka, near BHU gate, Varanasi 221005",
        "phone": PHONE,
        "hours": HOURS,
        "map": "https://www.google.com/maps?q=Lanka,+Varanasi&output=embed",
        "note": "Computer-vision checks · student packages · same-day glasses",
        "image": "storefront",
    },
]

# ── services ────────────────────────────────────────────────────────────────
SERVICES = [
    ("eye-testing", "Eye testing", "Comprehensive refraction",
     "An optometrist checks your vision, eye pressure and eye health — not just the numbers. "
     "30 minutes, no booking fee, and the prescription is yours to keep.",
     ["Dry and wet refraction", "Children from age 4", "Eye pressure & routine health check",
      "Prescription on WhatsApp or print"], "exam-room"),
    ("lenses", "Lenses", "Single vision to progressive",
     "Lenses cut in our own lab and fitted to your face, so the first week is comfortable — "
     "not a week of headaches.",
     ["Anti-glare & blue-light coats", "Progressive lenses with fitting guidance",
      "High-index for thin frames", "Scratch warranty in writing"], "lens"),
    ("frames", "Frames & sunglasses", "Chosen, not sold",
     "We fit to your face width, bridge and prescription, then show you frames that will "
     "actually suit you — brands and local makers side by side.",
     ["30+ brands, 400+ frames in store", "Titanium, acetate, TR90, rimless",
      "Prescription sunglasses", "Adjustments free, forever"], "eyewear-still"),
    ("contact-lenses", "Contact lenses", "Fitted, not just sold",
     "A proper trial, a cleanliness routine you understand, and a follow-up two weeks later.",
     ["Soft & toric trials", "Keratoconus fitting", "Solution & hygiene guidance",
      "Replacement reminders"], "storefront"),
    ("children", "Children's vision", "A soft start",
     "Play-based tests for young children, impact-safe frames and lenses that survive school.",
     ["Screening from age 4", "Myopia control advice", "Impact-resistant lenses",
      "Comfortable frames for small faces"], "exam-room"),
    ("repairs", "Repairs & care", "Small things, done now",
     "A screw, a nose pad, a bent hinge — walk in, we fix it while you wait.",
     ["Ultrasonic cleaning", "Nose pads & temple tips", "Frame alignment",
      "Same-day when the part is in stock"], "lens"),
]

# ── frames catalogue (representative; replace with real inventory) ───────────
BRANDS = ["Ray-Ban", "Vogue", "Titan Eye+", "Vincent Chase", "Fastrack", "Carrera",
          "Tommy Hilfiger", "Polaroid", "Lenskart", "Local artisans"]

FRAMES = [
    ("Aviator · gold", "Ray-Ban", "Sunglasses", 6490, "metal"),
    ("Round thin · titanium", "Local artisans", "Eyeglasses", 3200, "metal"),
    ("Wayfarer · tortoise", "Ray-Ban", "Eyeglasses", 5490, "acetate"),
    ("Cat-eye · rose", "Vogue", "Eyeglasses", 2890, "acetate"),
    ("Rectangle · matte black", "Titan Eye+", "Eyeglasses", 1990, "tr90"),
    ("Slim hexagon · silver", "Vincent Chase", "Eyeglasses", 1490, "metal"),
    ("Square · charcoal", "Carrera", "Sunglasses", 7990, "acetate"),
    ("Half-rim · blue", "Fastrack", "Eyeglasses", 1290, "tr90"),
    ("Rimless · clear", "Tommy Hilfiger", "Eyeglasses", 8990, "rimless"),
    ("Polarised sport", "Polaroid", "Sunglasses", 3490, "tr90"),
]
FRAME_FILTERS = ["All", "Eyeglasses", "Sunglasses", "Titanium", "Acetate"]

# ── team / optometrists ─────────────────────────────────────────────────────
TEAM = [
    ("Optometrist", "Chief optometrist", "15 years · paediatric refraction",
     "Leads the testing room at Godowlia. Believes a prescription is a medical decision, "
     "not a sales opportunity.", "AN"),
    ("Optometrist", "Contact lens specialist", "9 years · keratoconus fitting",
     "Fits every lens as if it were her own eye — trials, teaching, and a follow-up call "
     "two weeks later.", "RS"),
    ("Dispensing optician", "Frame fitting", "12 years · progressive lenses",
     "The person who looks at your face before the frame. 400 frames, one right answer.",
     "MK"),
]

# ── software: The Ainak EMS ─────────────────────────────────────────────────
EMS_NAME = "The Ainak EMS"
EMS_KICKER = "Built in this shop, for shops like this"
EMS_HEADLINE = "The software behind the counter is ours."
EMS_SUB = (
    "We could not find billing software that understood an optical shop — prescriptions, "
    "frame stock across branches, lens orders, GST and a hundred small things. So we built "
    "it, and now every Ainak counter runs on it."
)
EMS_POINTS = [
    ("Billing that fits optics", "Prescription on the bill, lens + frame + fitting as separate "
     "lines, GST and non-GST, thermal or A4, advance and credit bills."),
    ("Live stock across branches", "A frame sold at Sigra disappears from Lanka's shelf the "
     "same minute. Transfers from Head Office in one action."),
    ("Prescriptions that stay", "Every eye test is stored against the customer, with the "
     "optometrist's name — so the next pair starts from history, not from zero."),
    ("One dashboard for the owner", "Today's sales, dues, stock alerts and branch comparison, "
     "on a phone, updated as bills are made."),
    ("Works when the line drops", "The bill is saved on the counter device first, then sent. "
     "Nothing is lost mid-bill."),
    ("Roles and audit", "Every person has their own login. Who billed, who discounted, who "
     "cancelled — all recorded."),
]
EMS_PROOF = [
    ("3", "branches running on it today"),
    ("200", "bills saved in a simultaneous-burst test"),
    ("49", "automatic checks on the rules"),
    ("0", "bills lost or double-counted"),
]
EMS_FACTS = [
    ("Billing & GST", "Thermal + A4, GST and non-GST, returns, advance orders"),
    ("Eye test records", "Prescription history per customer, optometrist-wise"),
    ("Stock & transfers", "Per branch, low-stock alerts, HO transfers"),
    ("Dues & collections", "Customer-wise balance, part payments, reminders"),
    ("Reports", "Day, month, GST summary, profit, best sellers"),
    ("Offline-first", "Queued on the device, retried when the network returns"),
]

# ── journal / notes ─────────────────────────────────────────────────────────
JOURNAL = [
    ("Why we built our own billing software", "software",
     "Off-the-shelf billing software is made for shops that sell boxes. An optical shop sells "
     "a prescription, a frame, a lens and a fitting — four things that have to stay connected "
     "for years. Nothing we tried kept them together, so we wrote ours.",
     "8 min read"),
    ("Progressive lenses: the first week", "lenses",
     "Most people who hate their new progressive lenses were fitted badly, not given the "
     "wrong lens. What to expect day by day, and when to come back.",
     "5 min read"),
    ("Screen time and children's eyes", "children",
     "The 20-20-20 rule, honest expectations about blue-light coatings, and the one sign "
     "that means you should get a test this month rather than next year.",
     "6 min read"),
]

# ── trust / promises ────────────────────────────────────────────────────────
PROMISES = [
    ("Tested, then advised", "We will tell you when you do not need new glasses. It costs us "
     "a sale and keeps you as a customer for twenty years."),
    ("Prices on the shelf", "Every frame has its price. Every lens has its price. No "
     "\u201clet me check with the sir\u201d."),
    ("Your prescription is yours", "Ask for it and we hand it over — printed, or on WhatsApp, "
     "whether or not you buy the glasses here."),
    ("Free adjustments, forever", "Bring any frame from us, any time, for alignment and "
     "cleaning. No charge, no appointment."),
]

STATS = [("3", "branches in Varanasi"), ("18,000+", "eye tests done"),
         ("400+", "frames in store"), ("7", "days a week")]
