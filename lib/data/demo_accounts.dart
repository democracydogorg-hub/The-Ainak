/// The logins this build ships with.
///
/// Why they live here: The Ainak is fully offline, so there is no sign-up
/// server — the accounts have to be created on the device itself. This file
/// creates the seven logins the shop needs to work with all six shops from the
/// first launch (owner, Head Office, accountant, and one login per branch),
/// and nothing at all if the phone already has a login.
///
/// **Change these passwords before the app carries real bills.**
/// Setup → Change my password (owner) / Setup → Add a login (staff), and see
/// AINAK-LOGINS.md in the release folder for the printed list.
library;

import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import 'db.dart';
import 'models.dart';

class DemoAccounts {
  /// One password for the whole set, so the counter cannot mix them up on day
  /// one. 6+ characters, as the login rules require.
  static const String password = 'Ainak@2026';

  /// name, login id, role, shop code (null = works across all shops)
  static const List<(String, String, String, String?)> accounts = [
    ('Abhishek Srivastava', 'owner@theainak.in', 'owner', null),
    ('Head Office Manager', 'ho@theainak.in', 'manager', 'HO'),
    ('Accounts (read-only)', 'accounts@theainak.in', 'accountant', null),
    ('Naryanpur Dafi', 'nar@theainak.in', 'manager', 'NAR'),
    ('Ashokpuram Dafi', 'ash@theainak.in', 'manager', 'ASH'),
    ('Chhitupur Bhagwanpur', 'chh@theainak.in', 'manager', 'CHH'),
    ('Jamalpur', 'jam@theainak.in', 'manager', 'JAM'),
    ('Sigra', 'sig@theainak.in', 'manager', 'SIG'),
  ];

  /// True when this device is still running the shipped login set — the login
  /// screen then shows the list. The owner deletes the `demo_logins` setting
  /// (or simply changes every password) once the shop is live.
  static Future<bool> isDemoDevice() async {
    final v = await Db.setting('demo_logins');
    return v == '1';
  }

  /// Runs on every launch; does nothing once any login exists.
  static Future<void> seedIfEmpty() async {
    final d = await Db.db;
    final n =
        (await d.rawQuery('SELECT COUNT(*) c FROM users')).first['c'] as int;
    if (n > 0) return;

    final shops = await d.query('shops');
    final byCode = <String, int>{
      for (final s in shops) (s['code'] ?? '') as String: s['id'] as int,
    };

    for (final (name, email, role, code) in accounts) {
      final salt = Auth2.newSalt();
      await d.insert('users', {
        'name': name,
        'email': email,
        'role': role,
        'shop_id': code == null ? null : byCode[code],
        'salt': salt,
        'pass_hash': Auth2.hash(salt, password),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await Db.setSetting('onboarded', '1');
    await Db.setSetting('demo_logins', '1');
  }
}
