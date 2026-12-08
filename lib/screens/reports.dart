import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';

/// Day book, profit, GST summary and low-stock — each exportable as a PDF.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _month = Db_month.current;
  List<Map<String, dynamic>> _daily = [];
  Map<String, dynamic> _profit = {};
  Map<String, dynamic> _gst = {};
  List<Map<String, dynamic>> _low = [];
  List<Map<String, dynamic>> _top = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Owner / accountant: the whole business. Branch login: its own shop only,
  /// and the button that widens the view is not offered at all.
  bool _allShops = false;
  bool _canSeeAll = false;
  String get _scopeLabel => _allShops ? 'ALL SHOPS' : 'THIS SHOP';

  Future<void> _load() async {
    setState(() => _loading = true);
    _canSeeAll = await Repo.canSeeAllShops();
    if (!_canSeeAll) _allShops = false;
    final daily = await Repo.dailySales(month: _month, allShops: _allShops);
    final profit = await Repo.profit(month: _month, allShops: _allShops);
    final gst = await Repo.gstr1(month: _month, allShops: _allShops);
    final low = await Repo.lowStock(allShops: _allShops);
    final top = await Repo.topProducts(month: _month, allShops: _allShops);
    if (mounted) {
      setState(() {
        _daily = daily;
        _profit = profit;
        _gst = gst;
        _low = low;
        _top = top;
        _loading = false;
      });
    }
  }

  Future<void> _pdf(Future<String> Function() build, String label) async {
    try {
      final path = await build();
      await PdfService.share(path, text: 'The Ainak — $label');
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    // sqflite hands back Map<dynamic, dynamic>; copy it so the casts hold
    final rawTotals = _gst?['totals'];
    final totals = <String, dynamic>{
      if (rawTotals is Map) ...{
        for (final e in rawTotals.entries) '${e.key}': e.value,
      },
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Reports & PDFs')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                if (_canSeeAll)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text(
                            'This shop',
                            style: TextStyle(fontSize: 11),
                          ),
                          selected: !_allShops,
                          onSelected: (_) {
                            setState(() => _allShops = false);
                            _load();
                          },
                          backgroundColor: AinakColors.surfaceAlt,
                          selectedColor: AinakColors.brand.withValues(
                            alpha: 0.2,
                          ),
                          side: BorderSide(
                            color: !_allShops
                                ? AinakColors.brand
                                : AinakColors.line,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text(
                            'All shops',
                            style: TextStyle(fontSize: 11),
                          ),
                          selected: _allShops,
                          onSelected: (_) {
                            setState(() => _allShops = true);
                            _load();
                          },
                          backgroundColor: AinakColors.surfaceAlt,
                          selectedColor: AinakColors.brand.withValues(
                            alpha: 0.2,
                          ),
                          side: BorderSide(
                            color: _allShops
                                ? AinakColors.brand
                                : AinakColors.line,
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    const Text(
                      'Month',
                      style: TextStyle(fontSize: 12, color: AinakColors.muted),
                    ),
                    const SizedBox(width: 10),
                    for (final m in _recentMonths())
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m, style: const TextStyle(fontSize: 11)),
                          selected: _month == m,
                          onSelected: (_) {
                            setState(() => _month = m);
                            _load();
                          },
                          backgroundColor: AinakColors.surfaceAlt,
                          selectedColor: AinakColors.brand.withValues(
                            alpha: 0.2,
                          ),
                          side: BorderSide(
                            color: _month == m
                                ? AinakColors.brand
                                : AinakColors.line,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _kpi(
                      'Sales',
                      Money.inr(totals['total'] as num? ?? 0),
                      AinakColors.text,
                    ),
                    const SizedBox(width: 10),
                    _kpi(
                      'GST',
                      Money.inr(totals['gst'] as num? ?? 0),
                      AinakColors.cyan,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _kpi(
                      'Gross profit',
                      Money.inr(_profit['profit'] as num? ?? 0),
                      AinakColors.green,
                    ),
                    const SizedBox(width: 10),
                    _kpi('Bills', '${totals['bills'] ?? 0}', AinakColors.brand),
                  ],
                ),
                const SizedBox(height: 20),
                _exportTile(
                  'GST summary (GSTR-1 basis)',
                  'Rate-wise taxable value and tax for $_month',
                  Icons.percent,
                  () => PdfService.gstReport({..._gst, 'scope': _scopeLabel}),
                  'GST summary',
                ),
                _exportTile(
                  'Stock statement',
                  'Every item, quantity and value at cost',
                  Icons.inventory_2_outlined,
                  () async => PdfService.stockReport(
                    await Repo.stockAll(allShops: _allShops),
                    _scopeLabel,
                  ),
                  'stock statement',
                ),
                _exportTile(
                  'Payment ledger',
                  'All receipts and supplier payments',
                  Icons.payments_outlined,
                  () async => PdfService.paymentsReport(
                    await Repo.payments(
                      shopId: await Repo.shopScope(allShops: _allShops),
                    ),
                    _scopeLabel,
                  ),
                  'payment ledger',
                ),
                _exportTile(
                  'Sales register',
                  'Every bill in the month with balance',
                  Icons.receipt_long_outlined,
                  () async => PdfService.salesReport(
                    await Repo.sales(limit: 1000, allShops: _allShops),
                    _scopeLabel,
                  ),
                  'sales register',
                ),
                const SizedBox(height: 18),
                const Text(
                  'Day-wise sales',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AinakColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                if (_daily.isEmpty)
                  const Text(
                    'No sales in this month yet',
                    style: TextStyle(fontSize: 12, color: AinakColors.muted),
                  ),
                for (final d in _daily)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      title: Text(
                        Money.dateShort('${d['sale_date']}'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        '${d['bills']} bills · due ${Money.inr(d['due'] as num, decimals: false)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AinakColors.muted,
                        ),
                      ),
                      trailing: Text(
                        Money.inr(d['total'] as num),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                if (_top.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Best sellers this month',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AinakColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final t in _top)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.local_fire_department_outlined,
                          size: 18,
                          color: AinakColors.brand,
                        ),
                        title: Text(
                          '${t['name']}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        subtitle: Text(
                          '${t['qty']} sold · margin ${Money.inr(t['margin'] as num, decimals: false)}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AinakColors.muted,
                          ),
                        ),
                        trailing: Text(
                          Money.inr(t['revenue'] as num, decimals: false),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Low stock across shops',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AinakColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                if (_low.isEmpty)
                  const Text(
                    'Everything is above its reorder level',
                    style: TextStyle(fontSize: 12, color: AinakColors.muted),
                  ),
                for (final l in _low.take(25))
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: AinakColors.red,
                      ),
                      title: Text(
                        '${l['name']}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      subtitle: Text(
                        '${l['shop_code']} · min ${l['low_stock']}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AinakColors.muted,
                        ),
                      ),
                      trailing: Text(
                        '${l['qty']} left',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AinakColors.red,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  List<String> _recentMonths() {
    final now = DateTime.now();
    return [
      for (var i = 0; i < 3; i++)
        DateTime(now.year, now.month - i, 1).toIso8601String().substring(0, 7),
    ];
  }

  Widget _exportTile(
    String title,
    String sub,
    IconData icon,
    Future<String> Function() build,
    String label,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AinakColors.cyan, size: 20),
        title: Text(
          title,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          sub,
          style: const TextStyle(fontSize: 11, color: AinakColors.muted),
        ),
        trailing: const Icon(
          Icons.picture_as_pdf_outlined,
          color: AinakColors.brand,
          size: 20,
        ),
        onTap: () => _pdf(build, label),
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
                fontSize: 16,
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

/// Tiny helper so the month chips have a default without importing db.dart.
class Db_month {
  static String get current => DateTime.now().toIso8601String().substring(0, 7);
}
