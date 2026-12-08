import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';

/// Supplier purchases — Head Office only. The goods land in HO stock and the
/// branches pull them across with a transfer.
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
          if (Session.isOwner && !Session.isHqShop)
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
                  'No purchases yet.\nHO buys from the supplier here; the stock then moves to branches by transfer.',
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
                      'Bill ${r['bill_no']} · ${Money.dateShort('${r['bill_date']}')} · paid ${Money.inr(r['paid'] as num, decimals: false)}',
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
      floatingActionButton: Session.isOwner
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

class NewPurchaseScreen extends StatefulWidget {
  const NewPurchaseScreen({super.key});
  @override
  State<NewPurchaseScreen> createState() => _NewPurchaseScreenState();
}

class _NewPurchaseScreenState extends State<NewPurchaseScreen> {
  final _supplier = TextEditingController(text: 'Luxottica India');
  final _bill = TextEditingController();
  final List<CartLine> _lines = [];
  List<Product> _products = [];
  Product? _pick;
  final _qty = TextEditingController(text: '10');
  final _rate = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Repo.products().then((p) {
      if (mounted) setState(() => _products = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _lines.fold<double>(0, (a, l) => a + l.total);
    return Scaffold(
      appBar: AppBar(title: const Text('New purchase')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TextField(
            controller: _supplier,
            decoration: const InputDecoration(labelText: 'Supplier'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _bill,
            decoration: const InputDecoration(labelText: 'Supplier bill no.'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Add items',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<Product>(
            initialValue: _pick,
            dropdownColor: AinakColors.surfaceAlt,
            decoration: const InputDecoration(labelText: 'Product'),
            items: _products
                .map(
                  (p) => DropdownMenuItem(
                    value: p,
                    child: Text(
                      '${p.sku} · ${p.name}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                )
                .toList(),
            onChanged: (p) => setState(() {
              _pick = p;
              if (p != null) _rate.text = p.costPrice.toStringAsFixed(0);
            }),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Qty'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _rate,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cost rate ₹'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                onPressed: () {
                  final p = _pick;
                  if (p == null) return;
                  final q = int.tryParse(_qty.text) ?? 0;
                  if (q <= 0) return;
                  setState(() {
                    _lines.add(
                      CartLine(p, qty: q)
                        ..rate = double.tryParse(_rate.text) ?? p.costPrice,
                    );
                  });
                },
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final l in _lines)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                title: Text(
                  l.product.name,
                  style: const TextStyle(fontSize: 13),
                ),
                subtitle: Text(
                  '${l.qty} × ${Money.inr(l.rate, decimals: false)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AinakColors.muted,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Money.inr(l.total),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: AinakColors.muted,
                      ),
                      onPressed: () => setState(() => _lines.remove(l)),
                    ),
                  ],
                ),
              ),
            ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Invoice total',
                style: TextStyle(color: AinakColors.muted),
              ),
              Text(
                Money.inr(total),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || _lines.isEmpty
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      final hq = (await Repo.shops()).firstWhere((s) => s.isHq);
                      await Repo.createPurchase(
                        shopId: hq.id,
                        supplier: _supplier.text.trim(),
                        billNo: _bill.text.trim().isEmpty
                            ? 'SUP-${DateTime.now().millisecondsSinceEpoch % 100000}'
                            : _bill.text.trim(),
                        lines: _lines,
                      );
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      if (context.mounted) {
                        setState(() => _busy = false);
                        await showError(context, e);
                      }
                    }
                  },
            icon: const Icon(Icons.save_outlined, size: 19),
            label: Text(_busy ? 'Saving…' : 'Save purchase into HO stock'),
          ),
        ],
      ),
    );
  }
}
