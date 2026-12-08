import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'data/db.dart';
import 'data/demo_accounts.dart';
import 'screens/home.dart';
import 'screens/login.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Db.initPlatform(); // Windows / Linux / macOS: SQLite through FFI
  if (Db.isDesktop) {
    // Window sizing is cosmetic: if the platform refuses, the app still runs.
    try {
      await windowManager.ensureInitialized();
      await windowManager.waitUntilReadyToShow(
        const WindowOptions(
          size: Size(1280, 860),
          minimumSize: Size(1024, 700),
          center: true,
          title: 'The Ainak — Optical ERP',
          titleBarStyle: TitleBarStyle.normal,
        ),
        () async {
          await windowManager.show();
          await windowManager.focus();
        },
      );
    } catch (_) {}
  } else {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  runApp(const AinakApp());
}

class AinakApp extends StatelessWidget {
  const AinakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Ainak — Optical ERP',
      debugShowCheckedModeBanner: false,
      theme: ainakTheme(),
      themeMode: ThemeMode.dark,
      home: const _Boot(),
    );
  }
}

/// Opens the on-device database (first run seeds shops, logins and stock),
/// then shows the login screen. There is no server: the data never leaves
/// the phone unless you export it.
class _Boot extends StatefulWidget {
  const _Boot();
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  String? _error;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      Db.initPlatform(); // safe to call twice; needed before the first open
      await Db.db; // creates + seeds on first launch
      await DemoAccounts.seedIfEmpty(); // the shop's logins (no-op once they exist)
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Nothing is shown until the database AND the logins are in place. Showing
    // the login screen earlier made it offer "Set up this phone" while the owner
    // login already existed — the signup then failed with "A login already
    // exists on this phone".
    if (!_ready && _error == null) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text(
                'Opening The Ainak…',
                style: TextStyle(fontSize: 12, color: AinakColors.muted),
              ),
            ],
          ),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 46,
                  color: AinakColors.red,
                ),
                const SizedBox(height: 12),
                const Text('Could not open the local database'),
                const SizedBox(height: 6),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AinakColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const LoginScreen();
  }
}

/// Tiny helper used by several screens for a consistent retry dialog.
Future<void> showError(BuildContext context, Object e) async {
  await showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AinakColors.surface,
      title: const Text('Not done'),
      content: Text('${e.toString().replaceFirst('Exception: ', '')}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Push helper that always lands back on the home shell (used after login).
Future<void> goHome(BuildContext context) async {
  await Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const HomeScreen()),
    (r) => false,
  );
}
