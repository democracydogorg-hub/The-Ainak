import 'package:flutter/material.dart';

import '../theme.dart';

/// The operations guide, readable inside the app (works offline).
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Operations guide')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: const [
          _Intro(),
          _Section(
            icon: Icons.play_circle_outline,
            title: 'Quick reference — the 6 things done every day',
            lines: [
              '**New sale (full payment):** Billing → NEW → tap items → (tap the ₹rate chip to change price/GST or delete a line) → Eye test → name + phone → Save & bill now → Share PDF.',
              '**New order (advance):** Billing → NEW → items + Eye test → type Advance ₹____ → Save as NEW (advance).',
              '**Delivery:** Billing → SAVED → open the order → enter the full balance → Collect ₹X & deliver.',
              '**Stock from HO:** Transfer stock HO → branch.  **Stock in:** HO → Purchases.',
              '**Dues:** Payments & receivables.  **GST / reports:** Reports & PDFs.',
              '**Backup every week:** Setup → Backup database.',
            ],
          ),
          _Section(
            icon: Icons.lock_outline,
            title: 'Login and staff',
            lines: [
              'First launch asks you to create the **owner login** (name, email, password 6+ characters). That login opens **all six shops including Head Office**.',
              'Staff logins: Setup → Add a login → choose role and home shop. Roles: **owner** (everything), **manager** (own shop + HO view), **billing** (till only), **accountant** (reports and dues, no billing).',
              'No password is ever shown on screen. Change yours in Setup → Change my password.',
            ],
          ),
          _Section(
            icon: Icons.storefront_outlined,
            title: 'Before the first bill (once per phone)',
            lines: [
              'Setup → Edit this shop\'s details → address, phone, GSTIN, UPI id → Save (do it for every branch).',
              'All features → Products → add every frame / lens / sunglass with cost, MRP, GST %, reorder level.',
              'Switch to HO → Purchases → enter opening stock → Transfer stock HO → branch.',
            ],
          ),
          _Section(
            icon: Icons.point_of_sale_outlined,
            title: 'Billing — NEW',
            lines: [
              'Tap an item to add it, tap again for another piece. Each line shows ₹rate @GST%.',
              'Tap that **rate chip** to change rate / GST / quantity, or **Delete line**. The ✕ on the card removes the line instantly.',
              '**Eye test** records the full Rx with the bill (see below).',
              'Customer name + phone are saved into the customer book automatically.',
              'Discount ₹, payment mode Cash / UPI / Card / Credit, and **Advance received ₹** (leave blank = full payment).',
              '**Save & bill now** = paid bill. **Save as NEW (advance)** = order waiting for delivery.',
            ],
          ),
          _Section(
            icon: Icons.inventory_2_outlined,
            title: 'Billing — SAVED (delivery)',
            lines: [
              'Lists every order still to be handed over, with total and balance.',
              'Open one → check the items and the Rx → enter the **full balance** → **Collect ₹X & deliver**.',
              'The bill becomes PAID, a receipt is posted to the ledger, the final invoice PDF is produced and the order leaves the queue.',
              'Delivery stays locked until the full amount is entered — protection against handing over goods on part payment.',
              'For a part receipt only, open the bill (Bills tab) → Part payment / receipt only.',
            ],
          ),
          _Section(
            icon: Icons.remove_red_eye_outlined,
            title: 'Eye test (Rx)',
            lines: [
              'Billing → NEW → **Eye test**: doctor, vision without glass (R/L), vision with glass (R/L), **distance Sph / Cyl / Axis for both eyes**, near/add, PD, lens-type checklist and notes.',
              'If the patient visited before, the sheet shows **Use last** — one tap copies the previous power.',
              'The Rx is saved under its own number (e.g. **RX/NAR/2026/0001**), prints as a power box on the invoice and as a full **A5 Rx slip PDF**.',
              'All slips: All features → **Eye tests (Rx slips)** — search by Rx no, patient or phone.',
            ],
          ),
          _Section(
            icon: Icons.percent,
            title: 'GST on a bill',
            lines: [
              '**Item rate** — each line uses its own GST % (normal).',
              '**0% / 5% / 12% / 18% / 28%** — the whole bill is taxed at that bracket.',
              '**No GST** — zero tax; the invoice prints as **BILL OF SUPPLY / cash memo** with "GST NOT APPLIED".',
              'The choice is stored with the bill, so GST reports stay correct.',
            ],
          ),
          _Section(
            icon: Icons.inventory_outlined,
            title: 'Stock',
            lines: [
              'Stock tab → this shop or **All shops** (each item shows #1:10 #2:6 per shop).',
              '📄 button = stock statement PDF.  ⇄ button = transfer.',
              'Low stock shows red; Home tab and Reports list what to reorder.',
              'HO never sells — it holds stock and transfers it to branches.',
            ],
          ),
          _Section(
            icon: Icons.payments_outlined,
            title: 'Money and dues',
            lines: [
              'Payments & receivables → pending dues total, every bill with a balance, tap to collect.',
              'Record payment → for advances or supplier payments.',
              'Bills tab → any bill to reprint, collect or mark returned (stock comes back).',
            ],
          ),
          _Section(
            icon: Icons.insert_chart_outlined,
            title: 'Reports (all as PDF)',
            lines: [
              'Reports & PDFs → pick the month: **GST summary (GSTR-1 basis)**, **sales register**, **stock statement**, **payment ledger**.',
              'On screen: sales, GST, gross profit, bills, day-wise sales, best sellers, low stock.',
            ],
          ),
          _Section(
            icon: Icons.settings_backup_restore,
            title: 'Backup, restore, start again',
            lines: [
              'Setup → **Backup database** → send the .db file to Drive / WhatsApp. Do it every week — the phone is the only copy.',
              'Setup → **Restore from a backup file** → paste the file path.',
              'Setup → **Erase all business data** (type ERASE) → clears bills, stock, products, customers, Rx; keeps shops, logins and settings.',
            ],
          ),
          _Section(
            icon: Icons.help_outline,
            title: 'If something looks wrong',
            lines: [
              '"Head Office does not bill customers" → you are in the HO shop; switch to a branch.',
              '"Only N left of <item>" → not enough stock here; transfer from HO.',
              'Delivery button greyed → enter the full balance amount.',
              'Invoice prints without GSTIN → fill it in Setup → Edit this shop\'s details.',
              'Nothing in Billing → products are not entered yet (All features → Products).',
              'PDF not opening elsewhere → use Print → Save as PDF, then send the file.',
            ],
          ),
          SizedBox(height: 8),
          Center(
            child: Text(
              'The Ainak — Vision & Beyond · Optical Retail ERP v3.2.0',
              style: TextStyle(fontSize: 10.5, color: AinakColors.muted),
            ),
          ),
          SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AinakColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AinakColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.description_outlined,
              size: 18,
              color: AinakColors.brand,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'How the shop runs on this app',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AinakColors.text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Everything is inside this phone: bills, eye tests, stock, dues, GST reports and PDFs. '
          'No internet is needed. The full printed guide (8–10 pages) is a separate PDF — '
          'this screen is the short version for the counter.',
          style: TextStyle(
            fontSize: 11.5,
            color: AinakColors.muted,
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.lines,
  });
  final IconData icon;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Icon(icon, size: 19, color: AinakColors.brand),
          title: Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          children: [
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5, right: 8),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: AinakColors.cyan,
                      ),
                    ),
                    Expanded(child: _rich(l)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Tiny **bold** renderer so the guide can be written as plain text.
  static Widget _rich(String text) {
    final spans = <TextSpan>[];
    final parts = text.split('**');
    for (var i = 0; i < parts.length; i++) {
      spans.add(
        TextSpan(
          text: parts[i],
          style: TextStyle(
            fontWeight: i.isOdd ? FontWeight.w700 : FontWeight.w400,
            color: i.isOdd ? AinakColors.text : AinakColors.muted,
            fontSize: 12,
            height: 1.45,
          ),
        ),
      );
    }
    return RichText(text: TextSpan(children: spans));
  }
}
