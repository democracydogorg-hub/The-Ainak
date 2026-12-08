import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'sales.dart';

/// Everything one branch is doing — opened by tapping the branch on the owner /
/// Head Office dashboard, or from the shop switcher. It is the same data the
/// branch sees on its own phone, read-only, so the owner never has to travel to
/// the counter to look at stock or last week's bills.
class BranchScreen extends StatefulWidget {
  const BranchScreen({super.key, required this.shop});
  final Shop shop;

  @override
  State<BranchScreen> createState() => _BranchScreenState();
}

class _BranchScreenState extends State<BranchScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  Map<String, dynamic>? _snap;
  List<Map<String, dynamic>> _stock = [];
  List<Map<String, dynamic>> _bills = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final snap = await Repo.shopSnapshot(widget.shop.id);
      final stock = await Repo.stockAt(widget.shop.id);
      final bills = await Repo.shopSales(widget.shop.id);
      if (!mounted) return;
      setState(() {
        _snap = snap;
        _stock = stock;
        _bills = bills;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: AinakColors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.shop;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.shortName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Text(
            '${s.code} · ${s.location}',
            style: const TextStyle(
                fontSize: 11,
                color: AinakColors.muted,
                fontWeight: FontWeight.w400),
          ),
        ]),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AinakColors.brand,
          labelColor: AinakColors.brand,
          unselectedLabelColor: AinakColors.muted,
          labelStyle:
              const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          tabs: const [
            Tab(height: 42, text: 'Overview'),
            Tab(height: 42, text: 'Stock'),
            Tab(height: 42, text: 'Bills'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [_overview(), _stockTab(), _billsTab()],
            ),
    );
  }

  Widget _overview() {
    final d = _snap!;
    final today = d['today'] as Map<String, dynamic>;
    final month = d['month'] as Map<String, dynamic>;
    final all = d['all'] as Map<String, dynamic>;
    final st = d['stock'] as Map<String, dynamic>;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
        children: [
          _big(Money.inr(today['total'] as num), "Today's takings",
              '${today['n']} bills · collected ${Money.inr(today['paid'] as num, decimals: false)}'),
          const SizedBox(height: 10),
          Row(children: [
            _tile('This month', Money.inr(month['total'] as num, decimals: false),
                '${month['n']} bills', AinakColors.cyan),
            const SizedBox(width: 10),
            _tile('Outstanding dues', Money.inr(all['due'] as num, decimals: false),
                'all bills', AinakColors.red),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _tile('Units on hand', '${st['units']}', 'pieces', AinakColors.brand),
            const SizedBox(width: 10),
            _tile('Stock value', Money.inr(st['value'] as num, decimals: false),
                'at cost', AinakColors.brand),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _tile('Low stock', '${st['low']}', 'items to reorder', AinakColors.red),
            const SizedBox(width: 10),
            _tile('Customers', '${d['customers']}', 'on file', AinakColors.green),
          ]),
          const SizedBox(height: 16),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.shopping_bag_outlined,
                    size: 19, color: AinakColors.cyan),
                title: const Text('Orders waiting for delivery',
                    style: TextStyle(fontSize: 13)),
                trailing: Text('${d['pending']}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AinakColors.cyan)),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined,
                    size: 19, color: AinakColors.muted),
                title: const Text('Bills all time', style: TextStyle(fontSize: 13)),
                trailing: Text(Money.inr(all['total'] as num, decimals: false),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _tabs.animateTo(1),
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Open stock', style: TextStyle(fontSize: 12)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _tabs.animateTo(2),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('Open bills', style: TextStyle(fontSize: 12)),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _stockTab() {
    final rows = _stock.where((r) => (r['qty'] as int) != 0).toList();
    if (rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text('No stock at this branch yet.\nSend goods from Head Office '
              'with a transfer.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AinakColors.muted, height: 1.5)),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = rows[i];
        final qty = r['qty'] as int;
        final low = qty <= (r['low_stock'] as int);
        return Card(
          child: ListTile(
            dense: true,
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: (low ? AinakColors.red : AinakColors.brand)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Text('$qty',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: low ? AinakColors.red : AinakColors.brand)),
            ),
            title: Text(r['name'] as String,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text('${r['sku']} · ${r['category']}',
                style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
            trailing: Text(Money.inr(r['value'] as num, decimals: false),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          ),
        );
      },
    );
  }

  Widget _billsTab() {
    if (_bills.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text('No bills at this branch yet.',
              style: TextStyle(color: AinakColors.muted)),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _bills.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final r = _bills[i];
          final bal = (r['balance'] as num).toDouble();
          return Card(
            child: ListTile(
              dense: true,
              title: Text(r['invoice_no'] as String,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${(r['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : r['customer_name']}'
                ' · ${Money.dateShort('${r['sale_date']}')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AinakColors.muted),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Money.inr(r['total'] as num, decimals: false),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(bal > 0.005 ? 'Due ${Money.inr(bal, decimals: false)}' : 'Paid',
                      style: TextStyle(
                          fontSize: 10.5,
                          color: bal > 0.005 ? AinakColors.red : AinakColors.green)),
                ],
              ),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => InvoiceScreen(saleId: r['id'] as int))),
            ),
          );
        },
      ),
    );
  }

  Widget _big(String value, String label, String sub) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(fontSize: 11.5, color: AinakColors.muted)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
            Text(sub,
                style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
          ]),
        ),
      );

  Widget _tile(String label, String value, String sub, Color color) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: const TextStyle(fontSize: 10.5, color: AinakColors.muted)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: color)),
              Text(sub,
                  style: const TextStyle(fontSize: 10, color: AinakColors.muted)),
            ]),
          ),
        ),
      );
}
