import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'delivery.dart';
import 'eye_test.dart';
import 'sales.dart';

/// Point of sale for the current shop.
///
/// Two ways out of the till:
///  * **NEW (advance booking)** — frame / lens / eye test taken now, any part
///    payment taken now, spectacles delivered later. Goods are still reserved
///    against the shop, so it is also the "purchase" entry.
///  * **SAVED (delivery & full payment)** — every waiting bill is listed; open
///    it, collect the balance in full and print the final invoice.
///
/// Rates of the lines can be edited or a line deleted right in the bill.
/// Head Office does not sell here (it moves stock to branches instead).
class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});
  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  List<Product> _all = [];
  final List<CartLine> _cart = [];
  final _search = TextEditingController();
  final _customer = TextEditingController();
  final _phone = TextEditingController();
  final _discount = TextEditingController(text: '0');
  final _cash = TextEditingController();
  String _mode = 'Cash';
  bool _loading = true;
  bool _saving = false;

  // ---- tax settings for this bill
  GstMode _gstMode = GstMode.gst;
  double? _gstBracket; // null = use each item's own rate
  static const _brackets = <double>[0, 5, 12, 18, 28];

  // ---- eye test attached to this bill
  EyeTest? _eyeTest;

  // ---- saved (advance) bills
  List<Map<String, dynamic>> _saved = [];
  bool _savedLoading = true;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted) setState(() {});
      if (_tabs.index == 1) _loadSaved();
    });
    _load();
    _loadSaved();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    _customer.dispose();
    _phone.dispose();
    _discount.dispose();
    _cash.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await Repo.products();
    if (mounted) {
      setState(() {
        _all = p;
        _loading = false;
      });
    }
  }

  Future<void> _loadSaved() async {
    if (mounted) setState(() => _savedLoading = true);
    final rows = await Repo.pendingDelivery(shopId: Session.activeShopId);
    if (mounted) {
      setState(() {
        _saved = rows;
        _savedLoading = false;
      });
    }
  }

  double get _subtotal => _cart.fold(0, (a, l) => a + l.base);

  double _rateFor(CartLine l) {
    if (_gstMode == GstMode.none) return 0;
    return _gstBracket ?? l.gstPct;
  }

  double get _gst => _cart.fold(0, (a, l) => a + l.base * _rateFor(l) / 100);
  double get _disc => (double.tryParse(_discount.text) ?? 0).clamp(0, _subtotal + _gst).toDouble();
  double get _total => double.parse((_subtotal + _gst - _disc).toStringAsFixed(2));

  /// Cash typed by the counter; empty means "full amount".
  double get _paidInput {
    final raw = _cash.text.trim();
    if (raw.isEmpty) return _total;
    return (double.tryParse(raw) ?? _total).clamp(0, _total).toDouble();
  }

  double get _balance => double.parse((_total - _paidInput).toStringAsFixed(2));

  void _add(Product p) {
    setState(() {
      if (p.category == kServiceCategory) {
        // services are never merged by product id — each one is its own line
        _cart.add(CartLine(p));
        return;
      }
      final i = _cart.indexWhere((l) => l.product.id == p.id);
      if (i >= 0) {
        _cart[i].qty++;
      } else {
        _cart.add(CartLine(p));
      }
    });
  }

  Future<void> _qty(CartLine l, int delta) async {
    if (!l.hasStock) {
      setState(() {
        l.qty += delta;
        if (l.qty <= 0) _cart.remove(l);
      });
      return;
    }
    final shopId = Session.activeShopId;
    final avail = shopId == null ? 0 : await ShopStock.of(shopId, l.product.id);
    if (delta > 0 && l.qty + 1 > avail) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Only $avail in this shop')));
      }
      return;
    }
    setState(() {
      l.qty += delta;
      if (l.qty <= 0) _cart.remove(l);
    });
  }

  /// Rate / GST edit for one line — the counter can change MRP on the spot.
  Future<void> _editLine(CartLine l) async {
    final rate = TextEditingController(text: l.rate.toStringAsFixed(2));
    final gst = TextEditingController(text: l.gstPct.toStringAsFixed(0));
    final qty = TextEditingController(text: '${l.qty}');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            left: 18, right: 18, top: 16, bottom: 18 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          Text(
              l.hasStock
                  ? '${l.product.sku} · MRP ${Money.inr(l.product.salePrice, decimals: false)}'
                  : 'Service / custom item · no stock',
              style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextField(
                controller: rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Rate ₹ (editable)'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: gst,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'GST %'),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() => _cart.remove(l));
                  Navigator.pop(ctx, false);
                },
                icon: const Icon(Icons.delete_outline, size: 18, color: AinakColors.red),
                label: const Text('Delete line', style: TextStyle(color: AinakColors.red)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () {
                  setState(() {
                    l.rate = double.tryParse(rate.text) ?? l.rate;
                    l.gstPct = double.tryParse(gst.text) ?? l.gstPct;
                    final q = int.tryParse(qty.text) ?? l.qty;
                    if (q <= 0) {
                      _cart.remove(l);
                    } else {
                      l.qty = q;
                    }
                  });
                  Navigator.pop(ctx, true);
                },
                child: const Text('Update line'),
              ),
            ),
          ]),
        ]),
      ),
    );
    rate.dispose();
    gst.dispose();
    qty.dispose();
    if (ok == true) setState(() {});
  }

  Future<void> _checkout({required bool advance}) async {
    final shopId = Session.activeShopId;
    if (shopId == null) return;
    if (_cart.isEmpty) return;

    // advance booking: the order is only taken once the eye test is recorded
    if (advance && (_eyeTest == null || _eyeTest!.isEmpty)) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AinakColors.surface,
          title: const Text('No eye test in this order'),
          content: const Text(
              'A spectacle order is normally booked after the eye test. '
              'Save the bill anyway?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Add eye test')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save anyway')),
          ],
        ),
      );
      if (go != true) {
        await _openEyeTest();
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final paid = advance ? _paidInput : _total;
      final res = await Repo.createSale(
        shopId: shopId,
        lines: _cart,
        discount: _disc,
        amountPaid: paid,
        mode: _mode,
        customerName: _customer.text,
        customerPhone: _phone.text,
        gstMode: _gstMode,
        gstRateOverride: _gstBracket,
        eyeTest: _eyeTest,
      );
      // New = order saved for delivery later; saved list picks it up.
      final path = await PdfService.invoicePdf((await Repo.saleDetail(res['id'] as int))!);
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _customer.clear();
        _phone.clear();
        _cash.clear();
        _discount.text = '0';
        _eyeTest = null;
        _saving = false;
      });
      await _loadSaved();
      if (!mounted) return;
      if (advance) {
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => InvoiceScreen(
                saleId: res['id'] as int,
                initialPdf: path,
                justCreated: true,
                justBooked: true)));
        _tabs.animateTo(1);
      } else {
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => InvoiceScreen(
                saleId: res['id'] as int, initialPdf: path, justCreated: true)));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AinakColors.red,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Session.isAccountant) {
      return _blocked('Accountant login is view-only',
          'Use the reports and payments pages. Billing is done by branch staff.');
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Container(
          decoration: BoxDecoration(
            color: AinakColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AinakColors.line),
          ),
          child: TabBar(
            controller: _tabs,
            indicator: BoxDecoration(
              color: AinakColors.brand.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(11),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: AinakColors.brand,
            unselectedLabelColor: AinakColors.muted,
            labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            tabs: [
              Tab(
                height: 44,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add_circle_outline, size: 16),
                  const SizedBox(width: 4),
                  const Flexible(
                    child: Text('NEW',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (_saved.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    _badge('${_saved.length}'),
                  ],
                ]),
              ),
              Tab(
                height: 44,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.inventory_2_outlined, size: 16),
                  const SizedBox(width: 4),
                  const Flexible(
                    child: Text('SAVED',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (_saved.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    _badge('${_saved.length}'),
                  ],
                ]),
              ),
            ],
          ),
        ),
      ),
      Expanded(child: _tabs.index == 0 ? _newBill() : _savedList()),
    ]);
  }

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: AinakColors.cyan.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AinakColors.cyan)),
      );

  // ============================================================ NEW bill
  Widget _newBill() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final q = _search.text.trim().toLowerCase();
    final list = q.isEmpty
        ? _all
        : _all.where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.sku.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            p.brand.toLowerCase().contains(q)).toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search frames, lenses, sunglasses, services…',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () => setState(() => _search.clear())),
          ),
        ),
      ),
      Expanded(
        child: list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.inventory_2_outlined, size: 44, color: AinakColors.muted),
                    const SizedBox(height: 12),
                    Text(
                        _all.isEmpty
                            ? 'No products yet.\nAdd your frames and lenses once in\nAll features → Products — then billing is one tap.'
                            : 'No item matches that search',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AinakColors.muted, height: 1.5)),
                  ]),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = list[i];
                  final inCart = _cart.where((l) => l.product.id == p.id);
                  final qty = inCart.isEmpty ? 0 : inCart.first.qty;
                  return Material(
                    color: AinakColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _add(p),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: AinakColors.brand.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Icon(_iconFor(p.category), size: 19, color: AinakColors.brand),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              Text('${p.sku} · ${p.category} · GST ${p.gstPct.toStringAsFixed(0)}%',
                                  style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                            ]),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(Money.inr(p.salePrice, decimals: false),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            if (qty > 0)
                              Text('$qty in bill',
                                  style: const TextStyle(fontSize: 10.5, color: AinakColors.green)),
                          ]),
                        ]),
                      ),
                    ),
                  );
                },
              ),
      ),
      _cartSheet(),
    ]);
  }

  Widget _cartSheet() {
    return Container(
      decoration: const BoxDecoration(
        color: AinakColors.surface,
        border: Border(top: BorderSide(color: AinakColors.line)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Text('${_cart.length} items',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(width: 8),
          if (Session.canSellService())
            Flexible(
              fit: FlexFit.loose,
              child: InkWell(
              onTap: _addServiceLine,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AinakColors.cyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AinakColors.cyan.withValues(alpha: 0.5)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.build_circle_outlined, size: 13, color: AinakColors.cyan),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text('Service / no stock',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AinakColors.cyan)),
                  ),
                ]),
              ),
              ),
            ),
          if (_gstMode == GstMode.none)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AinakColors.red.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('NO GST',
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AinakColors.red)),
            ),
          const Spacer(),
          Text(Money.inr(_total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
        ]),
        if (_cart.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _cart.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final l = _cart[i];
                return Container(
                  width: 235,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AinakColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AinakColors.line),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Row(children: [
                      Expanded(
                        child: Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11.5,
                                color: l.hasStock ? AinakColors.text : AinakColors.cyan)),
                      ),
                      if (!l.hasStock)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Text('no stock',
                              style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: AinakColors.cyan)),
                        ),
                      InkWell(
                        onTap: () => setState(() => _cart.remove(l)),
                        child: const Icon(Icons.close, size: 14, color: AinakColors.muted),
                      ),
                    ]),
                    const SizedBox(height: 2),
                    Row(children: [
                      _stepBtn(Icons.remove, () => _qty(l, -1)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text('${l.qty}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                      _stepBtn(Icons.add, () => _qty(l, 1)),
                      const Spacer(),
                      // tap the rate to change it (or delete the line)
                      InkWell(
                        onTap: () => _editLine(l),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: AinakColors.bg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AinakColors.line),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('₹${l.rate.toStringAsFixed(0)} @${_rateFor(l).toStringAsFixed(0)}%',
                                style: const TextStyle(fontSize: 10.5, color: AinakColors.cyan)),
                            const Icon(Icons.edit, size: 10, color: AinakColors.cyan),
                          ]),
                        ),
                      ),
                    ]),
                  ]),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // ---- GST for this bill: item rates / one bracket / no GST
          Row(children: [
            Expanded(
              child: SegmentedButton<GstMode>(
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11.5)),
                ),
                segments: const [
                  ButtonSegment(value: GstMode.gst, label: Text('GST bill')),
                  ButtonSegment(value: GstMode.none, label: Text('No GST')),
                ],
                selected: {_gstMode},
                onSelectionChanged: (v) => setState(() {
                  _gstMode = v.first;
                  if (_gstMode == GstMode.none) _gstBracket = null;
                }),
              ),
            ),
            if (_eyeTest != null) ...[
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Eye test attached — edit',
                onPressed: _openEyeTest,
                icon: const Icon(Icons.remove_red_eye_outlined, size: 18, color: AinakColors.cyan),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _openEyeTest,
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 16, color: AinakColors.cyan),
                  label: const Text('Eye test', style: TextStyle(fontSize: 11.5)),
                ),
              ),
          ]),
          if (_gstMode == GstMode.gst) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _bracketChip('Item rate', null),
                  for (final b in _brackets) _bracketChip('${b.toStringAsFixed(0)}%', b),
                ],
              ),
            ),
          ],
          if (_eyeTest != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                const Icon(Icons.check_circle_outline, size: 14, color: AinakColors.cyan),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Rx attached · ${_eyeTest!.summary}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AinakColors.cyan)),
                ),
                GestureDetector(
                  onTap: () => setState(() => _eyeTest = null),
                  child: const Text('remove',
                      style: TextStyle(fontSize: 10.5, color: AinakColors.muted)),
                ),
              ]),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _customer,
                decoration: const InputDecoration(
                  hintText: 'Customer name (optional)',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 118,
              child: TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'Phone',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _discount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Discount ₹',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _cash,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Advance received ₹',
                  hintText: 'blank = full',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            for (final m in ['Cash', 'UPI', 'Card', 'Credit'])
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
          if (_balance > 0.005)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('Balance on delivery ${Money.inr(_balance)}',
                    style: const TextStyle(fontSize: 11, color: AinakColors.red)),
              ]),
            ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _saving ? null : () => _checkout(advance: true),
                icon: _saving
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF101018)))
                    : const Icon(Icons.bookmark_add_outlined, size: 19),
                label: Text(_saving
                    ? 'Saving…'
                    : (_balance > 0.005 ? 'Save as NEW (advance)' : 'Save & bill now')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() {
                  _cart.clear();
                  _discount.text = '0';
                  _cash.clear();
                  _eyeTest = null;
                }),
                child: const Text('Clear'),
              ),
            ),
          ]),
        ] else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('Tap an item above to start a bill',
                style: TextStyle(fontSize: 12, color: AinakColors.muted)),
          ),
      ]),
    );
  }

  // ========================================================== SAVED bills
  Widget _savedList() {
    if (_savedLoading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _loadSaved,
      child: _saved.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(28),
              children: const [
                SizedBox(height: 60),
                Icon(Icons.inventory_2_outlined, size: 52, color: AinakColors.muted),
                SizedBox(height: 14),
                Text('No saved orders',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text(
                  'Bills booked in NEW with an advance / eye test wait here.\n'
                  'When the customer comes to collect the spectacles, open the bill, '
                  'take the full payment and print the invoice.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AinakColors.muted, height: 1.5),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: _saved.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final r = _saved[i];
                final bal = (r['balance'] as num).toDouble();
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => DeliveryScreen(saleId: r['id'] as int)));
                      _loadSaved();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      child: Row(children: [
                        Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                            color: AinakColors.cyan.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.shopping_bag_outlined,
                              size: 19, color: AinakColors.cyan),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                                '${(r['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : r['customer_name']}',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            Text(
                                '${r['invoice_no']} · ${Money.dateShort('${r['sale_date']}')}'
                                '${(r['rx_no'] ?? '') == null ? '' : ' · Rx'}',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(Money.inr(r['total'] as num),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          Text(bal > 0.005 ? 'Due ${Money.inr(bal, decimals: false)}' : 'Fully paid',
                              style: TextStyle(
                                  fontSize: 10.5,
                                  color: bal > 0.005 ? AinakColors.red : AinakColors.green)),
                        ]),
                      ]),
                    ),
                  ),
                );
              },
            ),
    );
  }

  // ============================================================= helpers
  Widget _bracketChip(String label, double? value) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 11)),
          selected: _gstBracket == value,
          onSelected: (_) => setState(() => _gstBracket = value),
          backgroundColor: AinakColors.surfaceAlt,
          selectedColor: AinakColors.cyan.withValues(alpha: 0.18),
          side: BorderSide(color: _gstBracket == value ? AinakColors.cyan : AinakColors.line),
          labelStyle: TextStyle(
              fontSize: 11,
              color: _gstBracket == value ? AinakColors.cyan : AinakColors.muted),
          visualDensity: VisualDensity.compact,
        ),
      );


  /// Bill work with no stock behind it: an eye test, a repair, fitting,
  /// delivery, a special order — or any item the shop does not keep in the
  /// catalogue. Nothing is checked against stock and nothing is deducted.
  Future<void> _addServiceLine() async {
    final presets = <String, double>{
      'Eye test / refraction': 300,
      'Spectacle fitting & adjustment': 200,
      'Repair (screw / nose pad / temple)': 150,
      'Lens edging & fitting': 250,
      'Frame replacement': 0,
      'Home delivery': 100,
      'Other work / item (type below)': 0,
    };
    final name = TextEditingController();
    final rate = TextEditingController();
    final gst = TextEditingController(text: '0');
    final qty = TextEditingController(text: '1');
    String preset = 'Eye test / refraction';
    rate.text = presets[preset]!.toStringAsFixed(0);

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            left: 18, right: 18, top: 16, bottom: 18 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Bill without stock',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              const Text(
                'Eye test, repair, fitting, delivery or any item not in the catalogue. '
                'Stock is not checked and not reduced.',
                style: TextStyle(fontSize: 11, color: AinakColors.muted, height: 1.4),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: preset,
                dropdownColor: AinakColors.surfaceAlt,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'What is it?'),
                items: presets.keys
                    .map((k) => DropdownMenuItem(
                        value: k,
                        child: Text(k,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5))))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  preset = v;
                  rate.text = presets[v]!.toStringAsFixed(0);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Item description on the bill (optional)',
                  hintText: 'e.g. Zeiss 1.67 progressive pair — repair of left temple',
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Qty'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: rate,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Rate ₹'),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 70,
                  child: TextField(
                    controller: gst,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'GST %'),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add to bill'),
              ),
            ]),
      ),
    );
    final text = name.text.trim();
    final r = double.tryParse(rate.text) ?? 0;
    final q = int.tryParse(qty.text) ?? 1;
    final g = double.tryParse(gst.text) ?? 0;
    name.dispose();
    rate.dispose();
    gst.dispose();
    qty.dispose();
    if (ok != true || !mounted) return;
    final label = text.isEmpty ? preset : text;
    setState(() {
      _cart.add(CartLine.custom(
        name: label,
        qty: q <= 0 ? 1 : q,
        rate: r < 0 ? 0 : r,
        gstPct: g,
        isService: preset != 'Other work / item (type below)',
      ));
    });
  }

  Future<void> _openEyeTest() async {
    final res = await showModalBottomSheet<EyeTest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => EyeTestSheet(
        initial: _eyeTest,
        customerName: _customer.text,
        customerPhone: _phone.text,
      ),
    );
    if (res != null && mounted) setState(() => _eyeTest = res);
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 22, height: 22,
          decoration: BoxDecoration(
            color: AinakColors.bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AinakColors.line),
          ),
          child: Icon(icon, size: 13),
        ),
      );

  Widget _blocked(String title, String body) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.storefront_outlined, size: 52, color: AinakColors.muted),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AinakColors.muted, height: 1.45)),
          ]),
        ),
      );

  static IconData _iconFor(String c) {
    switch (c) {
      case 'Sunglasses':
        return Icons.wb_sunny_outlined;
      case 'Lenses':
        return Icons.blur_circular;
      case 'Contact Lenses':
        return Icons.remove_red_eye_outlined;
      case 'Solutions':
        return Icons.water_drop_outlined;
      default:
        return Icons.visibility_outlined;
    }
  }
}

/// Small helper to read stock without pulling the whole repo in a widget.
class ShopStock {
  static Future<int> of(int shopId, int productId) async {
    final rows = await Repo.stockFor(shopId);
    final hit = rows.where((r) => r['id'] == productId);
    return hit.isEmpty ? 0 : hit.first['qty'] as int;
  }
}
