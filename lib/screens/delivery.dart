import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'sales.dart';

/// Opens a saved (advance) bill for delivery: confirms what was sold, collects
/// the balance in full, marks it delivered and offers the final invoice PDF.
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.saleId});
  final int saleId;
  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  Map<String, dynamic>? _sale;
  String _mode = 'Cash';
  double? _amount;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await Repo.saleDetail(widget.saleId);
    if (mounted) {
      setState(() {
        _sale = s;
        _amount ??= (s?['balance'] as num?)?.toDouble() ?? 0;
      });
    }
  }

  double get _due => ((_sale?['balance'] as num?) ?? 0).toDouble();
  double get _paying => (_amount ?? _due).clamp(0, _due).toDouble();
  bool get _full => (_due - _paying).abs() < 0.005;

  Future<void> _deliver({required bool full}) async {
    setState(() => _busy = true);
    try {
      await Repo.deliverSale(
        widget.saleId,
        collectNow: _paying > 0,
        amount: full ? _due : _paying,
        mode: _mode,
      );
      final detail = await Repo.saleDetail(widget.saleId);
      final path = await PdfService.invoicePdf(detail!);
      if (!mounted) return;
      setState(() => _busy = false);
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => InvoiceScreen(
              saleId: widget.saleId, initialPdf: path, justCreated: full)));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AinakColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _sale;
    final rx = s?['rx'] as Map<String, dynamic>?;
    return Scaffold(
      appBar: AppBar(title: Text(s == null ? 'Delivery' : '${s['invoice_no']}')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.person_outline, size: 18, color: AinakColors.brand),
                        const SizedBox(width: 8),
                        Text(
                            '${(s['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : s['customer_name']}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text((s['customer_phone'] ?? '').toString(),
                            style: const TextStyle(fontSize: 11.5, color: AinakColors.muted)),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                          'Booked ${Money.dateShort('${s['sale_date']}')} · ${(s['items'] as List).length} items',
                          style: const TextStyle(fontSize: 11.5, color: AinakColors.muted)),
                    ]),
                  ),
                ),
                if (rx != null) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        const Icon(Icons.remove_red_eye_outlined, color: AinakColors.cyan, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Eye test ${rx['rx_no']}',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            Text(
                                'R ${rx['r_sph']}/${rx['r_cyl']} x ${rx['r_axis']}   L ${rx['l_sph']}/${rx['l_cyl']} x ${rx['l_axis']}',
                                style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Card(
                  child: Column(children: [
                    for (final it in (s['items'] as List).cast<Map<String, dynamic>>())
                      ListTile(
                        dense: true,
                        title: Text('${it['name']}', style: const TextStyle(fontSize: 13)),
                        subtitle: Text(
                            '${it['qty']} × ${Money.inr(it['rate'] as num, decimals: false)}',
                            style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                        trailing: Text(Money.inr(it['line_total'] as num),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                  ]),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      _kv('Bill total', Money.inr(s['total'] as num)),
                      _kv('Advance already received', Money.inr(s['paid'] as num)),
                      const Divider(height: 16),
                      _kv('Balance to collect', Money.inr(_due), strong: true, warn: _due > 0),
                    ]),
                  ),
                ),
                if (_due > 0.005) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (v) => setState(
                            () => _amount = double.tryParse(v) ?? 0),
                        decoration: InputDecoration(
                            labelText: 'Amount collecting now ₹',
                            hintText: _due.toStringAsFixed(0)),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    for (final m in ['Cash', 'UPI', 'Card'])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m, style: const TextStyle(fontSize: 11.5)),
                          selected: _mode == m,
                          onSelected: (_) => setState(() => _mode = m),
                          selectedColor: AinakColors.brand.withValues(alpha: 0.22),
                          backgroundColor: AinakColors.surfaceAlt,
                          side: BorderSide(color: _mode == m ? AinakColors.brand : AinakColors.line),
                          labelStyle: TextStyle(
                              fontSize: 11.5,
                              color: _mode == m ? AinakColors.brand : AinakColors.muted),
                        ),
                      ),
                  ]),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _busy || _due > 0.005 && !_full ? null : () => _deliver(full: _due > 0.005),
                  icon: _busy
                      ? const SizedBox(
                          height: 18, width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF101018)))
                      : const Icon(Icons.check_circle_outline, size: 19),
                  label: Text(_busy
                      ? 'Saving…'
                      : (_due > 0.005
                          ? 'Collect ${Money.inr(_due)} & deliver'
                          : 'Mark delivered')),
                ),
                if (_due <= 0.005)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('This order is fully paid — delivery just closes it.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                  ),
                if (_due > 0.005 && !_full)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        'Full payment of ${Money.inr(_due)} is needed at delivery. '
                        'Enter the full amount above (or leave it blank) to enable delivery.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: AinakColors.red, height: 1.4)),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => InvoiceScreen(saleId: widget.saleId))),
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('Open the bill / advance receipt'),
                ),
              ],
            ),
    );
  }

  Widget _kv(String k, String v, {bool strong = false, bool warn = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: Text(k,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AinakColors.muted)),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(v,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: strong ? 15 : 12.5,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                    color: warn ? AinakColors.red : AinakColors.text)),
          ),
        ]),
      );
}
