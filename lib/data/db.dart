/// The Ainak — local database (v3.0, fully offline).
///
/// Everything lives in ONE SQLite file on the device:
///   Android: /data/data/in.theainak.app/databases/theainak.db
///   Windows: %APPDATA%\TheAinak\theainak\theainak.db
///   (a copy can be exported from Settings → Backup to a file you can move
///    to Drive / WhatsApp / a pen drive)
///
/// The schema is the same shape the shop already knows: shops, users, products,
/// stock, customers, sales, sale_items, purchases, purchase_items, transfers,
/// payments. Money rules (GST, HO-only purchasing, no overselling) are enforced
/// here in the app — there is no server to enforce them.
library;

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class Db {
  static Database? _db;
  static String _dir = '';

  /// Folder that holds the database (used for backups/exports).
  static String get folder => _dir;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  /// True on Windows / Linux / macOS — where sqflite needs the FFI backend
  /// and the database lives in the app's own support folder.
  static bool get isDesktop => !Platform.isAndroid && !Platform.isIOS;

  /// Set by the headless tests so the database lands in a temp folder.
  static String? folderOverride;

  /// Call once before the database is opened (main.dart and the tests).
  static void initPlatform() {
    if (!isDesktop) return;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  static Future<void> _ensureDir() async {
    if (_dir.isNotEmpty) return;
    if (folderOverride != null) {
      _dir = folderOverride!;
    } else if (isDesktop) {
      final base = await getApplicationSupportDirectory();
      _dir = p.join(base.path, 'theainak');
    } else {
      _dir = await getDatabasesPath();
    }
    if (!Directory(_dir).existsSync())
      Directory(_dir).createSync(recursive: true);
  }

  static String get dbPath =>
      p.join(_dir.isEmpty ? 'theainak.db' : _dir, 'theainak.db');

  static Future<Database> _open() async {
    await _ensureDir();
    final d = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, v) async {
        await db.execute('PRAGMA foreign_keys = ON');
        for (final stmt in _schema) {
          await db.execute(stmt);
        }
        await _seed(db);
      },
      onUpgrade: (db, from, to) async {
        // v1 -> v2: eye-test (prescription) slips + GST mode on bills
        if (from < 2) {
          await db.execute(_schemaPrescriptions);
          await db.execute(
            "ALTER TABLE sales ADD COLUMN gst_mode TEXT DEFAULT 'gst'",
          );
          await db.execute('ALTER TABLE sales ADD COLUMN rx_id INTEGER');
        }
        if (from < 4) {
          // v3 -> v4: a supplier master (add / edit / delete) that purchases
          // point at, and service lines that carry no stock.
          await db.execute(_schemaSuppliers);
        }
        if (from < 3) {
          // v2 -> v3: "delivered balance collected" on saved (advance) bills
          await db.execute(
            'ALTER TABLE sales ADD COLUMN paid_at_delivery REAL DEFAULT 0',
          );
          await db.execute(
            "ALTER TABLE sales ADD COLUMN delivery_date TEXT DEFAULT ''",
          );
        }
      },
    );
    await d.execute('PRAGMA foreign_keys = ON');
    return d;
  }

  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  // --------------------------------------------------------------- schema
  static const String _schemaPrescriptions =
      '''CREATE TABLE IF NOT EXISTS prescriptions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER,
        shop_id INTEGER NOT NULL,
        sale_id INTEGER,
        rx_no TEXT NOT NULL,
        rx_date TEXT NOT NULL,
        customer_name TEXT DEFAULT '',
        customer_phone TEXT DEFAULT '',
        doctor TEXT DEFAULT '',
        unaided_r TEXT DEFAULT '', unaided_l TEXT DEFAULT '',
        glass_r TEXT DEFAULT '', glass_l TEXT DEFAULT '',
        r_sph TEXT DEFAULT '', r_cyl TEXT DEFAULT '', r_axis TEXT DEFAULT '',
        l_sph TEXT DEFAULT '', l_cyl TEXT DEFAULT '', l_axis TEXT DEFAULT '',
        near_r TEXT DEFAULT '', near_l TEXT DEFAULT '',
        pd TEXT DEFAULT '',
        lens_types TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        created_by TEXT DEFAULT '',
        created_at TEXT DEFAULT '')''';

  /// Supplier master — added in v4 so the HO can add, correct and remove
  /// suppliers instead of typing a free-text name on every purchase.
  static const String _schemaSuppliers = '''CREATE TABLE IF NOT EXISTS suppliers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        contact_person TEXT DEFAULT '',
        phone TEXT DEFAULT '',
        email TEXT DEFAULT '',
        gstin TEXT DEFAULT '',
        address TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        active INTEGER DEFAULT 1,
        created_at TEXT DEFAULT '')''';

  static const List<String> _schema = [
    _schemaSuppliers,
    '''CREATE TABLE shops(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        code TEXT NOT NULL,
        location TEXT DEFAULT '',
        address TEXT DEFAULT '',
        phone TEXT DEFAULT '',
        gstin TEXT DEFAULT '',
        upi_id TEXT DEFAULT '',
        manager_name TEXT DEFAULT '',
        timings TEXT DEFAULT '',
        footer_note TEXT DEFAULT 'Goods returnable with bill within 7 days.',
        is_hq INTEGER DEFAULT 0,
        active INTEGER DEFAULT 1)''',
    '''CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        salt TEXT NOT NULL,
        pass_hash TEXT NOT NULL,
        role TEXT NOT NULL,          -- owner | manager | billing | accountant
        shop_id INTEGER,
        pin TEXT DEFAULT '')''',
    '''CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sku TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        category TEXT DEFAULT 'Frames',
        brand TEXT DEFAULT '',
        cost_price REAL DEFAULT 0,
        sale_price REAL DEFAULT 0,
        gst_pct REAL DEFAULT 12,
        low_stock INTEGER DEFAULT 5,
        active INTEGER DEFAULT 1)''',
    '''CREATE TABLE stock(
        shop_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        qty INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY(shop_id, product_id))''',
    '''CREATE TABLE customers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shop_id INTEGER,
        name TEXT NOT NULL,
        phone TEXT DEFAULT '',
        gstin TEXT DEFAULT '',
        address TEXT DEFAULT '')''',
    '''CREATE TABLE sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shop_id INTEGER NOT NULL,
        customer_id INTEGER,
        customer_name TEXT DEFAULT '',
        customer_phone TEXT DEFAULT '',
        invoice_no TEXT NOT NULL UNIQUE,
        sale_date TEXT NOT NULL,
        subtotal REAL DEFAULT 0,
        gst_amount REAL DEFAULT 0,
        discount REAL DEFAULT 0,
        total REAL DEFAULT 0,
        paid REAL DEFAULT 0,
        balance REAL DEFAULT 0,
        payment_mode TEXT DEFAULT 'Cash',
        status TEXT DEFAULT 'paid',
        gst_mode TEXT DEFAULT 'gst',
        rx_id INTEGER,
        paid_at_delivery REAL DEFAULT 0,
        delivery_date TEXT DEFAULT '',
        created_by TEXT DEFAULT '')''',
    '''CREATE TABLE sale_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER,
        name TEXT NOT NULL,
        sku TEXT DEFAULT '',
        qty INTEGER NOT NULL,
        rate REAL NOT NULL,
        gst_pct REAL DEFAULT 0,
        line_total REAL DEFAULT 0,
        cost_at_sale REAL DEFAULT 0)''',
    '''CREATE TABLE purchases(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shop_id INTEGER NOT NULL,
        supplier TEXT DEFAULT '',
        bill_no TEXT DEFAULT '',
        bill_date TEXT NOT NULL,
        total REAL DEFAULT 0,
        paid REAL DEFAULT 0,
        created_by TEXT DEFAULT '')''',
    '''CREATE TABLE purchase_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL,
        product_id INTEGER,
        name TEXT NOT NULL,
        qty INTEGER NOT NULL,
        rate REAL NOT NULL,
        gst_pct REAL DEFAULT 0,
        line_total REAL DEFAULT 0)''',
    '''CREATE TABLE transfers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        from_shop INTEGER NOT NULL,
        to_shop INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        qty INTEGER NOT NULL,
        transfer_date TEXT NOT NULL,
        note TEXT DEFAULT '',
        created_by TEXT DEFAULT '')''',
    '''CREATE TABLE payments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        shop_id INTEGER NOT NULL,
        type TEXT DEFAULT 'customer',   -- customer (receipt) | supplier (payment)
        party_name TEXT DEFAULT '',
        sale_id INTEGER,
        amount REAL NOT NULL,
        mode TEXT DEFAULT 'Cash',
        pay_date TEXT NOT NULL,
        note TEXT DEFAULT '')''',
    '''CREATE TABLE settings(k TEXT PRIMARY KEY, v TEXT)''',
    _schemaPrescriptions,
  ];

  // ----------------------------------------------------------------- seed
  /// First run creates ONLY the company structure the app needs to operate:
  /// the six shops of The Ainak and one admin login. No sample products,
  /// customers, bills or stock — the shop starts from zero and enters its own.
  static Future<void> _seed(Database db) async {
    final shops = [
      ['The Ainak — Naryanpur Dafi', 'NAR', 'Naryanpur, Varanasi'],
      ['The Ainak — Ashokpuram Dafi', 'ASH', 'Ashokpuram, Varanasi'],
      ['The Ainak — Chhitupur Bhagwanpur', 'CHH', 'Chhitupur, Varanasi'],
      ['The Ainak — Jamalpur', 'JAM', 'Jamalpur, Varanasi'],
      ['The Ainak — HEAD OFFICE', 'HO', 'Godowlia, Varanasi'],
      ['The Ainak — Sigra', 'SIG', 'Sigra, Varanasi'],
    ];
    for (final s in shops) {
      await db.insert('shops', {
        'name': s[0],
        'code': s[1],
        'location': s[2],
        'address': s[2],
        'is_hq': s[1] == 'HO' ? 1 : 0,
        'manager_name': '',
        'timings': '10:00 – 20:30',
        'phone': '',
        'gstin': '',
        'upi_id': '',
        'footer_note': 'Goods returnable with bill within 7 days.',
      });
    }
    // No logins are created: the very first screen asks the shop for its own
    // owner id + password, so no factory password exists on a fresh install.
    await db.insert('settings', {'k': 'shop_name', 'v': 'The Ainak'});
    await db.insert('settings', {'k': 'brand_tagline', 'v': 'Vision & Beyond'});
    await db.insert('settings', {
      'k': 'installed_at',
      'v': DateTime.now().toIso8601String(),
    });
    await db.insert('settings', {'k': 'onboarded', 'v': '0'});
    await db.insert('settings', {'k': 'logo', 'v': 'logo_wide'});
  }

  // ------------------------------------------------------------- helpers
  static String today() => DateTime.now().toIso8601String().substring(0, 10);

  static Future<String> nextInvoiceNo(int shopId) async {
    final d = await db;
    final code =
        (await d.query(
              'shops',
              columns: ['code'],
              where: 'id=?',
              whereArgs: [shopId],
            )).first['code']
            as String;
    final fy = financialYear();
    final row = await d.rawQuery(
      'SELECT COUNT(*) c FROM sales WHERE shop_id=?',
      [shopId],
    );
    final n = (row.first['c'] as int) + 1;
    return '$code/$fy/${n.toString().padLeft(4, '0')}';
  }

  /// RX/<shop code>/<year>/<nnnn> — the numbering the old Rx slips used.
  static Future<String> nextRxNo(DatabaseExecutor d, int shopId) async {
    final code =
        (await d.query(
              'shops',
              columns: ['code'],
              where: 'id=?',
              whereArgs: [shopId],
            )).first['code']
            as String;
    final year = DateTime.now().year;
    final c =
        (await d.rawQuery(
              'SELECT COUNT(*) c FROM prescriptions WHERE shop_id=?',
              [shopId],
            )).first['c']
            as int;
    return 'RX/$code/$year/${(c + 1).toString().padLeft(4, '0')}';
  }

  // ------------------------------------------------------------ settings
  static Future<String?> setting(String k) async {
    final d = await db;
    final r = await d.query('settings', where: 'k=?', whereArgs: [k], limit: 1);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  static Future<void> setSetting(String k, String v) async {
    final d = await db;
    await d.insert('settings', {
      'k': k,
      'v': v,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Used by "erase everything and start again".
  static Future<void> wipeData({bool keepShops = true}) async {
    final d = await db;
    for (final t in [
      'sale_items',
      'sales',
      'purchase_items',
      'purchases',
      'transfers',
      'payments',
      'prescriptions',
      'customers',
      'stock',
      'products',
    ]) {
      await d.delete(t);
    }
    if (!keepShops) await d.delete('shops');
  }

  static String financialYear() {
    final now = DateTime.now();
    final y = now.month >= 4 ? now.year : now.year - 1;
    return '${y % 100}-${(y + 1) % 100}';
  }

  /// Low-level guard used by every money-moving function.
  static Future<int> stockOf(int shopId, int productId) async {
    final d = await db;
    final r = await d.query(
      'stock',
      where: 'shop_id=? AND product_id=?',
      whereArgs: [shopId, productId],
    );
    return r.isEmpty ? 0 : (r.first['qty'] as int);
  }

  // -------------------------------------------------------------- backup
  /// Writes a copy of the database next to it and returns the file path.
  static Future<String> backupTo(String targetPath) async {
    await close();
    final src = File(dbPath);
    await src.copy(targetPath);
    await _open();
    return targetPath;
  }

  static Future<File> databaseFile() async {
    await db;
    return File(dbPath);
  }

  static Future<Map<String, int>> counts() async {
    final d = await db;
    Future<int> c(String t) async =>
        (await d.rawQuery('SELECT COUNT(*) c FROM $t')).first['c'] as int;
    return {
      'shops': await c('shops'),
      'users': await c('users'),
      'products': await c('products'),
      'customers': await c('customers'),
      'sales': await c('sales'),
      'purchases': await c('purchases'),
      'transfers': await c('transfers'),
      'payments': await c('payments'),
    };
  }
}
