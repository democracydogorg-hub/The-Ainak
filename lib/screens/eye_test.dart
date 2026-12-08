import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../theme.dart';

/// Full eye-test / prescription form — the same slip the earlier version had:
/// vision without glass, vision with glass, distance & near Sph/Cyl/Axis for
/// both eyes, PD, lens-type checklist, doctor and notes.
/// Returns the [EyeTest] when saved, or null when closed.
class EyeTestSheet extends StatefulWidget {
  const EyeTestSheet({super.key, this.initial, this.customerName = '', this.customerPhone = ''});
  final EyeTest? initial;
  final String customerName;
  final String customerPhone;

  @override
  State<EyeTestSheet> createState() => _EyeTestSheetState();
}

class _EyeTestSheetState extends State<EyeTestSheet> {
  late final Map<String, TextEditingController> _c = {
    for (final k in ['doctor', 'unaided_r', 'unaided_l', 'glass_r', 'glass_l',
      'r_sph', 'r_cyl', 'r_axis', 'l_sph', 'l_cyl', 'l_axis',
      'near_r', 'near_l', 'pd', 'notes'])
      k: TextEditingController()
  };
  late final Set<String> _lens;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _lens = {...(e?.lensTypes ?? const <String>{})};
    if (e != null) {
      _c['doctor']!.text = e.doctor;
      _c['unaided_r']!.text = e.unaidedR;
      _c['unaided_l']!.text = e.unaidedL;
      _c['glass_r']!.text = e.glassR;
      _c['glass_l']!.text = e.glassL;
      _c['r_sph']!.text = e.rSph;
      _c['r_cyl']!.text = e.rCyl;
      _c['r_axis']!.text = e.rAxis;
      _c['l_sph']!.text = e.lSph;
      _c['l_cyl']!.text = e.lCyl;
      _c['l_axis']!.text = e.lAxis;
      _c['near_r']!.text = e.nearR;
      _c['near_l']!.text = e.nearL;
      _c['pd']!.text = e.pd;
      _c['notes']!.text = e.notes;
    }
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final rows = await Repo.prescriptionsFor(widget.customerName, widget.customerPhone);
    if (mounted) setState(() => _history = rows);
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  EyeTest _build() {
    String v(String k) => _c[k]!.text.trim();
    return EyeTest()
      ..doctor = v('doctor')
      ..unaidedR = v('unaided_r')
      ..unaidedL = v('unaided_l')
      ..glassR = v('glass_r')
      ..glassL = v('glass_l')
      ..rSph = v('r_sph')
      ..rCyl = v('r_cyl')
      ..rAxis = v('r_axis')
      ..lSph = v('l_sph')
      ..lCyl = v('l_cyl')
      ..lAxis = v('l_axis')
      ..nearR = v('near_r')
      ..nearL = v('near_l')
      ..pd = v('pd')
      ..notes = v('notes')
      ..lensTypes.addAll(_lens);
  }

  void _usePrevious(Map<String, dynamic> r) {
    setState(() {
      void set(String k, Object? val) => _c[k]!.text = (val ?? '').toString();
      set('doctor', r['doctor']);
      set('unaided_r', r['unaided_r']);
      set('unaided_l', r['unaided_l']);
      set('glass_r', r['glass_r']);
      set('glass_l', r['glass_l']);
      set('r_sph', r['r_sph']);
      set('r_cyl', r['r_cyl']);
      set('r_axis', r['r_axis']);
      set('l_sph', r['l_sph']);
      set('l_cyl', r['l_cyl']);
      set('l_axis', r['l_axis']);
      set('near_r', r['near_r']);
      set('near_l', r['near_l']);
      set('pd', r['pd']);
      _lens
        ..clear()
        ..addAll((r['lens_types'] ?? '').toString().split(',').map((s) => s.trim()).where((s) => s.isNotEmpty));
    });
  }

  Widget _powerBox(String key, String label, String hint) => Expanded(
        child: TextField(
          controller: _c[key],
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          ),
        ),
      );

  Widget _eyeRow(String title, IconData icon, List<Widget> children) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 14, color: AinakColors.cyan),
            const SizedBox(width: 6),
            Text(title,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AinakColors.muted)),
          ]),
          const SizedBox(height: 6),
          Row(children: children),
          const SizedBox(height: 10),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.88;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 10, 4),
          child: Row(children: [
            const Icon(Icons.remove_red_eye_outlined, color: AinakColors.brand, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Eye test / power (Rx)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            children: [
              if (_history.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AinakColors.cyan.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AinakColors.cyan.withValues(alpha: 0.35)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.history, size: 16, color: AinakColors.cyan),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_history.length} earlier Rx on this phone — last: ${_history.first['rx_no']} (${Money.dateShort('${_history.first['rx_date']}')})',
                        style: const TextStyle(fontSize: 11.5, color: AinakColors.cyan),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _usePrevious(_history.first),
                      child: const Text('Use last', style: TextStyle(fontSize: 11.5)),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
              ],
              _eyeRow('PATIENT / DOCTOR', Icons.person_outline, [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _c['doctor'],
                    decoration: const InputDecoration(
                        labelText: 'Doctor / optometrist', isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                  ),
                ),
              ]),
              _eyeRow('VISION WITHOUT GLASS', Icons.visibility_off_outlined, [
                Expanded(child: TextField(controller: _c['unaided_r'],
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'R', hintText: '6/9', isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12)))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _c['unaided_l'],
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'L', hintText: '6/6', isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12)))),
              ]),
              _eyeRow('VISION WITH GLASS', Icons.visibility_outlined, [
                Expanded(child: TextField(controller: _c['glass_r'],
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'R', hintText: '6/6', isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12)))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _c['glass_l'],
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'L', hintText: '6/6', isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12)))),
              ]),
              // ---- distance power table
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AinakColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AinakColors.line),
                ),
                child: Column(children: [
                  Row(children: [
                    const Expanded(flex: 3, child: Text('DISTANCE',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AinakColors.muted))),
                    Expanded(flex: 5, child: Text('RIGHT EYE (RE)',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AinakColors.cyan))),
                    Expanded(flex: 5, child: Text('LEFT EYE (LE)',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AinakColors.brand))),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    _powerBox('r_sph', 'Sph', '-1.75'),
                    const SizedBox(width: 5),
                    _powerBox('r_cyl', 'Cyl', '-0.50'),
                    const SizedBox(width: 5),
                    _powerBox('r_axis', 'Axis', '90'),
                    const SizedBox(width: 10),
                    _powerBox('l_sph', 'Sph', '-0.60'),
                    const SizedBox(width: 5),
                    _powerBox('l_cyl', 'Cyl', '0.00'),
                    const SizedBox(width: 5),
                    _powerBox('l_axis', 'Axis', '180'),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    const Expanded(flex: 3, child: Text('NEAR / ADD',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AinakColors.muted))),
                    Expanded(flex: 5, child: TextField(controller: _c['near_r'],
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(labelText: 'Near RE', hintText: '+1.00',
                            isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 12)))),
                    const SizedBox(width: 10),
                    Expanded(flex: 5, child: TextField(controller: _c['near_l'],
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(labelText: 'Near LE', hintText: '+1.00',
                            isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 12)))),
                  ]),
                  const SizedBox(height: 10),
                  TextField(controller: _c['pd'],
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(labelText: 'Pupillary distance (PD)', hintText: '62',
                          isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 12))),
                ]),
              ),
              const SizedBox(height: 14),
              const Text('TYPE OF LENS',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AinakColors.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final l in EyeTest.lensOptions)
                  FilterChip(
                    label: Text(l, style: const TextStyle(fontSize: 11.5)),
                    selected: _lens.contains(l),
                    onSelected: (on) => setState(() => on ? _lens.add(l) : _lens.remove(l)),
                    backgroundColor: AinakColors.surfaceAlt,
                    selectedColor: AinakColors.brand.withValues(alpha: 0.2),
                    checkmarkColor: AinakColors.brand,
                    side: BorderSide(color: _lens.contains(l) ? AinakColors.brand : AinakColors.line),
                  ),
              ]),
              const SizedBox(height: 14),
              TextField(controller: _c['notes'],
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Notes / advice (optional)', isDense: true)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, _build());
                    },
                    icon: const Icon(Icons.check, size: 19),
                    label: const Text('Attach to this bill'),
                  ),
                ),
              ]),
              if (_history.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('PREVIOUS EYE TESTS OF THIS PATIENT',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AinakColors.muted)),
                const SizedBox(height: 6),
                for (final h in _history)
                  Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      dense: true,
                      title: Text('${h['rx_no']} · ${Money.dateShort('${h['rx_date']}')}',
                          style: const TextStyle(fontSize: 12.5)),
                      subtitle: Text(
                          'R ${h['r_sph']}/${h['r_cyl']} x ${h['r_axis']}   L ${h['l_sph']}/${h['l_cyl']} x ${h['l_axis']}',
                          style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                      trailing: Text('${h['shop_code']}',
                          style: const TextStyle(fontSize: 10.5, color: AinakColors.muted)),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}

/// Shows one saved Rx slip with print / share.
class RxDetailScreen extends StatefulWidget {
  const RxDetailScreen({super.key, required this.rxId});
  final int rxId;
  @override
  State<RxDetailScreen> createState() => _RxDetailScreenState();
}

class _RxDetailScreenState extends State<RxDetailScreen> {
  Map<String, dynamic>? _rx;
  String? _pdf;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Repo.prescription(widget.rxId);
    if (mounted) setState(() => _rx = r);
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      _pdf ??= await PdfService.rxSlipPdf(_rx!);
      await PdfService.share(_pdf!, text: 'Eye test ${_rx!['rx_no']} — The Ainak');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF failed: $e'), backgroundColor: AinakColors.red));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _cell(String v) => Text(v.isEmpty ? '—' : v,
      textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700));

  @override
  Widget build(BuildContext context) {
    final r = _rx;
    return Scaffold(
      appBar: AppBar(
        title: Text(r == null ? 'Eye test' : '${r['rx_no']}'),
        actions: [
          IconButton(onPressed: _busy || r == null ? null : _share,
              icon: const Icon(Icons.ios_share), tooltip: 'Share / print Rx slip'),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${r['shop_name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${r['shop_address']} · ${Money.dateShort('${r['rx_date']}')}',
                        style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                    const Divider(height: 18),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${(r['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : r['customer_name']}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text((r['customer_phone'] ?? '').toString(),
                          style: const TextStyle(fontSize: 12, color: AinakColors.muted)),
                    ]),
                    if ((r['doctor'] ?? '').toString().isNotEmpty)
                      Text('Doctor: ${r['doctor']}',
                          style: const TextStyle(fontSize: 12, color: AinakColors.muted)),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    Row(children: [
                      const Expanded(child: Text('', style: TextStyle(fontSize: 11))),
                      const Expanded(child: Text('RE — R', textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AinakColors.cyan))),
                      const Expanded(child: Text('LE — L', textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AinakColors.brand))),
                    ]),
                    const Divider(height: 14),
                    _row('Vision without glass', '${r['unaided_r'] ?? ''}', '${r['unaided_l'] ?? ''}'),
                    _row('Vision with glass', '${r['glass_r'] ?? ''}', '${r['glass_l'] ?? ''}'),
                    _row('Distance Sph', '${r['r_sph'] ?? ''}', '${r['l_sph'] ?? ''}'),
                    _row('Cyl', '${r['r_cyl'] ?? ''}', '${r['l_cyl'] ?? ''}'),
                    _row('Axis', '${r['r_axis'] ?? ''}', '${r['l_axis'] ?? ''}'),
                    _row('Near / add', '${r['near_r'] ?? ''}', '${r['near_l'] ?? ''}'),
                    _row('Pupillary distance', '${r['pd'] ?? ''}', ''),
                  ]),
                ),
              ),
              if ((r['lens_types'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Lens prescribed',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AinakColors.muted)),
                      const SizedBox(height: 6),
                      Text('${r['lens_types']}', style: const TextStyle(fontSize: 13)),
                    ]),
                  ),
                ),
              ],
              if ((r['notes'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text('${r['notes']}', style: const TextStyle(fontSize: 12.5)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 19),
                label: Text(_busy ? 'Preparing…' : 'Share / print Rx slip (PDF)'),
              ),
              if ((r['invoice_no'] ?? '') != null && (r['invoice_no'] ?? '') != 'null') ...[
                const SizedBox(height: 8),
                Center(
                  child: Text('Billed on ${r['invoice_no']}',
                      style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                ),
              ],
            ]),
    );
  }

  Widget _row(String label, String right, String left) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 11.5, color: AinakColors.muted))),
          Expanded(child: _cell(right)),
          Expanded(child: _cell(left)),
        ]),
      );
}

/// Every eye test saved on this phone (searchable), reachable from All features.
class EyeTestsScreen extends StatefulWidget {
  const EyeTestsScreen({super.key});
  @override
  State<EyeTestsScreen> createState() => _EyeTestsScreenState();
}

class _EyeTestsScreenState extends State<EyeTestsScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await Repo.prescriptions(search: _search.text);
    if (mounted) {
      setState(() {
        _rows = rows;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Eye tests (Rx)')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: TextField(
            controller: _search,
            onChanged: (_) => _load(),
            decoration: const InputDecoration(
              hintText: 'Rx no, patient name or phone',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _rows.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(26),
                        child: Text(
                          'No eye tests yet.\nOpen a bill in Billing and tap “Eye test” to record the power — it is saved with the bill and can be reprinted any time.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AinakColors.muted, height: 1.5),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final r = _rows[i];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.remove_red_eye_outlined, color: AinakColors.cyan),
                            title: Text(
                                '${r['rx_no']} · ${(r['customer_name'] ?? '').toString().isEmpty ? 'Walk-in' : r['customer_name']}',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                'R ${r['r_sph']}/${r['r_cyl']} x ${r['r_axis']}   L ${r['l_sph']}/${r['l_cyl']} x ${r['l_axis']}  · ${r['shop_code']} ${Money.dateShort('${r['rx_date']}')}',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AinakColors.muted)),
                            trailing: const Icon(Icons.chevron_right, color: AinakColors.muted),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => RxDetailScreen(rxId: r['id'] as int))),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}
