import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';

/// Catalogue: add or edit frames, lenses, sunglasses, solutions.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<Product> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final p = await Repo.products(onlyActive: false);
    if (mounted) setState(() {
      _items = p;
      _loading = false;
    });
  }

  Future<void> _edit([Product? p]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _ProductForm(product: p),
      ),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          if (Session.canEditProducts())
            IconButton(onPressed: () => _edit(), icon: const Icon(Icons.add)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final p = _items[i];
                return Card(
                  child: ListTile(
                    title: Text(p.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${p.sku} · ${p.category} · cost ${Money.inr(p.costPrice, decimals: false)} · GST ${p.gstPct.toStringAsFixed(0)}%',
                        style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                    onTap: Session.canEditProducts() ? () => _edit(p) : null,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(Money.inr(p.salePrice, decimals: false),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (Session.canEditProducts())
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AinakColors.muted),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: AinakColors.surface,
                                title: Text('Remove "${p.name}"?'),
                                content: const Text(
                                    'If this item was already billed it is only hidden from '
                                    'the catalogue, so old bills and GST reports stay correct.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('Cancel')),
                                  TextButton(onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Remove',
                                          style: TextStyle(color: AinakColors.red))),
                                ],
                              ),
                            );
                            if (ok != true) return;
                            final gone = await Repo.deleteProduct(p.id);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(gone
                                    ? 'Product deleted'
                                    : 'Product hidden (it appears in past bills)')));
                            _load();
                          },
                        ),
                    ]),
                  ),
                );
              },
            ),
      floatingActionButton: Session.canEditProducts()
          ? FloatingActionButton.extended(
              onPressed: () => _edit(),
              backgroundColor: AinakColors.brand,
              foregroundColor: const Color(0xFF101018),
              icon: const Icon(Icons.add),
              label: const Text('New product'),
            )
          : null,
    );
  }
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({this.product});
  final Product? product;
  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _brand = TextEditingController(text: widget.product?.brand ?? '');
  late final _cost = TextEditingController(text: widget.product?.costPrice.toStringAsFixed(0) ?? '');
  late final _sale = TextEditingController(text: widget.product?.salePrice.toStringAsFixed(0) ?? '');
  late final _gst = TextEditingController(text: widget.product?.gstPct.toStringAsFixed(0) ?? '12');
  late final _low = TextEditingController(text: '${widget.product?.lowStock ?? 5}');
  late String _cat = widget.product?.category ?? 'Frames';
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.product == null ? 'New product' : 'Edit product',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Item name')),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: _sku, decoration: const InputDecoration(labelText: 'SKU / code'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _brand, decoration: const InputDecoration(labelText: 'Brand'))),
        ]),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _cat,
          dropdownColor: AinakColors.surfaceAlt,
          decoration: const InputDecoration(labelText: 'Category'),
          items: const ['Frames', 'Sunglasses', 'Lenses', 'Contact Lenses', 'Solutions', 'Accessories']
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (v) => setState(() => _cat = v ?? 'Frames'),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: _cost, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cost ₹'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _sale, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'MRP ₹'))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: _gst, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'GST %'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _low, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Low stock alert'))),
        ]),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy
              ? null
              : () async {
                  if (_name.text.trim().isEmpty || _sku.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Name and SKU are required')));
                    return;
                  }
                  setState(() => _busy = true);
                  try {
                    final data = <String, dynamic>{
                      'sku': _sku.text.trim(),
                      'name': _name.text.trim(),
                      'brand': _brand.text.trim(),
                      'category': _cat,
                      'cost_price': double.tryParse(_cost.text) ?? 0,
                      'sale_price': double.tryParse(_sale.text) ?? 0,
                      'gst_pct': double.tryParse(_gst.text) ?? 12,
                      'low_stock': int.tryParse(_low.text) ?? 5,
                    };
                    if (widget.product == null) {
                      await Repo.addProduct(data);
                    } else {
                      await Repo.updateProduct(widget.product!.id, data);
                    }
                    if (context.mounted) Navigator.pop(context, true);
                  } catch (e) {
                    if (context.mounted) {
                      setState(() => _busy = false);
                      await showError(context, e);
                    }
                  }
                },
          child: Text(_busy ? 'Saving…' : 'Save product'),
        ),
      ]),
    );
  }
}
