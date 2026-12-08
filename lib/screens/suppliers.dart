import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';

/// Supplier master — the owner and Head Office add, correct and remove the
/// firms the shop buys from. A supplier that already has purchase invoices is
/// hidden rather than deleted, so old bills and GST records keep their name.
class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});
  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  List<Supplier> _items = [];
  bool _loading = true;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await Repo.suppliers(onlyActive: false);
    if (mounted) {
      setState(() {
        _items = rows;
        _loading = false;
      });
    }
  }

  Future<void> _edit([Supplier? s]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SupplierForm(supplier: s),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(Supplier s) async {
    final used = await Repo.supplierPurchaseCount(s.name);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: Text('Delete ${s.name}?'),
        content: Text(
          used == 0
              ? 'This supplier has no purchase invoices, so it will be removed completely.'
              : 'This supplier appears on $used purchase invoice${used == 1 ? '' : 's'}. '
                  'It will be hidden from the list but kept on those old bills, '
                  'so the purchase records and GST stay correct.',
          style: const TextStyle(fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AinakColors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final gone = await Repo.deleteSupplier(s.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(gone
            ? '${s.name} deleted'
            : '${s.name} hidden — it stays on $used old purchase bill(s)'),
        backgroundColor: AinakColors.green,
      ));
      _load();
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = Session.canManageSuppliers();
    final q = _q.trim().toLowerCase();
    final list = q.isEmpty
        ? _items
        : _items
            .where((s) =>
                s.name.toLowerCase().contains(q) ||
                s.phone.contains(q) ||
                s.gstin.toLowerCase().contains(q) ||
                s.contactPerson.toLowerCase().contains(q))
            .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suppliers'),
        actions: [
          if (canEdit)
            IconButton(onPressed: () => _edit(), icon: const Icon(Icons.add)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Search supplier, phone, GSTIN',
                prefixIcon: Icon(Icons.search, size: 20),
                isDense: true,
              ),
            ),
          ),
          if (!canEdit)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                'Only the owner and Head Office can add or delete suppliers.',
                style: TextStyle(fontSize: 11, color: AinakColors.muted),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(26),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_shipping_outlined,
                                  size: 46, color: AinakColors.muted),
                              const SizedBox(height: 12),
                              Text(
                                _items.isEmpty
                                    ? 'No suppliers yet.\nAdd the firms you buy frames, lenses and '
                                        'contact lenses from — then a purchase is two taps.'
                                    : 'No supplier matches that search',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AinakColors.muted, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final s = list[i];
                            return Card(
                              child: ListTile(
                                onTap: canEdit ? () => _edit(s) : null,
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AinakColors.cyan.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                                    style: const TextStyle(
                                        color: AinakColors.cyan,
                                        fontWeight: FontWeight.w800),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        s.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 13.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    if (!s.active)
                                      Container(
                                        margin: const EdgeInsets.only(left: 6),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: AinakColors.red.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Text('hidden',
                                            style: TextStyle(
                                                fontSize: 9,
                                                color: AinakColors.red,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                  ],
                                ),
                                subtitle: Text(
                                  [
                                    if (s.contactPerson.isNotEmpty) s.contactPerson,
                                    if (s.phone.isNotEmpty) s.phone,
                                    if (s.gstin.isNotEmpty) 'GSTIN ${s.gstin}',
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11, color: AinakColors.muted),
                                ),
                                trailing: canEdit
                                    ? IconButton(
                                        tooltip: 'Delete',
                                        icon: const Icon(Icons.delete_outline,
                                            size: 18, color: AinakColors.muted),
                                        onPressed: () => _delete(s),
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => _edit(),
              backgroundColor: AinakColors.brand,
              foregroundColor: const Color(0xFF101018),
              icon: const Icon(Icons.add),
              label: const Text('New supplier'),
            )
          : null,
    );
  }
}

/// Add / edit one supplier.
class SupplierForm extends StatefulWidget {
  const SupplierForm({super.key, this.supplier});
  final Supplier? supplier;
  @override
  State<SupplierForm> createState() => _SupplierFormState();
}

class _SupplierFormState extends State<SupplierForm> {
  late final _name = TextEditingController(text: widget.supplier?.name ?? '');
  late final _person =
      TextEditingController(text: widget.supplier?.contactPerson ?? '');
  late final _phone = TextEditingController(text: widget.supplier?.phone ?? '');
  late final _email = TextEditingController(text: widget.supplier?.email ?? '');
  late final _gstin = TextEditingController(text: widget.supplier?.gstin ?? '');
  late final _address =
      TextEditingController(text: widget.supplier?.address ?? '');
  late final _notes = TextEditingController(text: widget.supplier?.notes ?? '');
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _person, _phone, _email, _gstin, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      await showError(context, 'Enter the supplier name');
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.supplier == null) {
        await Repo.addSupplier(
          name: _name.text,
          contactPerson: _person.text,
          phone: _phone.text,
          email: _email.text,
          gstin: _gstin.text,
          address: _address.text,
          notes: _notes.text,
        );
      } else {
        await Repo.updateSupplier(widget.supplier!.id, {
          'name': _name.text.trim(),
          'contact_person': _person.text.trim(),
          'phone': _phone.text.trim(),
          'email': _email.text.trim(),
          'gstin': _gstin.text.trim().toUpperCase(),
          'address': _address.text.trim(),
          'notes': _notes.text.trim(),
        });
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        await showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AinakColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.supplier == null ? 'New supplier' : 'Edit supplier',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Supplier / firm name *'),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _person,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Contact person'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _gstin,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'GSTIN'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _address,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Address'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notes,
            maxLines: 2,
            decoration: const InputDecoration(
                labelText: 'Notes (credit days, returns policy…)'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined, size: 19),
            label: Text(_busy
                ? 'Saving…'
                : (widget.supplier == null ? 'Add supplier' : 'Save changes')),
          ),
        ],
      ),
    );
  }
}
