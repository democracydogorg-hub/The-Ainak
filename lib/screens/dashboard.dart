import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'branch.dart';
import 'sales.dart';

/// Home tab: today's numbers straight from the phone database.
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, this.scopeToShop = true});
  final bool scopeToShop;
  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  Map<String, dynamic>? _d;
  List<Map<String, dynamic>> _perf = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final d = await Repo.dashboard(shopId: Session.activeShopId);
    final perf = await Repo.shopPerformance(); // empty for a branch login
    if (mounted) {
      setState(() {
        _d = d;
        _perf = perf;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _d == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final d = _d!;
    final sales = d['sales'] as Map<String, dynamic>;
    final month = d['month'] as Map<String, dynamic>;
    final low = (d['low_stock'] as List).cast<Map<String, dynamic>>();
    final top = (d['top_products'] as List).cast<Map<String, dynamic>>();
    final recent = (d['recent_sales'] as List).cast<Map<String, dynamic>>();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today · ${Money.dateShort(d['date'] as String)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AinakColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Money.inr(sales['total'] as num),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AinakColors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${sales['n']} bills',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AinakColors.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _kpi(
                'Collected',
                Money.inr(sales['paid'] as num),
                Icons.savings_outlined,
                AinakColors.green,
              ),
              const SizedBox(width: 10),
              _kpi(
                'This month',
                Money.inr(month['total'] as num),
                Icons.trending_up,
                AinakColors.cyan,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _kpi(
                'Outstanding',
                Money.inr(d['dues'] as num),
                Icons.schedule,
                AinakColors.red,
              ),
              const SizedBox(width: 10),
              _kpi(
                'Stock value',
                Money.inr(d['stock_value'] as num),
                Icons.inventory_2_outlined,
                AinakColors.brand,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _sectionTitle('Stock position'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _mini('Units on hand', '${d['stock_units']}'),
                  _divider(),
                  _mini('HO godown', '${d['hq_stock_units']} units'),
                  _divider(),
                  _mini('HO value', Money.inr(d['hq_stock_value'] as num)),
                ],
              ),
            ),
          ),
          if (low.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionTitle('Low stock — reorder'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final r in low.take(6))
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        color: AinakColors.red,
                        size: 20,
                      ),
                      title: Text(
                        '${r['name']}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        '${r['sku']} · limit ${r['low_stock_limit']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AinakColors.muted,
                        ),
                      ),
                      trailing: Text(
                        '${r['qty']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AinakColors.red,
                          fontSize: 15,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (top.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionTitle('Best sellers today'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final r in top)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.star_outline,
                        color: AinakColors.brand,
                        size: 20,
                      ),
                      title: Text(
                        '${r['name']}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: Text(
                        '${r['sold']} sold · ${Money.inr(r['revenue'] as num, decimals: false)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AinakColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (_perf.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionTitle('Shop-wise (all branches) — tap a branch to open it'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final r in _perf)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        (r['is_hq'] == 1)
                            ? Icons.warehouse_outlined
                            : Icons.storefront_outlined,
                        size: 20,
                        color: (r['is_hq'] == 1)
                            ? AinakColors.cyan
                            : AinakColors.brand,
                      ),
                      title: Text(
                        '${r['shop_code']} · ${r['shop_name'].toString().replaceFirst('The Ainak — ', '')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () async {
                        final shop = (await Repo.shops())
                            .firstWhere((s) => s.id == (r['id'] as int));
                        if (!context.mounted) return;
                        await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => BranchScreen(shop: shop)));
                        _load();
                      },
                      subtitle: Text(
                        '${r['bills']} bills · due ${Money.inr(r['due'] as num, decimals: false)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AinakColors.muted,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Money.inr(r['revenue'] as num, decimals: false),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${r['units']} pcs',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AinakColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionTitle('Recent bills'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final r in recent)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.receipt_long_outlined,
                        size: 20,
                        color: AinakColors.muted,
                      ),
                      title: Text(
                        '${r['invoice_no']}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        '${(r['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : r['customer_name']} · ${r['shop_name'].toString().replaceFirst('The Ainak — ', '')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AinakColors.muted,
                        ),
                      ),
                      trailing: Text(
                        Money.inr(r['total'] as num, decimals: false),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => InvoiceScreen(saleId: r['id'] as int),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Data is stored only on this phone',
              style: TextStyle(
                fontSize: 11,
                color: AinakColors.muted.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String s) => Text(
    s,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AinakColors.muted,
      letterSpacing: 0.5,
    ),
  );

  Widget _divider() => Container(width: 1, height: 34, color: AinakColors.line);

  Widget _mini(String label, String value) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AinakColors.muted),
        ),
      ],
    ),
  );

  Widget _kpi(
    String label,
    String value,
    IconData icon,
    Color color,
  ) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AinakColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}
