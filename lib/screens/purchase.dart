import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'purchase_new.dart';

/// Supplier purchases — owner and Head Office. The goods land in the target
/// shop's stock (HO by default); branches get theirs by transfer.
class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key});
  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await Repo.purchases();
    if (mounted)
      setState(() {
        _list = rows;
        _loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchases (Head Office)'),
        actions: [
          if (Session.canPurchase())
            IconButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NewPurchaseScreen()),
                );
                _load();
              },
              icon: const Icon(Icons.add),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No purchases yet.\nBuy from a supplier here — by typing the invoice or by scanning it — and the goods land in stock.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AinakColors.muted, height: 1.5),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final r = _list[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.local_shipping_outlined,
                      color: AinakColors.cyan,
                    ),
                    title: Text(
                      '${r['supplier']}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${r['shop_name']} · Bill ${r['bill_no']} · ${Money.dateShort('${r['bill_date']}')} · paid ${Money.inr(r['paid'] as num, decimals: false)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AinakColors.muted,
                      ),
                    ),
                    trailing: Text(
                      Money.inr(r['total'] as num),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: Session.canPurchase()
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NewPurchaseScreen()),
                );
                _load();
              },
              backgroundColor: AinakColors.brand,
              foregroundColor: const Color(0xFF101018),
              icon: const Icon(Icons.add),
              label: const Text('New purchase'),
            )
          : null,
    );
  }
}

