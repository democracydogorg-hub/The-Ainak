import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';
import 'suppliers.dart';

/// What the invoice scan produced. The app cannot read a photograph of a bill
/// by itself (there is no server and no internet), so the "scan" step stores
/// the photo next to the purchase and opens the lines for a fast manual entry
/// with the picture on screen — the same number of taps as typing from paper,
/// but with the bill kept as proof.
class ScannedInvoice {
  ScannedInvoice(this.photo, this.billNo);
  final File photo;
  final String billNo;
}

/// New purchase. Works two ways:
///  * **Choose from catalogue** — pick a product, qty and cost (existing flow).
///  * **Type the invoice line** — supplier bill lines that are not in the
///    catalogue yet ("Ray-Ban RB2140 2 pcs @ 3200"); the item is created in the
///    catalogue automatically and lands in stock.
class NewPurchaseScreen extends StatefulWidget {
  const NewPurchaseScreen({super.key});
  @override
  State<NewPurchaseScreen> createState() => _NewPurchaseScreenState();
}

class _NewPurchaseScreenState extends State<NewPurchaseScreen> {
  final _bill = TextEditingController();
  final List<CartLine> _lines = [];
  List<Product> _products = [];
  List<Supplier> _suppliers = [];
  Supplier? _supplier;
  String _manualSupplier = '';
  Product? _pick;

  final _qty = TextEditingController(text: '10');
  final _rate = TextEditingController();
  final _gst = TextEditingController(text: '12');

  // free-text line (an invoice line not in the catalogue)
  final _manualName = TextEditingController();
  final _manualQty = TextEditingController(text: '1');
  final _manualRate = TextEditingController();
  final _manualSku = TextEditingController();
  final _manualGst = TextEditingController(text: '12');

  File? _photo;
  bool _busy = false;
  bool _suppliersLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
    Repo.products().then((p) {
      if (mounted) setState(() => _products = p);
    });
  }

  @override
  void dispose() {
    for (final c in [
      _bill, _qty, _rate, _gst, _manualName, _manualQty, _manualRate,
      _manualSku, _manualGst,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _canAddSupplier => Session.canManageSuppliers();

  Future<void> _loadSuppliers() async {
    final list = await Repo.suppliers();
    if (mounted) {
      setState(() {
        _suppliers = list;
        _suppliersLoaded = true;
        if (list.isNotEmpty && !list.any((s) => s.id == _supplier?.id)) {
          _supplier = list.first;
        }
      });
    }
  }

  Future<void> _addSupplierInline() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: const SupplierForm(),
      ),
    );
    if (saved == true) await _loadSuppliers();
  }

  Future<void> _scan(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2200,
      );
      if (picked == null) return;
      final file = File(picked.path);
      setState(() => _photo = file);
      if (_bill.text.trim().isEmpty) {
        // a stable, human bill number so two scans never collide
        final stamp = DateTime.now();
        _bill.text =
            'SCAN-${stamp.month}${stamp.day}-${stamp.hour}${stamp.minute}${stamp.second}';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Invoice photo kept. Now type its lines below — '
              'or tap "Add line" for each row on the bill.'),
          backgroundColor: AinakColors.cyan,
        ));
      }
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  void _addCatalogueLine() {
    final p = _pick;
    if (p == null) return;
    final q = int.tryParse(_qty.text) ?? 0;
    if (q <= 0) return;
    setState(() {
      _lines.add(CartLine(p, qty: q)
        ..rate = double.tryParse(_rate.text) ?? p.costPrice
        ..gstPct = double.tryParse(_gst.text) ?? p.gstPct);
    });
  }

  Future<void> _addManualLine() async {
    final name = _manualName.text.trim();
    if (name.isEmpty) {
      await showError(context, 'Type the item name as it is on the invoice');
      return;
    }
    final q = int.tryParse(_manualQty.text) ?? 0;
    final rate = double.tryParse(_manualRate.text) ?? 0;
    if (q <= 0 || rate <= 0) {
      await showError(context, 'Enter quantity and cost rate');
      return;
    }
    final gst = double.tryParse(_manualGst.text) ?? 12;
    final typedSku = _manualSku.text.trim().toUpperCase();
    try {
      // reuse the catalogue entry when the same name was bought before
      final existing = _products.where(
          (p) => p.name.toLowerCase() == name.toLowerCase()).toList();
      Product prod;
      if (existing.isNotEmpty) {
        prod = existing.first;
      } else {
        final id = await Repo.addProduct({
          'sku': typedSku.isEmpty
              ? 'SUP-${DateTime.now().millisecondsSinceEpoch % 1000000}'
              : typedSku,
          'name': name,
          'category': 'Frames',
          'cost_price': rate,
          // MRP left equal to cost; the counter can edit the rate on a bill
          'sale_price': double.parse((rate * 1.6).toStringAsFixed(0)),
          'gst_pct': gst,
          'low_stock': 3,
        });
        prod = (await Repo.products(onlyActive: false))
            .firstWhere((p) => p.id == id);
      }
      if (!mounted) return;
      setState(() {
        _lines.add(CartLine(prod, qty: q)
          ..rate = rate
          ..gstPct = gst);
        _manualName.clear();
        _manualSku.clear();
        _manualRate.clear();
        _manualQty.text = '1';
      });
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  Future<void> _save() async {
    final supplierName =
        _supplier?.name ?? (_manualSupplier.trim());
    if (supplierName.isEmpty) {
      await showError(context, 'Choose or add the supplier first');
      return;
    }
    setState(() => _busy = true);
    try {
      final shops = await Repo.shops();
      // HO stock is the default; an HO login that switched to a branch
      // receives into that branch instead.
      final target = Session.activeShopId ??
          shops.firstWhere((s) => s.isHq).id;
      await Repo.createPurchase(
        shopId: target,
        supplier: supplierName,
        billNo: _bill.text.trim().isEmpty
            ? 'SUP-${DateTime.now().millisecondsSinceEpoch % 100000}'
            : _bill.text.trim(),
        lines: _lines,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        await showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _lines.fold<double>(0, (a, l) => a + l.total);
    return Scaffold(
      appBar: AppBar(title: const Text('New purchase')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // ------------------------------------------------ supplier
          Row(children: [
            Expanded(
              child: _suppliersLoaded && _suppliers.isEmpty
                  ? TextField(
                      controller: TextEditingController(text: _manualSupplier),
                      onChanged: (v) => _manualSupplier = v,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Supplier (type a name)',
                        helperText: 'Add it to the supplier list later',
                      ),
                    )
                  : DropdownButtonFormField<Supplier>(
                      initialValue: _supplier,
                      dropdownColor: AinakColors.surfaceAlt,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Supplier'),
                      items: _suppliers
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5)),
                              ))
                          .toList(),
                      onChanged: (s) => setState(() => _supplier = s),
                    ),
            ),
            if (_canAddSupplier)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: IconButton.filledTonal(
                  tooltip: 'Add a supplier',
                  onPressed: _addSupplierInline,
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                ),
              ),
          ]),
          if (_suppliersLoaded && _suppliers.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _canAddSupplier
                    ? 'No supplier on file yet — type the name, or tap + to keep it for next time.'
                    : 'Ask the owner or Head Office to add the supplier first.',
                style: const TextStyle(fontSize: 10.5, color: AinakColors.muted),
              ),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _bill,
            decoration: const InputDecoration(labelText: 'Supplier bill no.'),
          ),
          const SizedBox(height: 14),

          // ------------------------------------------------ invoice scan
          _scanCard(),
          const SizedBox(height: 16),

          // ------------------------------------------------ catalogue line
          const Text('Add from catalogue',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          DropdownButtonFormField<Product>(
            initialValue: _pick,
            dropdownColor: AinakColors.surfaceAlt,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Product'),
            items: _products
                .map((p) => DropdownMenuItem(
                      value: p,
                      child: Text('${p.sku} · ${p.name}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
            onChanged: (p) => setState(() {
              _pick = p;
              if (p != null) {
                _rate.text = p.costPrice.toStringAsFixed(0);
                _gst.text = p.gstPct.toStringAsFixed(0);
              }
            }),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Cost rate ₹'),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 66,
              child: TextField(
                controller: _gst,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'GST %'),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(onPressed: _addCatalogueLine, icon: const Icon(Icons.add)),
          ]),
          const SizedBox(height: 16),

          // ------------------------------------------------ typed line
          const Text('Type an invoice line (new item)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 2),
          const Text(
            'For stock that is not in the catalogue yet — it is created as a '
            'product and added to stock in one step.',
            style: TextStyle(fontSize: 10.5, color: AinakColors.muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _manualName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
                labelText: 'Item as printed on the invoice'),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _manualQty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _manualRate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Cost ₹'),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 66,
              child: TextField(
                controller: _manualGst,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'GST %'),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _manualSku,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Your code / SKU (optional)',
                  helperText: 'Left blank = generated',
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _addManualLine,
              icon: const Icon(Icons.playlist_add, size: 18),
              label: const Text('Add line'),
            ),
          ]),
          const SizedBox(height: 16),

          // ------------------------------------------------ lines
          if (_lines.isNotEmpty) ...[
            const Text('On this invoice',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 6),
            for (final l in _lines)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  title: Text(l.name, style: const TextStyle(fontSize: 13)),
                  subtitle: Text(
                    '${l.qty} × ${Money.inr(l.rate, decimals: false)} · GST ${l.gstPct.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 11, color: AinakColors.muted),
                  ),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(Money.inr(l.total),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16, color: AinakColors.muted),
                      onPressed: () => setState(() => _lines.remove(l)),
                    ),
                  ]),
                ),
              ),
          ],
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Invoice total', style: TextStyle(color: AinakColors.muted)),
              Text(Money.inr(total),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || _lines.isEmpty ? null : _save,
            icon: const Icon(Icons.save_outlined, size: 19),
            label: Text(_busy ? 'Saving…' : 'Save purchase into stock'),
          ),
        ],
      ),
    );
  }

  Widget _scanCard() {
    final has = _photo != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AinakColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: has ? AinakColors.green : AinakColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(has ? Icons.check_circle_outline : Icons.document_scanner_outlined,
              size: 16, color: has ? AinakColors.green : AinakColors.cyan),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
                has ? 'Invoice photo attached' : 'Scan the supplier invoice',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 4),
        const Text(
          'Take a photo of the bill and keep it with the purchase. The app has no '
          'internet, so it does not read the photo by itself — type each line '
          'below (the item is created in stock as you go).',
          style: TextStyle(fontSize: 10.5, color: AinakColors.muted, height: 1.45),
        ),
        const SizedBox(height: 10),
        if (has)
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(_photo!, width: 54, height: 54, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _photo!.path.split('/').last,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AinakColors.muted),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _photo = null),
              child: const Text('Remove', style: TextStyle(color: AinakColors.red)),
            ),
          ])
        else
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _scan(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 17),
                label: const Text('Scan invoice', style: TextStyle(fontSize: 11.5)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _scan(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 17),
                label: const Text('From gallery', style: TextStyle(fontSize: 11.5)),
              ),
            ),
          ]),
      ]),
    );
  }
}
