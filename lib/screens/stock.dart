import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../theme.dart';
import 'transfer.dart';

/// Stock tab: what this shop holds, what the whole chain holds, and what needs
/// reordering. Exportable as a PDF.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _all = false;
  bool _canSeeAll = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _canSeeAll = await Repo.canSeeAllShops();
    if (!_canSeeAll) _all = false;
    final scope = await Repo.shopScope(allShops: _all);
    final rows = _all || scope == null
        ? await Repo.stockAll(allShops: _all)
        : await Repo.stockFor(scope);
    if (mounted) {
      setState(() {
        _rows = rows;
        _loading = false;
      });
    }
  }

  Future<void> _export() async {
    final path = await PdfService.stockReport(
      _rows,
      _all ? 'ALL SHOPS' : 'THIS SHOP ONLY',
    );
    await PdfService.share(path, text: 'The Ainak — stock statement');
  }

  @override
  Widget build(BuildContext context) {
    final units = _rows.fold<int>(0, (a, r) => a + (r['qty'] as int));
    final value = _rows.fold<double>(
      0,
      (a, r) => a + (r['value'] as num).toDouble(),
    );
    final low = _rows
        .where((r) => (r['qty'] as int) <= (r['low_stock'] as int))
        .length;

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1B1B2A), Color(0xFF14141F)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AinakColors.line),
          ),
          child: Row(
            children: [
              _stat('$units', 'pieces'),
              _stat(Money.inr(value, decimals: false), 'at cost'),
              _stat('$low', 'low stock', warn: low > 0),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Flexible(
                child: ChoiceChip(
                label: const Text(
                  'This shop',
                  style: TextStyle(fontSize: 11.5),
                ),
                selected: !_all,
                onSelected: (_) {
                  setState(() => _all = false);
                  _load();
                },
                backgroundColor: AinakColors.surfaceAlt,
                selectedColor: AinakColors.brand.withValues(alpha: 0.2),
                side: BorderSide(
                  color: _all ? AinakColors.line : AinakColors.brand,
                ),
              ),
              ),
              if (_canSeeAll) const SizedBox(width: 8),
              if (_canSeeAll)
                Flexible(
                  child: ChoiceChip(
                  label: const Text(
                    'All shops',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  selected: _all,
                  onSelected: (_) {
                    setState(() => _all = true);
                    _load();
                  },
                  backgroundColor: AinakColors.surfaceAlt,
                  selectedColor: AinakColors.brand.withValues(alpha: 0.2),
                  side: BorderSide(
                    color: _all ? AinakColors.brand : AinakColors.line,
                  ),
                ),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Download stock PDF',
                onPressed: _rows.isEmpty ? null : _export,
                icon: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: AinakColors.cyan,
                ),
              ),
              IconButton(
                tooltip: 'Transfer stock',
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TransferScreen()),
                  );
                  _load();
                },
                icon: const Icon(Icons.swap_horiz, color: AinakColors.brand),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final qty = r['qty'] as int;
                      final lowLimit = r['low_stock'] as int;
                      final isLow = qty <= lowLimit;
                      final byShop = _all
                          ? (r['by_shop'] as Map<int, int>? ?? {})
                          : null;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isLow
                                      ? AinakColors.red.withValues(alpha: 0.12)
                                      : AinakColors.brand.withValues(
                                          alpha: 0.1,
                                        ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$qty',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: isLow
                                        ? AinakColors.red
                                        : AinakColors.brand,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${r['name']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${r['sku']} · ${r['category']}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AinakColors.muted,
                                      ),
                                    ),
                                    if (byShop != null && byShop.isNotEmpty)
                                      Text(
                                        byShop.entries
                                            .map((e) => '#${e.key}:${e.value}')
                                            .join('  '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AinakColors.cyan,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    Money.inr(
                                      r['value'] as num,
                                      decimals: false,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    'min $lowLimit',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AinakColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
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

  Widget _stat(String value, String label, {bool warn = false}) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: warn ? AinakColors.red : AinakColors.text,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AinakColors.muted),
        ),
      ],
    ),
  );
}
