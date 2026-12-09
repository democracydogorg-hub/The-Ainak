# Marketing kit — Digital Duniya / The Ainak

Everything is **generated**, so one edit fixes every file. Change a price or the phone
number in `brand.py`, run `python3 build.py`, and all 12 files agree.

```
python3 build.py            # all: 5 graphics + 4 PDFs + 3 editable files
python3 build.py graphics   # WhatsApp images only
python3 build.py docs       # A4 PDFs only
python3 build.py editable   # .docx / .xlsx only
```

## What is in `out/`

| File | Use it for | Send how |
|---|---|---|
| `graphics/01-what-we-do.png` | first contact / broadcast | WhatsApp image + copy §1 |
| `graphics/02-the-problem.png` | the "month-end hisaab" pain | §2 |
| `graphics/03-price.png` | price transparency post | §3 |
| `graphics/04-all-branches.png` | multi-branch owners | §4 |
| `graphics/05-status-story.png` | WhatsApp status, 9:16 | §5 |
| `docs/The-Ainak-Brochure.pdf` | 5-page leave-behind for a shop | print A4 or WhatsApp PDF |
| `docs/The-Ainak-Client-Proposal.pdf` | the paid document after a demo | print, sign, hand over |
| `docs/Digital-Duniya-Price-Sheet.pdf` | one page, prices + add-ons | print / WhatsApp |
| `docs/Service-Agreement-Template.pdf` | 19-clause agreement + annexure | print 2 copies, sign |
| `editable/Service-Agreement-EDITABLE.docx` | type the client's details | Word / Google Docs |
| `editable/Client-Proposal-EDITABLE.docx` | same, for the proposal | Word / Google Docs |
| `editable/Lead-Tracker.xlsx` | your pipeline, 3 sample rows + dropdowns | Excel / Google Sheets |
| `WHATSAPP-COPY-PACK.md` | 15 messages: broadcast, DM, follow-ups, objections, referral, website copy, flyer | copy-paste |
| `out/WHATSAPP-COPY-PACK.md` | same file, inside the kit folder | |

## Before the first send (5 minutes)

1. **`brand.py` → `PHONE` and `PHONE_RAW`** — the real WhatsApp number. Rebuild.
2. **`brand.py` → `EMAIL`, `ADDRESS`** — real ones.
3. **Prices** — `PLANS` and `ADDONS` in `brand.py` are already set (₹4,999 / ₹14,999 /
   ₹2,000–5,000 + add-ons). Change them there, not in the PDFs.
4. **Proof numbers** — `PROOF` in `brand.py`. Update only with numbers you can show.
5. Print the brochure and price sheet; keep 10 copies in the bag.

## Files that keep the brand consistent

| File | What it holds |
|---|---|
| `brand.py` | colours, fonts, product name, contact, plans, add-ons, features, FAQ, proof |
| `canvas.py` | Pillow drawing helpers (Hindi-safe text, gradients, the eye mark) |
| `docs_css.py` | the A4 print stylesheet (gold rule, boxes, tables, signature blocks) |
| `build_graphics.py` | the five WhatsApp images |
| `build_docs.py` | brochure, proposal, price sheet, agreement |
| `build_editable.py` | the .docx and .xlsx versions |

## Honest notes

- **The agreement is a commercial document, not legal advice.** Have a Varanasi lawyer read
  it once (₹1,500–3,000) before you sign it with a client. The clauses are written to be fair
  to a small shopkeeper: your data stays yours, 50/50 payment, 30 days' notice, liability
  capped at the fees paid.
- **The proof figures** (6 branches, 200-bill burst, 49 checks) come from the real test run in
  `ainak/server/` — re-run `python3 server/capacity.py` before quoting them to a new client.
- **Screenshots of the app are missing on purpose.** Add three real ones to the brochure once
  v3.6.0 ships; a shopkeeper trusts a screenshot of a real bill more than any paragraph.
- **Hindi is used for the counter, English for paperwork.** That is deliberate — the owner
  signs the English document, the staff read the Hindi poster.
