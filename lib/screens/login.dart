import 'package:flutter/material.dart';

import '../data/demo_accounts.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/brand.dart';

/// Sign-in is handled inside the app: the email + password are checked against
/// the users table in the phone's database. No internet, no server.
///
/// No credentials are shown on this screen — the shop sets its own owner login
/// on first launch and creates staff logins in Setup.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;
  bool _checking = true;
  bool _firstRun = false;
  bool _demo = false;
  String? _err;

  // ---- first-run setup fields
  final _name = TextEditingController();
  final _newPass = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    bool first;
    bool demo = false;
    try {
      // The shipped build creates its logins itself (DemoAccounts.seedIfEmpty),
      // so normally there is always a login to sign in with.
      first = !(await Repo.hasUsers());
      demo = await DemoAccounts.isDemoDevice();
    } catch (_) {
      first = false;
    }
    if (mounted) {
      setState(() {
        _firstRun = first;
        _demo = demo;
        _checking = false;
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    _newPass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final u = await Repo.login(_email.text, _pass.text);
      if (u == null) {
        setState(() {
          _err = 'Wrong login id or password.';
          _busy = false;
        });
        return;
      }
      final shops = await Repo.myShops();
      if (!mounted) return;
      if (shops.length == 1) {
        await Repo.switchShop(shops.first.id);
        if (mounted) await goHome(context);
      } else {
        setState(() => _busy = false);
        await _pickShop(shops);
      }
    } catch (e) {
      setState(() {
        _err = '$e';
        _busy = false;
      });
    }
  }

  Future<void> _createOwner() async {
    if (!_form.currentState!.validate()) return;
    if (_newPass.text != _confirm.text) {
      setState(() => _err = 'The two passwords do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await Repo.createFirstOwner(
        name: _name.text,
        email: _email.text,
        password: _newPass.text,
      );
      final u = await Repo.login(_email.text, _newPass.text);
      if (u == null) throw Exception('Login failed after setup');
      if (mounted) await goHome(context);
    } catch (e) {
      setState(() {
        _err = '$e';
        _busy = false;
      });
    }
  }

  /// The logins this build ships with. Tap one to fill the form above.
  Widget _demoLoginsCard() {
    final style = const TextStyle(fontSize: 11, color: AinakColors.muted);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AinakColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AinakColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.key_outlined,
                size: 14,
                color: AinakColors.brand,
              ),
              const SizedBox(width: 6),
              const Text(
                'Logins for this build',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                DemoAccounts.password,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AinakColors.brand,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Tap a login to fill it in. Same password for all of them.',
            style: style,
          ),
          const SizedBox(height: 8),
          for (final (name, email, role, code) in DemoAccounts.accounts)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() {
                _email.text = email;
                _pass.text = DemoAccounts.password;
                _err = null;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 46,
                      child: Text(
                        code ?? 'ALL',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AinakColors.cyan,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        email,
                        style: const TextStyle(fontSize: 11.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      role == 'accountant' ? 'read-only' : role,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AinakColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Change these before the app carries real bills (Setup → Change my password).',
            style: style,
          ),
        ],
      ),
    );
  }

  Future<void> _pickShop(List<Shop> shops) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Which shop are you opening?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(
                'Signed in as ${Session.name} · ${Session.role.toUpperCase()}',
                style: const TextStyle(fontSize: 12, color: AinakColors.muted),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: shops.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final s = shops[i];
                    return Material(
                      color: AinakColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          await Repo.switchShop(s.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) await goHome(context);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color:
                                      (s.isHq
                                              ? AinakColors.cyan
                                              : AinakColors.brand)
                                          .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  s.isHq
                                      ? Icons.warehouse_outlined
                                      : Icons.storefront_outlined,
                                  size: 20,
                                  color: s.isHq
                                      ? AinakColors.cyan
                                      : AinakColors.brand,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.shortName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      s.location,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AinakColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: AinakColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Center(child: AinakLogo(height: 62)),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        _firstRun ? 'Set up this phone' : 'Sign in',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Center(
                      child: Text(
                        'Optical Retail ERP · works without internet',
                        style: TextStyle(
                          fontSize: 12,
                          color: AinakColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (_firstRun) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AinakColors.cyan.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AinakColors.cyan.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Text(
                          'First launch. Create the owner login for this phone — '
                          'you will use it to open all shops and to add staff logins later. '
                          'Nothing is shown on screen after this, so keep it safe.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AinakColors.cyan,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Your name',
                          prefixIcon: Icon(Icons.person_outline, size: 20),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Login id (email)',
                        prefixIcon: Icon(Icons.alternate_email, size: 20),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty)
                          return 'Enter your login id';
                        if (_firstRun && !v.contains('@'))
                          return 'Use an email-style id';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _firstRun ? _newPass : _pass,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: _firstRun
                            ? 'Create a password (6+ characters)'
                            : 'Password',
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      onFieldSubmitted: (_) => _firstRun ? null : _submit(),
                      validator: (v) {
                        if (v == null || v.isEmpty)
                          return 'Enter your password';
                        if (_firstRun && v.length < 6)
                          return 'At least 6 characters';
                        return null;
                      },
                    ),
                    if (_firstRun) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        decoration: const InputDecoration(
                          labelText: 'Repeat the password',
                          prefixIcon: Icon(Icons.lock_reset, size: 20),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Repeat the password'
                            : null,
                      ),
                    ],
                    if (_err != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AinakColors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AinakColors.red.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 18,
                              color: AinakColors.red,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _err!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AinakColors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : (_firstRun ? _createOwner : _submit),
                      child: _busy
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF101018),
                              ),
                            )
                          : Text(_firstRun ? 'CREATE OWNER LOGIN' : 'LOG IN'),
                    ),
                    const SizedBox(height: 18),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.smartphone,
                          size: 13,
                          color: AinakColors.muted,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'All data is stored on this phone',
                          style: TextStyle(
                            fontSize: 11,
                            color: AinakColors.muted,
                          ),
                        ),
                      ],
                    ),
                    if (_demo) ...[
                      const SizedBox(height: 18),
                      _demoLoginsCard(),
                    ],
                    if (!_firstRun) ...[
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Forgot the password? Sign in as the owner, then '
                          'Setup → Reset a staff password.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AinakColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
