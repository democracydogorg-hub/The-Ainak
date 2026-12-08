import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';

/// HO → branch stock movement: the spine of the multi-shop setup.
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});
  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  List<Shop> _shops = [];
  List<Map<String, dynamic>> _history = [];
  int? _from;
  int? _to;
  Product? _product;
  List<Product> _products = [];
  final _qty = TextEditingController(text: '5');
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Owner / HO: HO is the sender, any branch the receiver.
  /// A branch login: its own shop is the sender, and it can only move stock
  /// to the Head Office. It cannot reach into another branch.
  bool _branchMode = false;
  List<Shop> _toShops = [];

  Future<void> _init() async {
    final shops = await Repo.shops();
    final products = await Repo.products();
    final history = await Repo.transfers();
    final scope = await Repo.shopScope();
    final branchMode = scope != null && !Session.isHqShop;
    final me = branchMode ? shops.where((s) => s.id == scope).toList() : shops;
    if (mounted) {
      setState(() {
        _branchMode = branchMode;
        _shops = me.isEmpty ? shops : me;
        _products = products;
        _history = history;
        _from = branchMode
            ? _shops.first.id
            : shops.firstWhere((s) => s.isHq, orElse: () => shops.first).id;
        _to = branchMode
            ? shops.firstWhere((s) => s.isHq, orElse: () => shops.first).id
            : shops.firstWhere((s) => !s.isHq, orElse: () => shops.first).id;
        // A branch may only send stock to the Head Office.
        _toShops = branchMode
            ? shops.where((s) => s.isHq).toList()
            : shops.where((s) => !s.isHq).toList();
        _loading = false;
      });
    }
  }

  Future<void> _reload() async {
    final h = await Repo.transfers();
    if (mounted) setState(() => _history = h);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Stock transfer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (_branchMode)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'A branch sends stock back to the Head Office. New stock reaches '
                'you from HO — you cannot pull another branch\'s stock.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AinakColors.muted,
                  height: 1.4,
                ),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: _from,
                    isExpanded: true,
                    dropdownColor: AinakColors.surfaceAlt,
                    decoration: const InputDecoration(labelText: 'From shop'),
                    items: _shops
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              s.shortName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _branchMode
                        ? null
                        : (v) => setState(() => _from = v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: _to,
                    isExpanded: true,
                    dropdownColor: AinakColors.surfaceAlt,
                    decoration: const InputDecoration(labelText: 'To shop'),
                    items: _toShops
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              s.shortName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _branchMode
                        ? null
                        : (v) => setState(() => _to = v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<Product>(
                    initialValue: _product,
                    isExpanded: true,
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
                    onChanged: (v) => setState(() => _product = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _busy ? null : _submit,
                    icon: const Icon(Icons.swap_horiz, size: 19),
                    label: Text(_busy ? 'Moving…' : 'Transfer stock'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Recent transfers',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AinakColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (_history.isEmpty)
            const Text(
              'No transfers yet',
              style: TextStyle(fontSize: 12, color: AinakColors.muted),
            ),
          for (final r in _history)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.move_down,
                  size: 18,
                  color: AinakColors.cyan,
                ),
                title: Text(
                  '${r['product_name']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
                subtitle: Text(
                  '${r['from_name'].toString().replaceFirst('The Ainak — ', '')} → ${r['to_name'].toString().replaceFirst('The Ainak — ', '')} · ${Money.dateShort('${r['transfer_date']}')}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AinakColors.muted,
                  ),
                ),
                trailing: Text(
                  '${r['qty']} pcs',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_from == null || _to == null || _product == null) {
      await showError(context, 'Pick the shops and the product');
      return;
    }
    setState(() => _busy = true);
    try {
      await Repo.transfer(
        fromShop: _from!,
        toShop: _to!,
        productId: _product!.id,
        qty: int.tryParse(_qty.text) ?? 0,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stock moved'),
            backgroundColor: AinakColors.green,
          ),
        );
      }
      await _reload();
    } catch (e) {
      if (mounted) await showError(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }
}
