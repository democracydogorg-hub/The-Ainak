"""Editable versions of the two documents you will actually fill in by hand.

  out/editable/Service-Agreement-EDITABLE.docx   agreement with blanks to type into
  out/editable/Client-Proposal-EDITABLE.docx     proposal with the client's name/amounts
  out/editable/Lead-Tracker.xlsx                 your pipeline: 20 rows ready

The PDFs stay the "pretty" version you hand over; the .docx is for editing text.
"""
from __future__ import annotations

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Pt, RGBColor, Cm
from openpyxl import Workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.worksheet.datavalidation import DataValidation

from brand import (ADDONS, ADDRESS, BRAND, CITY, DOMAIN, EMAIL, FAQS, PHONE, PLANS, PRODUCT,
                   OUT)

EDIT = OUT / "editable"
EDIT.mkdir(parents=True, exist_ok=True)

INK = RGBColor(0x0D, 0x0D, 0x14)
GOLD = RGBColor(0xA8, 0x73, 0x0A)
GREY = RGBColor(0x6D, 0x6A, 0x7C)


def h(doc, text, size=14, colour=INK, space_before=10):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(space_before)
    p.paragraph_format.space_after = Pt(4)
    run = p.add_run(text)
    run.bold = True
    run.font.size = Pt(size)
    run.font.color.rgb = colour
    return p


def para(doc, text, size=10, colour=None, bold=False, italic=False, space_after=4):
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(space_after)
    run = p.add_run(text)
    run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic
    if colour:
        run.font.color.rgb = colour
    return p


def bullet(doc, text, size=9.5):
    p = doc.add_paragraph(text, style="List Bullet")
    p.paragraph_format.space_after = Pt(2)
    for run in p.runs:
        run.font.size = Pt(size)
    return p


def table(doc, rows, widths=None, header=True):
    t = doc.add_table(rows=0, cols=len(rows[0]))
    t.style = "Table Grid"
    for i, row in enumerate(rows):
        cells = t.add_row().cells
        for j, value in enumerate(row):
            cells[j].text = ""
            p = cells[j].paragraphs[0]
            run = p.add_run(str(value))
            run.font.size = Pt(9)
            if header and i == 0:
                run.bold = True
    if widths:
        for row in t.rows:
            for j, w in enumerate(widths):
                row.cells[j].width = Cm(w)
    return t


# ────────────────────────────────────────────────────────── agreement (.docx)
def agreement_docx() -> None:
    doc = Document()
    for section in doc.sections:
        section.top_margin = Cm(1.8)
        section.bottom_margin = Cm(1.8)
        section.left_margin = Cm(2.0)
        section.right_margin = Cm(2.0)

    h(doc, f"{BRAND} — service agreement", 18, INK, 0)
    para(doc, f"{PRODUCT} software licence, setup and support · {DOMAIN}", 9, GREY)
    doc.add_paragraph()

    h(doc, "Parties", 12)
    table(doc, [
        ["Field", "Detail"],
        ["Service Provider", f"{BRAND}, proprietor Abhishek, {ADDRESS}"],
        ["Contact", f"{EMAIL} · {PHONE}"],
        ["Client name", ""],
        ["Client address", ""],
        ["Client GSTIN", ""],
        ["Client phone / email", ""],
        ["Plan", "Counter / Multi-branch (delete one)"],
        ["Number of branches", ""],
        ["Go-live date", ""],
    ], widths=[4.5, 12.5])

    doc.add_page_break()
    h(doc, "Terms", 13, INK, 0)
    clauses = [
        ("Definitions", f"“Software” means the {PRODUCT} application and the accompanying server "
         "software supplied by the Service Provider. “Client Data” means all bills, customer "
         "records, stock records and other information entered by the Client or its staff."),
        ("Licence", "The Service Provider grants a non-exclusive, non-transferable licence to use "
         "the Software for the Client's own business during the Term. The Software is licensed, "
         "not sold. The Client shall not resell, sub-licence, rent or reverse engineer it."),
        ("Ownership of data", "All Client Data belongs to the Client. The Service Provider holds "
         "it only to provide the Services. On written request, and within 15 days of termination, "
         "the Client Data is supplied in a usable electronic format and our working copies are "
         "deleted, except copies required by law or held in backups for up to 90 days."),
        ("Backups", "An automated backup is taken at least once every 24 hours, retained for 30 "
         "days and stored in two separate locations. Backups protect against failure; they are not "
         "a substitute for the Client's own statutory records."),
        ("Fees and payment", "The licence fee and one-time setup fee are stated in Annexure A. "
         "Fifty percent on signing, fifty percent on go-live. The yearly fee is payable in advance "
         "on each anniversary of the go-live date. Invoices are payable within 7 days. GST as "
         "applicable."),
        ("Late payment", "If an invoice remains unpaid 15 days after the due date, access may be "
         "suspended after 7 days' written notice. Access is restored on payment. The Client's "
         "right to an export of its data is not affected."),
        ("Term and renewal", "The Term is 12 months from the go-live date and renews for further "
         "12-month terms unless either party gives 30 days' written notice before renewal."),
        ("Service levels", "The Service Provider shall use reasonable skill and care to keep the "
         "Software available during business hours and shall acknowledge support messages within "
         "4 business hours. No uptime percentage is guaranteed."),
        ("Client responsibilities", "The Client shall provide a working internet connection and "
         "Android devices, ensure each staff member uses their own login and keeps it "
         "confidential, enter data accurately, and report errors, unauthorised access or device "
         "loss promptly. The Client is responsible for statutory records, tax filings and the "
         "accuracy of GST rates, prices and stock entered."),
        ("Acceptable use", "The Software shall not be used for any unlawful purpose or in a manner "
         "that interferes with other clients of the Service Provider."),
        ("Confidentiality", "Each party shall keep the other's business information confidential. "
         "This obligation continues for two years after termination."),
        ("Intellectual property", "The Software, its design, source code and trademarks remain the "
         "property of the Service Provider. The Client keeps ownership of its own name, logo and "
         "the content of its records."),
        ("Third-party services", "The Services depend on third parties for connectivity, domain "
         "resolution and hosting. The Service Provider is not liable for their failures but shall "
         "use reasonable efforts to restore service and maintain backups."),
        ("Limitation of liability", "The Service Provider's total liability shall not exceed the "
         "fees paid in the 12 months before the claim. It is not liable for loss of profit, loss "
         "of business, or indirect or consequential loss. Nothing limits liability that cannot be "
         "limited by law."),
        ("No warranty of business outcome", "The Service Provider does not warrant that use of the "
         "Software will increase sales or profit. Figures shown in demonstrations or brochures "
         "describe tested behaviour and are not a promise of results."),
        ("Force majeure", "Neither party is liable for delay or failure caused by events beyond "
         "its reasonable control, including power or internet failure, natural events or "
         "government action."),
        ("Termination", "Either party may terminate for material breach uncured 15 days after "
         "written notice. The Client may terminate at the end of a Term with 30 days' notice. Fees "
         "for the current Term are not refundable except where the Service Provider terminates "
         "without cause, in which case the unexpired portion is refunded pro rata."),
        ("Governing law", "This agreement is governed by the laws of India. The courts at "
         f"{CITY}, Uttar Pradesh have exclusive jurisdiction."),
        ("Notices and entire agreement", "Notices may be given on WhatsApp or email to the "
         "contacts above. This agreement and its annexure are the entire agreement and replace "
         "earlier discussion. Amendments must be in writing and signed by both parties."),
    ]
    for i, (title, text) in enumerate(clauses, 1):
        p = doc.add_paragraph()
        p.paragraph_format.space_after = Pt(5)
        run = p.add_run(f"{i}. {title}. ")
        run.bold = True
        run.font.size = Pt(9.5)
        run2 = p.add_run(text)
        run2.font.size = Pt(9.5)

    doc.add_page_break()
    h(doc, "Annexure A — fees", 13, INK, 0)
    table(doc, [
        ["Item", "Amount (₹)", "When payable"],
        ["Licence fee — plan ______________", "", "Yearly, in advance"],
        ["Setup and training (one-time)", "", "50% signing / 50% go-live"],
        ["Extra branches (____ × ₹2,000)", "", "Yearly, in advance"],
        ["Add-ons: ______________", "", "Yearly, in advance"],
        ["GST", "As applicable", "On invoice"],
        ["Total payable on signing", "", "—"],
    ], widths=[8.5, 4.0, 4.5])

    h(doc, "Services included", 11)
    for line in ["Software licence for the branches stated above, unlimited users and bills",
                 "Catalogue and opening stock setup, staff training at the counter",
                 "Automated nightly backup, 30-day retention, two locations",
                 "WhatsApp support during business hours, bug fixes at no charge",
                 "Data export on request, at any time"]:
        bullet(doc, line)

    h(doc, "Not included", 11)
    for line in ["Devices, printers, internet connection, UPS or electricity",
                 "Tally/accounting integration, e-invoicing, e-way bills",
                 "Data entry of historical records beyond the current financial year",
                 "Custom reports quoted separately and confirmed in writing"]:
        bullet(doc, line)

    h(doc, "Acknowledgement", 11)
    para(doc, "I have seen the demonstration, I understand what the Software does and does not "
              "do, and I am responsible for the accuracy of the data my staff enter and for my "
              "statutory filings.", 9.5, italic=True)

    doc.add_paragraph()
    table(doc, [["For the Client", "For " + BRAND],
                ["Name:", "Name:"],
                ["Signature & stamp:", "Signature & stamp:"],
                ["Date:", "Date:"]], widths=[8.5, 8.5])
    para(doc, "Two copies signed, one kept by each party. Reviewed by a lawyer: ☐ yes ☐ pending",
         8, GREY)

    path = EDIT / "Service-Agreement-EDITABLE.docx"
    doc.save(path)
    print(f"  {path.relative_to(OUT.parent)}  {path.stat().st_size // 1024} KB")


# ─────────────────────────────────────────────────────────── proposal (.docx)
def proposal_docx() -> None:
    doc = Document()
    for section in doc.sections:
        section.top_margin = Cm(1.8)
        section.bottom_margin = Cm(1.8)
        section.left_margin = Cm(2.0)
        section.right_margin = Cm(2.0)

    h(doc, f"{BRAND} — proposal", 18, INK, 0)
    para(doc, f"{PRODUCT} · billing, stock and accounts for optical retail · {CITY}", 9, GREY)
    doc.add_paragraph()

    table(doc, [["Prepared for", ""],
                ["Shop / firm name", ""],
                ["Branches", ""],
                ["Date", ""],
                ["Prepared by", f"Abhishek, {BRAND} · {PHONE}"],
                ["Valid until", "90 days from the date above"]], widths=[5, 12])

    h(doc, "1. What you have today, and what changes", 12)
    table(doc, [
        ["Today", f"With {PRODUCT}"],
        ["Bill written in a book, copied later", "Bill printed from the phone; stock, dues and GST update together"],
        ["Stock known by walking to the shelf", "Live stock per branch, low-stock alerts, HO transfers"],
        ["Dues on a page", "Customer-wise dues, part payments, reminders"],
        ["GST rebuilt at month end", "GST summary ready any day, by rate and branch"],
        ["Owner calls each branch", "All branches on one screen, as it happens"],
        ["One shared password", "Separate login per person, role-limited, with audit trail"],
    ], widths=[7.5, 9.5])

    h(doc, "2. Scope of work", 12)
    para(doc, "Included", 10, bold=True)
    for line in ["Software for billing, stock, purchase, transfers, dues, expenses and reports",
                 "Catalogue setup — frames, lenses, coatings, sunglasses, solutions, brands",
                 "Opening stock entered branch by branch",
                 "Staff training at the counter, in Hindi (about one hour per counter)",
                 "Separate login per person; owner dashboard for all branches",
                 "Nightly automatic backup with a monthly restore check",
                 "WhatsApp support during business hours"]:
        bullet(doc, line)
    para(doc, "Not included (quoted separately, always in writing)", 10, bold=True)
    for line in ["Accounting/Tally integration, e-invoicing with IRN/QR, e-way bills",
                 "Printers, computers, routers, UPS or internet connection",
                 "Data entry of bills older than the current financial year",
                 "Custom reports not in the printed list"]:
        bullet(doc, line)

    h(doc, "3. Cost", 12)
    rows = [["Plan", "Who it is for", "Yearly fee", "One-time setup"]]
    for plan in PLANS:
        rows.append([plan["name"], plan["who"], plan["price"] + " " + plan["period"],
                     plan["setup"] or "—"])
    table(doc, rows, widths=[3.5, 7.0, 3.5, 3.0])
    para(doc, "Add-ons: " + "; ".join(f"{n} — {p}" for n, p, _ in ADDONS), 9, GREY)
    para(doc, "Payment: 50% on signing, 50% on go-live. Yearly fee from go-live date, renewable "
              "annually. GST as applicable. No per-bill, per-user or hidden charge.", 9.5)

    h(doc, "4. Timeline", 12)
    table(doc, [["Day", "What happens", "Whose side"],
                ["0", "Demo at your shop (20 minutes, no charge)", "Us"],
                ["1–2", "Agreement signed, catalogue and price list collected", "Both"],
                ["3–5", "Catalogue loaded, opening stock entered, one branch running free", "Us"],
                ["6", "Staff training at the counter, phones and printer set up", "Both"],
                ["7", "Go live on one branch; first night's backup checked", "Us"],
                ["8–14", "Remaining branches switched at your pace", "Both"],
                ["30", "Review call — what is working, what to change", "Both"]],
          widths=[2.5, 11.5, 3.0])

    h(doc, "5. Data, backups and leaving", 12)
    for line in ["The data belongs to you; export of every bill, customer and stock record on request.",
                 "Nightly backup, kept 30 days, stored in two places, restore tested monthly.",
                 "If you stop, you get a final export and we delete our copy on written request.",
                 "Access is per person; no shared passwords."]:
        bullet(doc, line)
    para(doc, "What this system will not do: it will not find customers, file your GST return, or "
              "correct entries your staff do not make. It keeps an accurate record of what happens "
              "in your shop and makes it available immediately.", 9, italic=True)

    h(doc, "6. Acceptance", 12)
    para(doc, "To proceed, sign below and return one copy.", 9.5)
    table(doc, [["For the Client", f"For {BRAND}"],
                ["Name:", "Name:"],
                ["Signature:", "Signature:"],
                ["Date:", "Date:"]], widths=[8.5, 8.5])

    path = EDIT / "Client-Proposal-EDITABLE.docx"
    doc.save(path)
    print(f"  {path.relative_to(OUT.parent)}  {path.stat().st_size // 1024} KB")


# ─────────────────────────────────────────────────────── lead tracker (.xlsx)
def tracker_xlsx() -> None:
    wb = Workbook()
    ws = wb.active
    ws.title = "Pipeline"
    head_fill = PatternFill("solid", fgColor="0D0D14")
    head_font = Font(color="F5B921", bold=True, size=10)
    thin = Side(style="thin", color="D9D5CA")
    border = Border(left=thin, right=thin, top=thin, bottom=thin)

    cols = [
        ("Shop name", 26), ("Area", 16), ("Branches", 9), ("Owner name", 18),
        ("Phone (WhatsApp)", 16), ("Source", 14), ("Stage", 15), ("Demo date", 12),
        ("Plan quoted", 14), ("Value ₹", 11), ("Trial start", 12), ("Trial end", 12),
        ("Paid on", 12), ("Next action", 26), ("Next action date", 14), ("Notes", 34),
    ]
    ws.append([c[0] for c in cols])
    for i, (_, width) in enumerate(cols, start=1):
        ws.column_dimensions[ws.cell(row=1, column=i).column_letter].width = width
    for cell in ws[1]:
        cell.fill = head_fill
        cell.font = head_font
        cell.alignment = Alignment(vertical="center", wrap_text=True)
        cell.border = border
    ws.row_dimensions[1].height = 26
    ws.freeze_panes = "A2"

    stages = '"New,Demo booked,Demo done,Trial,Paid,Lost,Not now"'
    dv_stage = DataValidation(type="list", formula1=stages, allow_blank=True)
    dv_source = DataValidation(type="list",
                               formula1='"WhatsApp broadcast,Referral,Walk-in,Google,Justdial,Instagram"',
                               allow_blank=True)
    dv_plan = DataValidation(type="list",
                             formula1=f'"{PLANS[0]["name"]},{PLANS[1]["name"]},Custom"',
                             allow_blank=True)
    ws.add_data_validation(dv_stage); ws.add_data_validation(dv_source); ws.add_data_validation(dv_plan)
    dv_stage.add(f"G2:G200"); dv_source.add(f"F2:F200"); dv_plan.add(f"I2:I200")

    sample = [
        ["Sharma Optics", "Sigra", 3, "Rakesh Sharma", "+91 ", "Referral", "Paid",
         "2026-12-05", "Multi-branch", 14999, "2026-12-06", "2026-12-11", "2026-12-09",
         "Collect 50% on signing", "2026-12-09", "3 branches, HO at Sigra. Wants old bills imported."],
        ["Gupta Opticals", "Naria", 1, "S. Gupta", "+91 ", "WhatsApp broadcast", "Trial",
         "2026-12-07", "Counter", 4999, "2026-12-07", "2026-12-12", "",
         "Trial day 4 call", "2026-12-11", "Printer not working; needs A4 samples."],
        ["Bharat Eye Care", "Bhelupur", 2, "Dr. Nair", "+91 ", "Google", "Demo booked",
         "2026-12-10", "", 0, "", "", "",
         "Demo at shop 11 am", "2026-12-10", "Keeps computer records already."],
    ]
    for row in sample:
        ws.append(row)
    for r in range(2, 200):
        for c in range(1, len(cols) + 1):
            ws.cell(row=r, column=c).border = border
        ws.cell(row=r, column=10).number_format = '₹#,##0'

    # summary cell + a second sheet with the price list, so quoting is consistent
    ws["R1"] = "Live pipeline value (Paid + Trial + Demo)"
    ws["R1"].font = Font(bold=True, size=10)
    ws["R2"] = '=SUMIF(G2:G200,"Paid",J2:J200)+SUMIF(G2:G200,"Trial",J2:J200)*0.5'
    ws["R2"].number_format = '₹#,##0'

    pr = wb.create_sheet("Price list")
    pr.append(["Plan", "Yearly ₹", "One-time setup ₹", "Who"])
    for plan in PLANS:
        yearly = "".join(ch for ch in plan["price"] if ch.isdigit())
        pr.append([plan["name"], int(yearly) if yearly else plan["price"],
                   plan["setup"] or "—", plan["who"]])
    for name, price, note in ADDONS:
        pr.append([name, price, "—", note])
    for cell in pr[1]:
        cell.fill = head_fill
        cell.font = head_font
    for col, width in (("A", 30), ("B", 16), ("C", 20), ("D", 46)):
        pr.column_dimensions[col].width = width

    path = EDIT / "Lead-Tracker.xlsx"
    wb.save(path)
    print(f"  {path.relative_to(OUT.parent)}  {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    print("editable versions:")
    agreement_docx()
    proposal_docx()
    tracker_xlsx()
