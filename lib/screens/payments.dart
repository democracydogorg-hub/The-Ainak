import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';

/// Receipts from customers, payments to suppliers, and the pending-bills list.
class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<Map<String, dynamic>> _rows = [];
  List<Map<String, dynamic>> _dues = [];
  bool _loading = true;
  bool _allShops = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    if (!await Repo.canSeeAllShops())
      _allShops = false; // branch login: own shop only
    final shop = await Repo.shopScope(allShops: _allShops);
    final rows = await Repo.payments(shopId: shop, allShops: _allShops);
    final dues = await Repo.outstanding(shopId: shop, allShops: _allShops);
    if (mounted)
      setState(() {
        _rows = rows;
        _dues = dues;
        _loading = false;
      });
  }

  Future<void> _export() async {
    final path = await PdfService.paymentsReport(
      _rows,
      _allShops ? 'ALL SHOPS' : 'CURRENT SHOP',
    );
    await PdfService.share(path, text: 'The Ainak — payment ledger');
  }

  @override
  Widget build(BuildContext context) {
    final received = _rows
        .where((r) => r['type'] == 'customer')
        .fold<double>(0, (a, r) => a + (r['amount'] as num).toDouble());
    final due = _dues.fold<double>(
      0,
      (a, r) => a + (r['balance'] as num).toDouble(),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments & dues'),
        actions: [
          if (Session.isOwner || Session.isAccountant)
            IconButton(
              onPressed: () {
                setState(() => _allShops = !_allShops);
                _load();
              },
              icon: Icon(
                _allShops ? Icons.public : Icons.storefront_outlined,
                color: _allShops ? AinakColors.cyan : AinakColors.muted,
              ),
            ),
          IconButton(
            onPressed: _rows.isEmpty ? null : _export,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RecordPaymentScreen()),
          );
          _load();
        },
        backgroundColor: AinakColors.brand,
        foregroundColor: const Color(0xFF101018),
        icon: const Icon(Icons.add),
        label: const Text('Record payment'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                Row(
                  children: [
                    _kpi('Received', Money.inr(received), AinakColors.green),
                    const SizedBox(width: 10),
                    _kpi('Pending dues', Money.inr(due), AinakColors.red),
                  ],
                ),
                if (_dues.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Bills with balance',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AinakColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final d in _dues)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          '${d['invoice_no']} · ${(d['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : d['customer_name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                        subtitle: Text(
                          '${d['shop_code']} · ${Money.dateShort('${d['sale_date']}')}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AinakColors.muted,
                          ),
                        ),
                        trailing: Text(
                          Money.inr(d['balance'] as num),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AinakColors.red,
                          ),
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RecordPaymentScreen(prefillSale: d),
                            ),
                          );
                          _load();
                        },
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Ledger',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AinakColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                if (_rows.isEmpty)
                  const Text(
                    'No payments recorded yet',
                    style: TextStyle(fontSize: 12, color: AinakColors.muted),
                  ),
                for (final r in _rows)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        r['type'] == 'customer'
                            ? Icons.south_west
                            : Icons.north_east,
                        size: 18,
                        color: r['type'] == 'customer'
                            ? AinakColors.green
                            : AinakColors.brand,
                      ),
                      title: Text(
                        '${r['party_name']}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        '${r['type']} · ${r['mode']} · ${Money.dateShort('${r['pay_date']}')}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AinakColors.muted,
                        ),
                      ),
                      trailing: Text(
                        Money.inr(r['amount'] as num),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _kpi(String label, String value, Color color) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AinakColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({super.key, this.prefillSale});
  final Map<String, dynamic>? prefillSale;
  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  late final _party = TextEditingController(
    text: (widget.prefillSale?['customer_name'] ?? '').toString(),
  );
  late final _amount = TextEditingController(
    text: widget.prefillSale == null
        ? ''
        : (widget.prefillSale!['balance'] as num).toStringAsFixed(0),
  );
  String _type = 'customer';
  String _mode = 'Cash';
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record payment')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          if (widget.prefillSale != null)
            Card(
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.receipt_long_outlined,
                  color: AinakColors.cyan,
                ),
                title: Text(
                  '${widget.prefillSale!['invoice_no']}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Balance ${Money.inr(widget.prefillSale!['balance'] as num)}',
                  style: const TextStyle(fontSize: 11, color: AinakColors.red),
                ),
              ),
            ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'customer', label: Text('From customer')),
              ButtonSegment(value: 'supplier', label: Text('To supplier')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _party,
            decoration: const InputDecoration(labelText: 'Party name'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount ₹'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            dropdownColor: AinakColors.surfaceAlt,
            decoration: const InputDecoration(labelText: 'Mode'),
            items: const [
              'Cash',
              'UPI',
              'Card',
              'Bank',
              'Cheque',
            ].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setState(() => _mode = v ?? 'Cash'),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final amt = double.tryParse(_amount.text) ?? 0;
                    if (amt <= 0) {
                      await showError(context, 'Enter an amount');
                      return;
                    }
                    setState(() => _busy = true);
                    try {
                      await Repo.addPayment(
                        shopId: Session.activeShopId ?? 1,
                        type: _type,
                        partyName: _party.text.trim().isEmpty
                            ? 'Walk-in'
                            : _party.text.trim(),
                        amount: amt,
                        mode: _mode,
                        saleId: widget.prefillSale?['id'] as int?,
                        note: widget.prefillSale == null ? '' : 'Against bill',
                      );
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (e) {
                      if (context.mounted) {
                        setState(() => _busy = false);
                        await showError(context, e);
                      }
                    }
                  },
            icon: const Icon(Icons.check, size: 19),
            label: Text(_busy ? 'Saving…' : 'Save payment'),
          ),
        ],
      ),
    );
  }
}
