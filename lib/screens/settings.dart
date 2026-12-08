import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/db.dart';
import '../data/demo_accounts.dart';
import '../data/models.dart';
import '../data/pdf_service.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';
import 'login.dart';

/// Setup tab: current shop, branch details, logins, password change and the
/// backup / restore of the on-device database.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Shop? _shop;
  Map<String, int> _counts = {};
  bool _demo = false;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = Session.activeShopId;
    final shop = id == null ? null : await Repo.shop(id);
    final counts = await Db.counts();
    final users = (Session.isOwner || Session.isAccountant)
        ? await Repo.users()
        : <Map<String, dynamic>>[];
    final demo = await DemoAccounts.isDemoDevice();
    if (mounted) {
      setState(() {
        _shop = shop;
        _counts = counts;
        _users = users;
        _demo = demo;
      });
    }
  }

  Future<void> _backup() async {
    try {
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .substring(0, 19);
      final name = 'theainak-backup-$stamp.db';
      final counts = await Db.counts();
      if (Db.isDesktop) {
        // Laptop: keep the copy next to the PDFs so it can be mailed or
        // dropped on a pen drive.
        final dir = await PdfService.outputFolder();
        final target = '${dir.path}${Platform.pathSeparator}$name';
        await Db.backupTo(target);
        await PdfService.openOutputFolder();
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Backup saved: $target'),
              backgroundColor: AinakColors.green,
            ),
          );
        }
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final target = '${dir.path}/$name';
      await Db.backupTo(target);
      await Share.shareXFiles(
        [XFile(target, mimeType: 'application/octet-stream')],
        text:
            'The Ainak backup · ${counts['sales']} bills · ${counts['products']} items',
        subject: 'The Ainak backup',
      );
      await _load();
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  Future<void> _restore() async {
    final ctrl = TextEditingController();
    final path = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Restore from backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Db.isDesktop
                  ? 'Paste the full path of a backup .db file on this computer '
                        '(for example C:\\Users\\You\\Desktop\\The Ainak\\theainak-backup-....db).'
                  : 'Paste the full path of a backup .db file kept on this phone '
                        '(for example /storage/emulated/0/Download/theainak-backup.db).',
              style: TextStyle(
                fontSize: 12,
                color: AinakColors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(labelText: 'File path'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (!f.existsSync()) throw Exception('No file at that path');
      await Db.close();
      await f.copy(Db.dbPath);
      await Db.db;
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup restored'),
            backgroundColor: AinakColors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  /// Stops the sign-in screen from showing the shipped login list.
  Future<void> _hideLogins() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Hide the login list?'),
        content: const Text(
          'The sign-in screen never shows login ids or passwords. Tap Hide to also '
          'hide the "Your own login" help note. Make sure every password has been '
          'changed first — and that the paper list is kept somewhere safe.',
          style: TextStyle(fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hide')),
        ],
      ),
    );
    if (ok != true) return;
    await Db.setSetting('demo_logins', '0');
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('The login list is hidden'), backgroundColor: AinakColors.green));
    }
  }

  Future<void> _resetPassword() async {
    final staff = _users
        .where((u) => (u['id'] as int) != Session.userId)
        .toList();
    if (staff.isEmpty) {
      await showError(context, 'No other login on this phone yet');
      return;
    }
    int? chosen = staff.first['id'] as int;
    final nxt = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Reset a staff password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: chosen,
              dropdownColor: AinakColors.surfaceAlt,
              decoration: const InputDecoration(labelText: 'Login'),
              items: [
                for (final u in staff)
                  DropdownMenuItem(
                    value: u['id'] as int,
                    child: Text(
                      '${u['email']} · ${u['shop_code'] ?? 'all shops'}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
              onChanged: (v) => chosen = v,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nxt,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New password (6+ characters)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true || chosen == null) return;
    try {
      await Repo.resetPassword(chosen!, nxt.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset'),
            backgroundColor: AinakColors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  Future<void> _changePassword() async {
    final cur = TextEditingController();
    final nxt = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Change password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cur,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nxt,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New password (6+ characters)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.changePassword(Session.userId!, cur.text, nxt.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password changed'),
            backgroundColor: AinakColors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  Future<void> _editShop() async {
    final s = _shop;
    if (s == null) {
      await showError(
        context,
        'Open a shop first (tap the shop icon in the top bar)',
      );
      return;
    }
    final name = TextEditingController(text: s.name);
    final addr = TextEditingController(text: s.address);
    final loc = TextEditingController(text: s.location);
    final phone = TextEditingController(text: s.phone);
    final gstin = TextEditingController(text: s.gstin);
    final upi = TextEditingController(text: s.upiId);
    final mgr = TextEditingController(text: s.managerName);
    final timings = TextEditingController(text: s.timings);
    final footer = TextEditingController(text: s.footerNote);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Shop details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Shop name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: loc,
                decoration: const InputDecoration(labelText: 'Area / location'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addr,
                decoration: const InputDecoration(
                  labelText: 'Full address (prints on bills)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: gstin,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'GSTIN'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: upi,
                decoration: const InputDecoration(
                  labelText: 'UPI id (prints on bills)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: mgr,
                decoration: const InputDecoration(labelText: 'Manager name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: timings,
                decoration: const InputDecoration(labelText: 'Shop timings'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: footer,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Bill footer note',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Repo.updateShop(s.id, {
      'name': name.text.trim().isEmpty ? s.name : name.text.trim(),
      'location': loc.text.trim(),
      'address': addr.text.trim(),
      'phone': phone.text.trim(),
      'gstin': gstin.text.trim().toUpperCase(),
      'upi_id': upi.text.trim(),
      'manager_name': mgr.text.trim(),
      'timings': timings.text.trim(),
      'footer_note': footer.text.trim(),
    });
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Shop details saved'),
          backgroundColor: AinakColors.green,
        ),
      );
    }
  }

  /// "Start from zero": deletes bills, stock, customers, Rx, products, purchases,
  /// transfers and payments — the structure (shops, logins, settings) stays.
  Future<void> _wipe() async {
    final typed = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Erase all business data?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This deletes every bill, product, customer, stock entry, purchase, '
              'transfer, payment and eye test on this phone. Shops, logins and settings '
              'are kept. It cannot be undone — take a backup first.',
              style: TextStyle(
                fontSize: 12,
                color: AinakColors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: typed,
              decoration: const InputDecoration(
                labelText: 'Type ERASE to confirm',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, typed.text.trim().toUpperCase() == 'ERASE'),
            child: const Text(
              'Erase',
              style: TextStyle(color: AinakColors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Db.wipeData();
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All business data erased'),
          backgroundColor: AinakColors.green,
        ),
      );
    }
  }

  Future<void> _addBranch() async {
    final name = TextEditingController();
    final code = TextEditingController();
    final loc = TextEditingController();
    final addr = TextEditingController();
    final phone = TextEditingController();
    final gstin = TextEditingController();
    final mgr = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AinakColors.surface,
        title: const Text('Open a new branch'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Branch name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: code,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Short code (e.g. LAN)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: loc,
                decoration: const InputDecoration(labelText: 'Area / location'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addr,
                decoration: const InputDecoration(labelText: 'Full address'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: gstin,
                decoration: const InputDecoration(labelText: 'GSTIN'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: mgr,
                decoration: const InputDecoration(labelText: 'Manager name'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.addShop({
        'name': 'The Ainak — ${name.text.trim()}',
        'code': code.text.trim(),
        'location': loc.text.trim(),
        'address': addr.text.trim().isEmpty
            ? loc.text.trim()
            : addr.text.trim(),
        'phone': phone.text.trim(),
        'gstin': gstin.text.trim(),
        'manager_name': mgr.text.trim(),
      });
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${code.text.toUpperCase()} branch created'),
            backgroundColor: AinakColors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  Future<void> _addUser() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final pass = TextEditingController();
    String role = 'billing';
    int? shopId = Session.activeShopId;
    final shops = await Repo.shops();
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: AinakColors.surface,
          title: const Text('Add a login'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Login id (email)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pass,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  dropdownColor: AinakColors.surfaceAlt,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const ['billing', 'manager', 'accountant', 'owner']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setSt(() => role = v ?? 'billing'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: shopId,
                  dropdownColor: AinakColors.surfaceAlt,
                  decoration: const InputDecoration(labelText: 'Home shop'),
                  items: shops
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.shortName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSt(() => shopId = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Repo.addUser(
        name: name.text.trim(),
        email: email.text.trim(),
        password: pass.text,
        role: role,
        shopId: role == 'owner' ? null : shopId,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Login created'),
            backgroundColor: AinakColors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) await showError(context, e);
    }
  }

  Future<void> _logout() async {
    Session.clear();
    await Db.close();
    if (mounted) {
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (r) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _shop;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: (s?.isHq ?? false)
                          ? AinakColors.cyan.withValues(alpha: 0.15)
                          : AinakColors.brand.withValues(alpha: 0.15),
                      child: Icon(
                        (s?.isHq ?? false)
                            ? Icons.warehouse_outlined
                            : Icons.storefront_outlined,
                        size: 20,
                        color: (s?.isHq ?? false)
                            ? AinakColors.cyan
                            : AinakColors.brand,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s?.shortName ?? 'All shops',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${s?.location ?? ''} · ${s?.managerName ?? ''}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AinakColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s?.code ?? '—',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AinakColors.muted,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                _kv('GSTIN', s?.gstin ?? '—'),
                _kv('Phone', s?.phone ?? '—'),
                _kv('Timings', s?.timings ?? '—'),
                _kv('UPI', s?.upiId ?? '—'),
                const SizedBox(height: 6),
                _kv(
                  'Signed in',
                  '${Session.name} · ${Session.role} · ${Session.email}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (Session.isOwner)
          _tile(
            Icons.edit_outlined,
            'Edit this shop\'s details',
            _editShop,
            sub: 'Name, address, phone, GSTIN, UPI, timings, bill footer',
          ),
        _tile(Icons.lock_outline, 'Change my password', _changePassword),
        _tile(
          Icons.settings_backup_restore,
          'Backup database (share / save)',
          () => _backup(),
          sub: 'Sends the .db file to Drive, WhatsApp or Files',
        ),
        _tile(Icons.restore, 'Restore from a backup file', _restore),
        const SizedBox(height: 10),
        if (Session.canAddBranch())
          _tile(Icons.add_business_outlined, 'Open a new branch', _addBranch),
        if (Session.isOwner)
          _tile(
            Icons.delete_sweep_outlined,
            'Erase all business data',
            _wipe,
            sub: 'Start from zero — keeps shops, logins and settings',
          ),
        if (Session.isOwner)
          _tile(Icons.person_add_alt, 'Add a login (id + password)', _addUser),
        if (Session.isOwner)
          _tile(
            Icons.password,
            'Reset a staff password',
            _resetPassword,
            sub: 'When someone forgets it, or leaves the shop',
          ),
        if (Session.isOwner && _demo)
          _tile(
            Icons.visibility_off_outlined,
            'Hide the login help on the sign-in screen',
            _hideLogins,
            sub: 'Removes the small "Your own login" note',
          ),
        if (_users.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Logins on this phone',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AinakColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final u in _users)
                  ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.person_outline,
                      size: 18,
                      color: AinakColors.muted,
                    ),
                    title: Text(
                      '${u['name']}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      '${u['email']} · ${u['role']}${u['shop_code'] == null ? '' : ' · ${u['shop_code']}'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AinakColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        const Text(
          'On this phone',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AinakColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _counts.entries)
                  Chip(
                    label: Text(
                      '${e.value} ${e.key}',
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    backgroundColor: AinakColors.surfaceAlt,
                    side: const BorderSide(color: AinakColors.line),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Database file: theainak.db\nVersion 3.0.0 · The Ainak Optical ERP\nEverything is stored inside this phone. Nothing is uploaded anywhere.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.5,
              color: AinakColors.muted.withValues(alpha: 0.9),
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout, size: 18, color: AinakColors.red),
          label: const Text(
            'Log out',
            style: TextStyle(color: AinakColors.red),
          ),
        ),
      ],
    );
  }

  Widget _tile(
    IconData icon,
    String title,
    VoidCallback onTap, {
    String? sub,
  }) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon, color: AinakColors.brand, size: 20),
      title: Text(title, style: const TextStyle(fontSize: 13.5)),
      subtitle: sub == null
          ? null
          : Text(
              sub,
              style: const TextStyle(fontSize: 11, color: AinakColors.muted),
            ),
      trailing: const Icon(Icons.chevron_right, color: AinakColors.muted),
      onTap: onTap,
    ),
  );

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            k,
            style: const TextStyle(fontSize: 11.5, color: AinakColors.muted),
          ),
        ),
        Expanded(child: Text(v, style: const TextStyle(fontSize: 12))),
      ],
    ),
  );
}
