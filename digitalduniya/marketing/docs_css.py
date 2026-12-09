"""Print CSS shared by every PDF in the kit.

WeasyPrint renders this to real A4 pages with page numbers — no screenshots, so
the text stays selectable and searchable (important for a client document).
"""
from __future__ import annotations

from brand import (ADDONS, BRAND, CITY, CYAN, DOMAIN, EMAIL, GOLD, GREEN, INK, INK_SOFT, LINE,
                   MUTED, PHONE, PAPER, PAPER_SOFT, PRODUCT, PRODUCT_SUB, TEXT, font_faces)

PRINT_CSS = f"""
{font_faces()}

@page {{
  size: A4;
  margin: 18mm 16mm 20mm 16mm;
  @bottom-left {{
    content: "{BRAND} · {DOMAIN} · {PHONE}";
    font-family: 'Poppins'; font-size: 7.5pt; color: #8b8898;
  }}
  @bottom-right {{
    content: counter(page) " / " counter(pages);
    font-family: 'Poppins'; font-size: 7.5pt; color: #8b8898;
  }}
}}
@page cover {{
  margin: 0;
  background: {INK};
  @bottom-left {{ content: ""; }}
  @bottom-right {{ content: ""; }}
}}

* {{ box-sizing: border-box; }}
body {{
  font-family: 'Poppins', 'NotoDev', 'DejaVu Sans', sans-serif;
  font-size: 9.6pt; line-height: 1.55; color: #1a1a22; margin: 0;
}}
h1, h2, h3, h4 {{ margin: 0; line-height: 1.2; letter-spacing: -.2pt; }}
h1 {{ font-size: 21pt; font-weight: 800; }}
h2 {{ font-size: 14pt; font-weight: 700; color: {INK};
      margin: 0 0 3mm 0; padding-bottom: 2mm; border-bottom: 1.2pt solid {GOLD}; }}
h3 {{ font-size: 11pt; font-weight: 700; margin: 5mm 0 1.5mm 0; }}
p {{ margin: 0 0 3mm 0; }}
ul {{ margin: 0 0 3mm 0; padding-left: 5mm; }}
li {{ margin-bottom: 1.2mm; }}
.hi {{ font-family: 'NotoDev', 'Poppins', sans-serif; }}
.muted {{ color: #6d6a7c; }}
.small {{ font-size: 8.4pt; }}
.tiny {{ font-size: 7.4pt; }}
.gold {{ color: #b07d05; }}
.bold {{ font-weight: 700; }}
.center {{ text-align: center; }}
.right {{ text-align: right; }}
.page {{ page-break-after: always; }}
.page:last-child {{ page-break-after: auto; }}

/* cover */
.cover {{
  page: cover; height: 297mm; padding: 26mm 20mm; color: {TEXT};
  background:
    radial-gradient(120mm 90mm at 100% 0%, rgba(245,185,33,.18), transparent 60%),
    radial-gradient(110mm 80mm at 0% 100%, rgba(79,209,197,.15), transparent 60%),
    {INK};
}}
.cover .mark-row {{ display: flex; align-items: center; gap: 4mm; }}
.cover h1 {{ font-size: 30pt; color: {TEXT}; margin-top: 30mm; }}
.cover .sub {{ font-size: 12pt; color: #b9b6c8; margin-top: 4mm; line-height: 1.55; }}
.cover .band {{ margin-top: 12mm; border-left: 2pt solid {GOLD}; padding-left: 5mm; }}
.cover .foot {{ position: absolute; bottom: 22mm; left: 20mm; right: 20mm;
                font-size: 8.5pt; color: #9a97ad; }}

/* tables */
table {{ width: 100%; border-collapse: collapse; margin: 0 0 4mm 0; }}
th, td {{ text-align: left; padding: 2.2mm 2.6mm; border-bottom: 0.6pt solid #e2e0da;
          vertical-align: top; }}
th {{ background: {PAPER_SOFT}; font-size: 8pt; text-transform: uppercase;
      letter-spacing: .5pt; color: #55525f; font-weight: 700; }}
tr {{ page-break-inside: avoid; }}
td.num {{ text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }}
.zebra tbody tr:nth-child(even) td {{ background: #faf9f6; }}

/* boxes */
.box {{ border: 0.8pt solid #ded9cc; background: {PAPER_SOFT}; border-radius: 2.5mm;
        padding: 4mm 4.5mm; margin: 0 0 4mm 0; }}
.box.gold {{ border-color: {GOLD}; background: #fffaf0; }}
.box.dark {{ background: {INK}; border-color: {INK}; color: {TEXT}; }}
.box.dark h3, .box.dark h2 {{ color: {TEXT}; border: 0; }}
.note {{ border-left: 2.5pt solid {CYAN}; background: #f2fbfa; padding: 3mm 4mm;
         margin: 0 0 4mm 0; font-size: 8.8pt; }}
.warn {{ border-left: 2.5pt solid #dd6b20; background: #fffaf3; padding: 3mm 4mm;
         margin: 0 0 4mm 0; font-size: 8.8pt; }}

/* grid of two/three columns without flex quirks */
table.cols {{ border: 0; margin-bottom: 4mm; }}
table.cols > tbody > tr > td {{ border: 0; padding: 0 3mm 0 0; vertical-align: top; }}
table.cols > tbody > tr > td:last-child {{ padding-right: 0; }}

/* price cards */
.price-card {{ border: 1pt solid #ded9cc; border-radius: 3mm; padding: 4mm; height: 100%; }}
.price-card.hot {{ border-color: {GOLD}; background: #fffaf0; }}
.price-card .name {{ font-size: 8pt; letter-spacing: .8pt; text-transform: uppercase;
                     color: #6d6a7c; font-weight: 700; }}
.price-card .amount {{ font-size: 22pt; font-weight: 800; margin: 1mm 0 0; color: #1a1a22; }}
.price-card.hot .amount {{ color: #a8730a; }}
.price-card ul {{ padding-left: 4mm; margin-top: 2mm; font-size: 8.4pt; }}

/* facts strip */
table.facts {{ border: 0; margin: 0 0 5mm 0; }}
table.facts td {{ border: 0; text-align: center; padding: 3mm 1mm;
                  border-top: 1pt solid #e2e0da; border-bottom: 1pt solid #e2e0da; }}
table.facts .n {{ font-size: 17pt; font-weight: 800; color: #a8730a; line-height: 1; }}
table.facts .l {{ font-size: 7.2pt; color: #6d6a7c; margin-top: 1mm; line-height: 1.3; }}

/* agreement bits */
.blank {{ display: inline-block; border-bottom: 0.8pt solid #7a7787;
          min-width: 55mm; height: 4.6mm; }}
.blank.short {{ min-width: 28mm; }}
.blank.tiny {{ min-width: 16mm; }}
.cb {{ display: inline-block; width: 3.6mm; height: 3.6mm; border: 0.8pt solid #7a7787;
       margin-right: 2mm; vertical-align: -0.4mm; }}
.clause {{ margin-bottom: 3.5mm; page-break-inside: avoid; }}
.clause .n {{ font-weight: 800; color: #a8730a; }}
.sig {{ margin-top: 10mm; }}
.sig table td {{ border: 0; border-top: 0.8pt solid #55525f; padding-top: 2mm;
                 width: 45%; font-size: 8pt; color: #55525f; }}
.toc a {{ color: #1a1a22; text-decoration: none; }}
.toc td {{ border-bottom: 0.4pt dotted #cfcbc0; }}
"""
