import 'dart:io';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'delivery.dart';
import 'eye_test.dart';
import 'payments.dart';

/// Bills tab: every invoice in the phone database, with a PDF button on each.
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Map<String, dynamic>> _rows = [];
  final _search = TextEditingController();
  bool _loading = true;
  bool _allShops = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    if (!await Repo.canSeeAllShops())
      _allShops = false; // branch login: own shop only
    final rows = await Repo.sales(
      shopId: Session.activeShopId,
      allShops: _allShops,
      search: _search.text,
    );
    if (mounted)
      setState(() {
        _rows = rows;
        _loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final total = _rows.fold<double>(
      0,
      (a, r) => a + (r['total'] as num).toDouble(),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => _load(),
                  decoration: const InputDecoration(
                    hintText: 'Invoice no or customer',
                    prefixIcon: Icon(Icons.search, size: 20),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (Session.isOwner || Session.isAccountant)
                IconButton(
                  tooltip: _allShops
                      ? 'Showing all shops'
                      : 'Showing this shop',
                  onPressed: () {
                    setState(() => _allShops = !_allShops);
                    _load();
                  },
                  icon: Icon(
                    _allShops ? Icons.public : Icons.storefront_outlined,
                    color: _allShops ? AinakColors.cyan : AinakColors.muted,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                '${_rows.length} bills',
                style: const TextStyle(fontSize: 12, color: AinakColors.muted),
              ),
              const Spacer(),
              Text(
                Money.inr(total),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _rows.isEmpty
              ? const Center(
                  child: Text(
                    'No bills yet — create one in Billing',
                    style: TextStyle(color: AinakColors.muted),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final bal = (r['balance'] as num).toDouble();
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  InvoiceScreen(saleId: r['id'] as int),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Column(
                                  children: [
                                    Text(
                                      Money.dateShort('${r['sale_date']}')
                                          .substring(0, 5),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${r['shop_code']}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AinakColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${r['invoice_no']}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        (r['customer_name'] ?? '')
                                                .toString()
                                                .isEmpty
                                            ? 'Walk-in · ${r['payment_mode']}'
                                            : '${r['customer_name']} · ${r['payment_mode']}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AinakColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      Money.inr(r['total'] as num),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      bal > 0.005
                                          ? 'Due ${Money.inr(bal, decimals: false)}'
                                          : 'Paid',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: bal > 0.005
                                            ? AinakColors.red
                                            : AinakColors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// One bill: items, totals, and the PDF actions (share / print / save copy).
class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({
    super.key,
    required this.saleId,
    this.initialPdf,
    this.justCreated = false,
    this.justBooked = false,
  });
  final int saleId;
  final String? initialPdf;
  final bool justCreated;
  final bool justBooked;
  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  Map<String, dynamic>? _sale;
  String? _pdf;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pdf = widget.initialPdf;
    _load();
  }

  Future<void> _load() async {
    final s = await Repo.saleDetail(widget.saleId);
    if (mounted) setState(() => _sale = s);
  }

  Future<String> _ensurePdf() async {
    _pdf ??= await PdfService.invoicePdf(_sale!);
    return _pdf!;
  }

  Future<void> _act(Future<void> Function(String path) fn) async {
    setState(() => _busy = true);
    try {
      final p = await _ensurePdf();
      await fn(p);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF failed: $e'),
            backgroundColor: AinakColors.red,
          ),
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = _sale;
    return Scaffold(
      appBar: AppBar(
        title: Text(s == null ? 'Invoice' : '${s['invoice_no']}'),
        actions: [
          IconButton(
            tooltip: 'Share / save PDF',
            icon: const Icon(Icons.ios_share),
            onPressed: () => _act(
              (p) => PdfService.share(
                p,
                text: 'Invoice ${s?['invoice_no']} — The Ainak',
              ),
            ),
          ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                if (widget.justBooked)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AinakColors.cyan.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AinakColors.cyan.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.bookmark_added_outlined,
                          color: AinakColors.cyan,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Saved as NEW. It waits in Billing → SAVED until the spectacles are delivered.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AinakColors.cyan,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (widget.justCreated)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AinakColors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AinakColors.green.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: AinakColors.green,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Bill saved on this phone. PDF is ready.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AinakColors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s['shop_name']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${s['shop_address']} · GSTIN ${s['shop_gstin']}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AinakColors.muted,
                          ),
                        ),
                        const Divider(height: 18),
                        _kv('Invoice', '${s['invoice_no']}'),
                        _kv('Date', Money.dateShort('${s['sale_date']}')),
                        _kv(
                          'Customer',
                          (s['customer_name'] ?? '').toString().isEmpty
                              ? 'Walk-in'
                              : '${s['customer_name']}',
                        ),
                        if ((s['customer_phone'] ?? '').toString().isNotEmpty)
                          _kv('Phone', '${s['customer_phone']}'),
                        _kv('Payment', '${s['payment_mode']} · ${s['status']}'),
                        _kv(
                          'Tax',
                          (s['gst_mode'] ?? 'gst') == 'none'
                              ? 'No GST — cash memo'
                              : 'GST bill',
                        ),
                        _kv('Billed by', '${s['created_by']}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      for (final it
                          in (s['items'] as List).cast<Map<String, dynamic>>())
                        ListTile(
                          dense: true,
                          title: Text(
                            '${it['name']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            '${it['sku']} · ${it['qty']} × ${Money.inr(it['rate'] as num, decimals: false)} · GST ${(it['gst_pct'] as num).toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AinakColors.muted,
                            ),
                          ),
                          trailing: Text(
                            Money.inr(it['line_total'] as num),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (s['rx'] != null) ...[
                  const SizedBox(height: 10),
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RxDetailScreen(
                            rxId: (s['rx'] as Map)['id'] as int,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.remove_red_eye_outlined,
                                  size: 16,
                                  color: AinakColors.cyan,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Eye test ${(s['rx'] as Map)['rx_no']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: AinakColors.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _kv(
                              'Distance R',
                              '${(s['rx'] as Map)['r_sph']} / ${(s['rx'] as Map)['r_cyl']} x ${(s['rx'] as Map)['r_axis']}',
                            ),
                            _kv(
                              'Distance L',
                              '${(s['rx'] as Map)['l_sph']} / ${(s['rx'] as Map)['l_cyl']} x ${(s['rx'] as Map)['l_axis']}',
                            ),
                            if ('${(s['rx'] as Map)['near_r'] ?? ''}${(s['rx'] as Map)['near_l'] ?? ''}'
                                .trim()
                                .isNotEmpty)
                              _kv(
                                'Near R / L',
                                '${(s['rx'] as Map)['near_r']} / ${(s['rx'] as Map)['near_l']}',
                              ),
                            if ('${(s['rx'] as Map)['pd'] ?? ''}'.isNotEmpty)
                              _kv('PD', '${(s['rx'] as Map)['pd']}'),
                            if ('${(s['rx'] as Map)['lens_types'] ?? ''}'
                                .isNotEmpty)
                              _kv('Lens', '${(s['rx'] as Map)['lens_types']}'),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap to open / print the Rx slip',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AinakColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _kv('Taxable', Money.inr(s['subtotal'] as num)),
                        _kv('GST', Money.inr(s['gst_amount'] as num)),
                        if ((s['discount'] as num) > 0)
                          _kv(
                            'Discount',
                            '- ${Money.inr(s['discount'] as num)}',
                          ),
                        const Divider(height: 16),
                        _kv(
                          'Total',
                          Money.inr(s['total'] as num),
                          strong: true,
                        ),
                        _kv('Paid', Money.inr(s['paid'] as num)),
                        _kv(
                          'Balance',
                          Money.inr(s['balance'] as num),
                          strong: (s['balance'] as num) > 0,
                          warn: (s['balance'] as num) > 0,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _act(
                          (p) => PdfService.share(
                            p,
                            text:
                                'Invoice ${s['invoice_no']} — ${s['shop_name']}',
                          ),
                        ),
                  icon: const Icon(Icons.ios_share, size: 19),
                  label: Text(_busy ? 'Preparing…' : 'Share / save PDF'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _act(PdfService.printFile),
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: const Text('Print'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () =>
                                  _act((p) => PdfService.preview(p, 'Invoice')),
                        icon: const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 18,
                        ),
                        label: const Text('View PDF'),
                      ),
                    ),
                  ],
                ),
                if (_pdf != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Saved: ${_pdf!.split(Platform.pathSeparator).last}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AinakColors.muted,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                if ((s['balance'] as num) > 0.005)
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DeliveryScreen(saleId: widget.saleId),
                        ),
                      );
                      await _load();
                    },
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: const Text('Deliver & collect full payment'),
                  ),
                if ((s['balance'] as num) > 0.005) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RecordPaymentScreen(prefillSale: s),
                        ),
                      );
                      _load();
                    },
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: const Text('Part payment / receipt only'),
                  ),
                ],
                const SizedBox(height: 8),
                if ((s['status'] as String) != 'returned')
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AinakColors.surface,
                          title: const Text('Return this bill?'),
                          content: const Text(
                            'Stock goes back to the shop and the bill is marked returned.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text(
                                'Return',
                                style: TextStyle(color: AinakColors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await Repo.returnSale(widget.saleId);
                        await _load();
                      }
                    },
                    icon: const Icon(
                      Icons.assignment_return_outlined,
                      size: 18,
                      color: AinakColors.muted,
                    ),
                    label: const Text(
                      'Mark as returned',
                      style: TextStyle(color: AinakColors.muted),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _kv(String k, String v, {bool strong = false, bool warn = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              k,
              style: const TextStyle(fontSize: 12, color: AinakColors.muted),
            ),
            Flexible(
              child: Text(
                v,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: strong ? 14 : 12.5,
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                  color: warn ? AinakColors.red : AinakColors.text,
                ),
              ),
            ),
          ],
        ),
      );
}
