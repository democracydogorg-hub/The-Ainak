"""WhatsApp graphics — square posts and a 9:16 status card, drawn on canvas.

Run:  python3 build_graphics.py
Out:  out/graphics/*.png   (1080×1080 and 1080×1920, ready to send)
"""
from __future__ import annotations

from brand import (BRAND, CYAN, DOMAIN, FEATURES, GOLD, GOLD_SOFT, GREEN, INK, INK_SOFT,
                   LINE, MUTED, OUT, PHONE, PLANS, PRODUCT, PRODUCT_SUB, PROOF, TEXT)
import canvas as cv

GFX = OUT / "graphics"
GFX.mkdir(parents=True, exist_ok=True)
W = H = 1080


def save(img, name: str):
    path = GFX / f"{name}.png"
    img.save(path, optimize=True)
    print(f"  {path.relative_to(OUT.parent)}  {path.stat().st_size // 1024} KB")


# ── 01 · what we do ─────────────────────────────────────────────────────────
def post_hello():
    img, d = cv.canvas(W, H)
    cv.logo(d, (72, 64), BRAND, f"{PRODUCT} · {PRODUCT_SUB}", size=52)

    y = 232
    d.text((72, y), "दुकान का पूरा हिसाब", font=cv.hindi(74), fill=TEXT)
    d.text((72, y + 92), "एक ऐप में।", font=cv.hindi(74), fill=GOLD)
    y += 210
    d.text((72, y), "Billing · Stock · Purchase · Reports · Accounts",
           font=cv.poppins(25, "Medium"), fill=MUTED)
    d.text((72, y + 40), "made for optical shops in Varanasi",
           font=cv.poppins(25), fill=MUTED)

    # feature chips, two columns
    cy = 560
    for i, (en, _, hi) in enumerate(FEATURES):
        col, row = i % 2, i // 2
        x = 72 + col * 476
        yy = cy + row * 74
        cv.rr(d, [x, yy, x + 456, yy + 60], 14, fill=INK_SOFT, outline=LINE)
        d.ellipse([x + 20, yy + 26, x + 30, yy + 36], fill=CYAN)
        d.text((x + 44, yy + 18), en, font=cv.poppins(21, "SemiBold"), fill=TEXT)
        en_w = d.textlength(en, font=cv.poppins(21, "SemiBold"))
        d.text((x + 58 + en_w, yy + 20), hi, font=cv.hindi(19, False), fill=MUTED)

    # call to action in the empty band
    ay = 800
    cv.rr(d, [72, ay, W - 72, ay + 96], 16, fill=INK_SOFT, outline=LINE)
    d.text((100, ay + 18), "फ्री डेमो — अपनी दुकान पर", font=cv.hindi(28), fill=TEXT)
    d.text((100, ay + 58), "No charge. Your frames, your prices. 20 minutes.",
           font=cv.poppins(17), fill=MUTED)
    pw, ph = cv.pill(d, (W - 300, ay + 26), f"WhatsApp  {PHONE}", cv.poppins(16, "Bold"))
    cv.rule(d, (72, 940), W - 144)
    d.text((72, 962), DOMAIN, font=cv.poppins(22, "Bold"), fill=TEXT)
    d.text((W - 72, 962), f"WhatsApp {PHONE}", font=cv.poppins(21), fill=MUTED, anchor="ra")
    save(img, "01-what-we-do")


# ── 02 · the problem ────────────────────────────────────────────────────────
def post_pain():
    img, d = cv.canvas(W, H)
    cv.logo(d, (72, 64), BRAND, f"{PRODUCT} · {PRODUCT_SUB}", size=46)

    d.text((72, 226), "सच्ची बात", font=cv.hindi(26), fill=GOLD)
    d.text((72, 272), "महीने के अंत में", font=cv.hindi(62), fill=TEXT)
    d.text((72, 348), "हिसाब मिलता है?", font=cv.hindi(62), fill=TEXT)

    pains = [("बिल कॉपी में", "Bills in a carbon book"),
             ("स्टॉक याद में", "Stock in someone's memory"),
             ("हिसाब सिर में", "Accounts in your head"),
             ("उधार कहीं और", "Dues on a loose page")]
    y = 470
    for hi, en in pains:
        d.line([72, y, W - 72, y], fill=LINE, width=1)
        cxx, cyy = 90, y + 36
        d.ellipse([cxx - 17, cyy - 17, cxx + 17, cyy + 17], fill="#3a1a1c")
        d.line([cxx - 7, cyy - 7, cxx + 7, cyy + 7], fill="#ff8f8f", width=3)
        d.line([cxx + 7, cyy - 7, cxx - 7, cyy + 7], fill="#ff8f8f", width=3)
        d.text((132, y + 14), hi, font=cv.hindi(34), fill=TEXT)
        d.text((132, y + 62), en, font=cv.poppins(19), fill=MUTED)
        y += 100

    cv.grad_box(d, [72, 872, W - 72, 992], GOLD, GOLD_SOFT, r=18)
    d.text((100, 896), "अब सब एक जगह —", font=cv.hindi(34), fill=INK)
    d.text((100, 940), "दुकान से लेकर मालिक तक।", font=cv.hindi(34), fill=INK)
    save(img, "02-the-problem")


# ── 03 · price ──────────────────────────────────────────────────────────────
def post_price():
    img, d = cv.canvas(W, H)
    cv.logo(d, (72, 56), BRAND, f"{PRODUCT} · {PRODUCT_SUB}", size=46)

    d.text((72, 200), "साल भर का", font=cv.hindi(52), fill=TEXT)
    d.text((72 + d.textlength("साल भर का ", font=cv.hindi(52)), 200), "एक ही दाम।",
           font=cv.hindi(52), fill=GOLD)
    d.text((72, 264), "No per-bill charge · No per-user charge",
           font=cv.poppins(20), fill=MUTED)

    cards = [PLANS[0], PLANS[1]]
    cw, gap = 456, 24
    for i, plan in enumerate(cards):
        x = 72 + i * (cw + gap)
        hot = bool(plan.get("highlight"))
        top, bottom = 330, 900
        if hot:
            cv.grad_box(d, [x, top, x + cw, bottom], "#2a2413", "#171614", r=20)
            cv.rr(d, [x, top, x + cw, bottom], 20, outline=GOLD, width=2)
        else:
            cv.rr(d, [x, top, x + cw, bottom], 20, fill=INK_SOFT, outline=LINE, width=1)
        if hot:
            f = cv.poppins(14, "Bold")
            w = d.textlength("POPULAR", font=f) + 28
            cv.rr(d, [x + cw - w - 20, top + 18, x + cw - 20, top + 48], 15, fill=GOLD)
            d.text((x + cw - w - 6, top + 24), "POPULAR", font=f, fill=INK)
        d.text((x + 28, top + 28), plan["name"].upper(), font=cv.poppins(15, "Bold"),
               fill=MUTED, spacing=1.5)
        d.text((x + 28, top + 56), plan["price"], font=cv.poppins(46, "ExtraBold"),
               fill=GOLD if hot else TEXT)
        d.text((x + 28, top + 118), plan["period"], font=cv.poppins(17), fill=MUTED)
        d.text((x + 28, top + 144), plan["who"], font=cv.poppins(15), fill=MUTED)
        if plan.get("setup"):
            d.text((x + 28, top + 168), "+ " + plan["setup"], font=cv.poppins(14), fill=CYAN)
        d.line([x + 28, top + 196, x + cw - 28, top + 196], fill=LINE, width=1)
        yy = top + 216
        for point in plan["points"][:6]:
            cv.tick(d, (x + 28, yy + 4), 16)
            for line in cv.wrap(d, point, cv.poppins(17), cw - 90):
                d.text((x + 54, yy), line, font=cv.poppins(17), fill=TEXT)
                yy += 24
            yy += 14

    cy = 924
    cv.rr(d, [72, cy, W - 72, 1012], 16, fill=INK_SOFT, outline=LINE)
    d.text((100, cy + 18), "पहले डेमो, फिर फैसला", font=cv.hindi(26), fill=TEXT)
    d.text((100, cy + 56), "20-min demo at your shop · 5-day free trial",
           font=cv.poppins(17), fill=MUTED)
    d.text((W - 100, cy + 20), "WhatsApp", font=cv.poppins(17, "Bold"), fill=GOLD, anchor="ra")
    d.text((W - 100, cy + 46), PHONE, font=cv.poppins(19), fill=TEXT, anchor="ra")
    save(img, "03-price")


# ── 04 · all branches ───────────────────────────────────────────────────────
def post_branches():
    img, d = cv.canvas(W, H)
    cv.logo(d, (72, 56), BRAND, f"{PRODUCT} · {PRODUCT_SUB}", size=46)

    d.text((72, 200), "हर ब्रांच,", font=cv.hindi(58), fill=TEXT)
    d.text((72, 272), "एक स्क्रीन पर।", font=cv.hindi(58), fill=GOLD)
    cv.para(d, (72, 356), "Sales, dues and stock from every branch, on your phone, "
                         "as they happen.", cv.poppins(20), MUTED, max_w=620)

    top, bottom = 440, 730
    cv.rr(d, [72, top, W - 72, bottom], 18, fill=INK_SOFT, outline=LINE)
    d.text((100, top + 22), "BRANCH", font=cv.poppins(13, "Bold"), fill=MUTED, spacing=1.2)
    d.text((W - 100, top + 22), "TODAY", font=cv.poppins(13, "Bold"), fill=MUTED, anchor="ra")
    rows = [("Sigra", "₹38,450", "+12%"), ("Naria", "₹26,900", "+4%"),
            ("Ashok Vihar", "₹19,200", "−3%"), ("Jaitpura", "₹31,100", "+9%")]
    y = top + 56
    for name, sales, delta in rows:
        d.text((100, y), name, font=cv.poppins(20, "Medium"), fill=TEXT)
        d.text((W - 210, y + 2), delta, font=cv.poppins(15),
               fill=GREEN if delta.startswith("+") else "#ff8f8f", anchor="ra")
        d.text((W - 100, y), sales, font=cv.poppins(20, "Bold"), fill=TEXT, anchor="ra")
        d.line([100, y + 40, W - 100, y + 40], fill=LINE, width=1)
        y += 48
    d.text((100, bottom - 52), "Total today", font=cv.poppins(21, "Bold"), fill=TEXT)
    d.text((W - 100, bottom - 52), "₹1,15,650", font=cv.poppins(23, "ExtraBold"),
           fill=GOLD, anchor="ra")

    # proof strip
    sx, sw = 72, (W - 144) // 4
    cv.rr(d, [72, 762, W - 72, 930], 16, fill=INK_SOFT, outline=LINE)
    for i, (num, label) in enumerate(PROOF):
        cx = sx + i * sw + sw // 2
        d.text((cx, 786), num, font=cv.poppins(34, "ExtraBold"), fill=GOLD, anchor="ma")
        for j, line in enumerate(cv.wrap(d, label, cv.poppins(13), sw - 24)):
            d.text((cx, 832 + j * 18), line, font=cv.poppins(13), fill=MUTED, anchor="ma")

    d.text((W // 2, 962), DOMAIN, font=cv.poppins(20, "Bold"), fill=TEXT, anchor="ma")
    d.text((W // 2, 996), f"WhatsApp {PHONE}", font=cv.poppins(18), fill=MUTED, anchor="ma")
    save(img, "04-all-branches")


# ── 05 · story / status (9:16) ──────────────────────────────────────────────
def story():
    SMALL_W, SMALL_H = 1080, 1920
    img, d = cv.canvas(SMALL_W, SMALL_H)
    cv.eye(d, SMALL_W // 2, 250, 90)
    d.text((SMALL_W // 2, 380), "THE AINAK", font=cv.poppins(34, "Bold"), fill=GOLD,
           anchor="ma", spacing=4)
    d.text((SMALL_W // 2, 430), "OPTICAL RETAIL ERP", font=cv.poppins(19), fill=MUTED,
           anchor="ma", spacing=3)

    y = 620
    for line, colour in (("बिल बनाओ।", TEXT), ("स्टॉक देखो।", TEXT), ("हिसाब मिलाओ।", GOLD)):
        d.text((SMALL_W // 2, y), line, font=cv.hindi(76), fill=colour, anchor="ma")
        y += 108
    d.text((SMALL_W // 2, y + 50), "Billing · Stock · GST · Branches",
           font=cv.poppins(24), fill=MUTED, anchor="ma")
    d.text((SMALL_W // 2, y + 92), "One app. Every counter.",
           font=cv.poppins(24), fill=MUTED, anchor="ma")

    cv.grad_box(d, [90, 1620, SMALL_W - 90, 1748], GOLD, GOLD_SOFT, r=20)
    d.text((SMALL_W // 2, 1648), "फ्री डेमो — आपकी दुकान पर", font=cv.hindi(30),
           fill=INK, anchor="ma")
    d.text((SMALL_W // 2, 1696), PHONE, font=cv.poppins(24, "Bold"), fill=INK, anchor="ma")
    d.text((SMALL_W // 2, 1790), DOMAIN, font=cv.poppins(22, "Medium"), fill=MUTED, anchor="ma")
    save(img, "05-status-story")


if __name__ == "__main__":
    print("graphics:")
    post_hello()
    post_pain()
    post_price()
    post_branches()
    story()
