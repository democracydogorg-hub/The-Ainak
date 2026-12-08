# THE AINAK — OPERATIONS & USER GUIDE
## Optical Retail ERP · Android app v3.3.0

**The Ainak — Vision & Beyond**
Six shops · Naryanpur Dafi · Ashokpuram Dafi · Chhitupur Bhagwanpur · Jamalpur · Sigra · Head Office (Godowlia), Varanasi

This guide is written for the people who run the shops. Keep one printed copy at
the counter of every branch and one in the Head Office.

| | |
|---|---|
| App name | **The Ainak** |
| Version | 3.2.0 (build 33) |
| Installs on | Android 7.0 and above (`in.theainak.app`) |
| Works without internet | **Yes** — no SIM, no Wi-Fi needed |
| Where data is stored | Inside the phone (one database file) |
| Printed output | GST tax invoice / bill of supply, eye-test (Rx) slip, stock, GST, sales and payment reports — all as PDF |

---

# 1. BEFORE YOU START — ONE-TIME SETUP

## 1.1 Install the app
1. On the phone, open the download link (Drive link shared by the owner).
2. Tap the **download arrow**, wait for "Download complete" (universal file ≈ 27 MB).
3. Open **Files → Downloads** → tap `The-Ainak-v3.3.0-universal.apk`.
4. Android asks *"Allow installs from this source?"* → **Settings → Allow**.
5. If Play Protect says "Unsafe app blocked" → **More details → Install anyway**.
6. Tap **Install** once and wait 10–20 seconds → **Open**.

> If it says *"Package appears to be invalid"*, the download was incomplete.
> Delete the file, download again, and check the size (27 MB).

## 1.2 Create the owner login (only once, on the owner's phone)
The app **does not ship with any password**. On first open you see *Set up this phone*:

1. **Your name** — e.g. `Vikram Singh`.
2. **Login id (email)** — e.g. `owner@theainak.in`. This is the owner login and it
   can open **all six shops including Head Office**.
3. **Password** (minimum 6 characters) — type it twice.
4. **CREATE OWNER LOGIN**.

Nothing is displayed anywhere afterwards. Write the password in the shop's
password register and keep it safe. It can be changed any time in **Setup →
Change my password**, and **no password is ever shown on the login screen**.

## 1.3 Fill each shop's details (do this for every branch, once)
1. Log in → choose a shop from *"Which shop are you opening?"*.
2. Open **Setup** (bottom bar, last icon) → **Edit this shop's details**.
3. Enter: shop name, area, **full address** (this prints on every bill),
   **phone**, **GSTIN**, **UPI id**, manager name, timings, bill footer note.
4. **Save**. Now switch shop (shop icon, top right) and repeat for every branch
   and for the Head Office.

> From now on every bill carries that branch's own address, GSTIN and UPI id.

## 1.4 Create staff logins
**Setup → Add a login** (owner only):

| Role | What they can do |
|---|---|
| **Owner** | Everything, all shops, purchases, branches, users, erase data |
| **Manager** | Billing, stock, transfers and reports of their own shop (+ HO view) |
| **Billing** | Only the till: bills, deliveries, receipts of their shop |
| **Accountant** | Read-only: reports, dues, payments, backups (no billing) |

Choose the **home shop** for each staff member. Staff log in with their own id and
password; they never see anybody else's password.

## 1.5 Enter your catalogue (once — all shops share it)
1. **All features (⋮ top right) → Products** → **New product**.
2. Fill: item name, **SKU/code**, brand, category (Frames, Sunglasses, Lenses,
   Contact Lenses, Solutions, Accessories), **cost ₹**, **MRP ₹**, **GST %**
   (12 for frames/lenses, 18 for sunglasses), **low-stock alert**.
3. Repeat for every item you sell. This is the list the counter will see in Billing.

## 1.6 Load opening stock (Head Office)
Stock always enters the business at **HO** and then moves to branches.

1. Switch to **HO — HEAD OFFICE**.
2. **All features → Purchase from supplier (HO) → New purchase**.
3. Supplier name (e.g. `Luxottica India`), supplier bill number, pick the item,
   quantity, **cost rate** → **+** for each line → **Save purchase into HO stock**.
4. Repeat for every supplier bill you are carrying forward.

## 1.7 Send stock to each branch
1. **All features → Transfer stock HO → branch** (or the ⇄ icon in the Stock tab).
2. **From shop:** HEAD OFFICE. **To shop:** NAR. **Product:** pick item. **Qty:** e.g. 10.
3. **Transfer stock**. The HO quantity drops, NAR's goes up. Repeat per item/branch.
4. Check **Stock → All shops** — the per-shop line `#1:10 #2:6 …` shows exactly
   where every piece sits.

**The business now starts clean: no demo bills, no demo customers, no demo stock.**

---

# 2. DAILY OPERATIONS — THE COUNTER

## 2.1 Open the shop for the day
1. Open **The Ainak** → enter your login id and password.
2. If your login covers more than one shop, pick the shop.
3. The **Home** tab shows today's sales, bills, collected amount, outstanding,
   stock value, low-stock warnings and recent bills.

## 2.2 Bill a walk-in customer who takes the spectacles today
1. **Billing → NEW** tab.
2. Search the item (name / SKU / brand) → **tap it** to add. Tap again for another piece.
3. Each line shows `₹rate @GST%`. **Tap that chip** to:
   * change the **rate** (haggle / discount on one item),
   * change **GST %**,
   * change **quantity**, or **Delete line** (or tap the ✕ on the card).
4. *(Optional)* **Eye test** → record the power (see 2.4).
5. Type **Customer name** and **Phone** — saved into the customer book automatically.
6. **Discount ₹** if any. Leave **Advance received ₹** blank = full payment now.
7. Payment mode: **Cash / UPI / Card / Credit**.
8. **Save & bill now** → the bill is stored, stock is deducted and the invoice PDF
   opens. Tap **Share / save PDF** to send it on WhatsApp, or **Print**.

## 2.3 Take an order today, deliver later (NEW → SAVED)
1. Same as above, but in **Advance received ₹** type what the customer pays now
   (e.g. `2000`). The bar shows *Balance on delivery ₹X*.
2. **Save as NEW (advance)**. The advance receipt / invoice PDF is ready to share.
   The order is now waiting in the **SAVED** tab (`N` badge shows how many).
3. When the customer comes to collect the spectacles:
   **Billing → SAVED** → tap the order → check items and Rx →
   enter/confirm the **full balance** → **Collect ₹X & deliver**.
4. The bill becomes **PAID**, a receipt is posted to the payment ledger, the final
   invoice PDF is generated and the order leaves the queue.
   *(Delivery stays locked until the full amount is entered — this protects you
   against handing over goods on a part payment by mistake.)*

## 2.4 Record the eye test (Rx)
**Billing → NEW → Eye test** opens the slip:

| Field | What to type |
|---|---|
| Doctor / optometrist | `Dr. Shivanshu Chaurasia` |
| Vision without glass | R `6/18`, L `6/12` |
| Vision with glass | R `6/6`, L `6/9` |
| **Distance power** | R: Sph `-1.75` Cyl `-0.50` Axis `90` — L: Sph `-0.60` Cyl L `-0.75` Axis `180` |
| Near / add | R `+1.00`, L `+1.25` |
| Pupillary distance (PD) | `62` |
| Type of lens | tick all that apply: Glass, CR-39, Polycarbonate, Photochromatic, Bi-focal, Progressive, High Index, Anti-reflection, Contact Lenses |
| Notes / advice | `Slip No. 395 · review in 6 months` |

* If this patient has been to any branch before, the sheet shows
  **"Use last"** — one tap copies the previous power, then edit what changed.
* **Attach to this bill** → the Rx is saved with the bill under its own number,
  e.g. **RX/NAR/2026/0001**, and a compact power box prints on the invoice.
* Full slip: open the bill → tap the **Eye test** card → **Share / print Rx slip (PDF)**.
* All slips: **All features → Eye tests (Rx slips)** — search by Rx no, patient or phone.

## 2.5 GST on a bill
In **Billing → NEW**, the row above the customer fields:

* **Item rate** — every line uses its own GST % (normal case).
* **0% / 5% / 12% / 18% / 28%** — the whole bill is taxed at that bracket.
* **No GST** — zero tax; the invoice prints as **BILL OF SUPPLY / cash memo**
  with the line *"GST NOT APPLIED"*.

The choice is stored with the bill, so GST reports stay honest.

## 2.6 Collect a pending payment without delivering
Open the bill from **Bills** → **Part payment / receipt only** → amount, mode → save.
The balance reduces; use **Deliver & collect full payment** when goods are handed over.

## 2.7 Return / exchange
**Bills** → open the bill → scroll down → **Mark as returned**.
Stock returns to the shop and the bill is marked *returned* (it is excluded from
GST totals). For an exchange, mark the old bill returned and bill the new items.

## 2.8 End of day at the counter
1. **Home** tab — compare **Collected** with the cash + UPI you have.
2. **Bills** tab — every bill of the day; tap any bill to reprint.
3. **All features → Payments & receivables** → list of pending balances (who to call).
4. Keep the day's printed bills / PDFs as your record.

---

# 3. STOCK CONTROL

| Task | Where |
|---|---|
| See what this shop holds | **Stock** tab (pieces, value at cost, low-stock count) |
| See every shop | **Stock → All shops** → each item shows `#1:10 #2:6` (shop ids) |
| Print a stock statement | **Stock → 📄 PDF** → share/print |
| Anything running low? | **Home** low-stock card, **Reports → Low stock across shops**, red rows |
| Bring goods from HO | **All features → Transfer stock HO → branch** |
| Change an item's MRP / GST / reorder level | **Products** → tap the item |
| Remove an item | **Products** → 🗑 — deleted if never billed, otherwise hidden from billing but kept in old bills |

> HO **never sells**. If you open the Billing tab while in HO you will see
> *"Head Office does not bill customers"* — that is correct: transfer the pieces to
> the branch and bill there.

---

# 4. MONEY, DUES AND REPORTS

## 4.1 Receivables (udhaar)
**All features → Payments & receivables**:
* **Pending dues** total at the top; every bill with a balance listed below.
* Tap a bill → record how much was received (Cash/UPI/Card).
* **Record payment** button for advances or supplier payments.

## 4.2 Month-end reports (all as PDF)
**All features → Reports & PDFs** — pick the month at the top:

| Report | What it gives you |
|---|---|
| **GST summary (GSTR-1 basis)** | rate-wise taxable value and GST collected — the numbers to file GSTR-1 |
| **Sales register** | every bill of the month with shop, customer, total, balance |
| **Stock statement** | every item, quantity and value at cost (all shops) |
| **Payment ledger** | all receipts and supplier payments |
| On screen | sales, GST, gross profit, bills, day-wise sales, best sellers, low stock |

Share any of them to WhatsApp/Drive or print straight from the phone.

---

# 5. HEAD OFFICE DUTIES (weekly)

1. **Purchases** — enter every supplier bill as it arrives (goods enter HO stock).
2. **Transfers** — send stock to branches that report low stock.
3. **Shop-wise performance** — **Home** tab shows bills, revenue, dues and stock
   value for all six shops side by side.
4. **Backup every week** (see 6.1) and keep the file in the company Drive folder.
5. Review **Reports → Best sellers** and **Low stock** before ordering from suppliers.

---

# 6. BACKUP, RESTORE AND DATA SAFETY

## 6.1 Backup (do this every week — 30 seconds)
1. **Setup → Backup database (share / save)**.
2. Choose **Drive** (or WhatsApp to the owner, or Files → Downloads).
3. The file is named `theainak-backup-2026-11-02T18-33-01.db`.

The app works fully offline, which means **the phone is the only copy**. If that
phone is lost or broken without a backup, the data is gone. Backups are the whole
insurance policy — set a reminder for every Sunday.

## 6.2 Restore (new phone, or after a mistake)
1. Copy the backup `.db` file to the phone (Download folder).
2. **Setup → Restore from a backup file** → paste the full path, e.g.
   `/storage/emulated/0/Download/theainak-backup-2026-11-02T18-33-01.db` → **Restore**.
3. The app restarts its data from that file.

## 6.3 Erase and start from zero
**Setup → Erase all business data** → type `ERASE`.
Deletes bills, products, customers, stock, purchases, transfers, payments and eye
tests. **Shops, logins and settings stay.** Take a backup first — this cannot be undone.

## 6.4 House rules
* One phone per counter; do not share the owner login with staff.
* Change passwords when a staff member leaves (**Setup → Add a login / Change my password**).
* Keep the phone's screen lock on — the app's data is inside that phone.
* Never install a "cleaner" app that wipes app data.

---

# 7. BRANCH-WISE RESPONSIBILITY

| Shop | Code | Who | Daily work |
|---|---|---|---|
| Naryanpur Dafi | NAR | Branch manager + billing | Bills, deliveries, eye tests, daily cash |
| Ashokpuram Dafi | ASH | Branch manager + billing | Bills, deliveries, eye tests, daily cash |
| Chhitupur Bhagwanpur | CHH | Branch manager + billing | Bills, deliveries, eye tests, daily cash |
| Jamalpur | JAM | Branch manager + billing | Bills, deliveries, eye tests, daily cash |
| Sigra | SIG | Branch manager + billing | Bills, deliveries, eye tests, daily cash |
| **Head Office, Godowlia** | HO | Owner + accountant | Purchases, transfers, reports, GST, backups |

**Daily:** bill + deliver + eye test + check dues.
**Weekly:** backup, send low-stock list to HO.
**Monthly:** GST summary + sales register PDFs to the accountant.

---

# 8. IF SOMETHING LOOKS WRONG

| What you see | What it means / what to do |
|---|---|
| "Head Office does not bill customers" | You are in the HO shop. Switch to a branch (shop icon, top right) |
| "Only N left of <item>" | The shop does not have that many pieces. Transfer from HO |
| "Only N available at the sending shop" | The transfer source has less stock than asked |
| "This login cannot create bills" | Accountant login. Use a billing/manager login |
| Delivery button greyed out | Full balance not entered — type the full amount shown |
| "Wrong login id or password" | Re-type carefully; passwords are case-sensitive. Owner can reset via Setup |
| Invoice prints without GSTIN | Fill the shop's GSTIN in **Setup → Edit this shop's details** |
| No low stock, no items in Billing | Products are not entered yet — see 1.5 |
| PDF not opening on another phone | Use **Print → Save as PDF**, then send the file |

**Support rule of thumb:** before calling the owner, do **Backup database** — that
single file carries every bill, customer and eye test of the shop.

---

# 9. QUICK REFERENCE (print and stick at the counter)

**New sale (full payment):** Billing → NEW → tap items → (tap rate chip to change
price) → Eye test → name + phone → Save & bill now → Share PDF.

**New order (advance):** Billing → NEW → items + Eye test → Advance ₹____ →
Save as NEW *(advance)*.

**Delivery:** Billing → SAVED → open order → full balance → Collect & deliver.

**Eye test only:** Billing → NEW → Eye test → save with the bill.
Find any old slip: All features → Eye tests (Rx slips).

**No-GST bill:** Billing → NEW → toggle **No GST** → save (prints BILL OF SUPPLY).

**Stock in:** HO → Purchases. **Stock to branch:** Transfer HO → branch.

**Dues:** All features → Payments & receivables.
**Reports / GST:** All features → Reports & PDFs.
**Backup:** Setup → Backup database.

---

*The Ainak — Vision & Beyond · The Ainak Optical Retail ERP v3.3.0 · fully offline,
data stored on the device · guide prepared for the six-shop network, Varanasi.*
