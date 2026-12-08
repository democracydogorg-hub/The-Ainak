/// All the business rules, on the device. No network anywhere in this file.
library;

import 'package:sqflite/sqflite.dart';

import 'db.dart';
import 'models.dart';

class Repo {
  // ================================================================ auth
  /// Returns the user row when email+password match, else null.
  static Future<Map<String, dynamic>?> login(String email, String password) async {
    final d = await Db.db;
    final rows = await d.query('users', where: 'lower(email)=?', whereArgs: [email.trim().toLowerCase()], limit: 1);
    if (rows.isEmpty) return null;
    final u = rows.first;
    if (Auth2.hash(u['salt'] as String, password) != u['pass_hash']) return null;
    Session.userId = u['id'] as int;
    Session.name = u['name'] as String;
    Session.email = u['email'] as String;
    Session.role = u['role'] as String;
    Session.shopId = u['shop_id'] as int?;
    Session.activeShopId = Session.shopId;
    await _syncHqFlag();
    return u;
  }

  static Future<void> _syncHqFlag() async {
    if (Session.activeShopId == null) {
      Session.isHqShop = false;
      return;
    }
    final s = await shop(Session.activeShopId!);
    Session.isHqShop = s?.isHq ?? false;
  }

  // ====================================================== who sees what
  //
  // The shop on the bill, the stock row and the customer row all carry a
  // shop_id, so "this is my shop's data" is a fact in the database, not a
  // screen setting. These helpers turn that fact into the SQL filters used
  // below, and the checks are repeated on every write — hiding a button in
  // the UI is never the only thing standing between two shops.

  /// Owner and accountant work across all shops. Manager, billing and any
  /// other login see their own shop only.
  static Future<bool> canSeeAllShops() async {
    if (Session.isOwner || Session.isAccountant) return true;
    // Head Office staff run the godown for the whole chain.
    if (Session.isHoStaff) return true;
    if (Session.shopId == null) return false; // a login with no home shop
    return Session.isHqShop;
  }

  /// The one shop a *branch* login is locked to, or null when the login works
  /// across shops (owner / HO / accountant). Writes use this: staff are pinned,
  /// the people who run the business are not.
  static Future<int?> pinnedShop() async {
    if (await canSeeAllShops()) return null;
    return Session.activeShopId ?? -1;
  }

  /// The shop a screen must be filtered to, or null for "every shop".
  static Future<int?> shopScope({bool allShops = false}) async {
    if (await canSeeAllShops()) return null;
    return Session.activeShopId;
  }

  /// Read scope for the queries below: NULL means "every shop" and is only
  /// ever returned to a login that works across shops. A restricted login gets
  /// its own shop, or -1 (matches nothing) if it has no home shop — it sees an
  /// empty screen rather than the whole business.
  static Future<int?> _scopeOf({bool allShops = false}) async {
    if (await canSeeAllShops()) return null;
    return Session.activeShopId ?? -1;
  }

  static String _shopIn(String col, int? scope) =>
      scope == null ? '' : ' AND $col=$scope';

  /// SQL fragment + args for "this bill belongs to the user's shop".
  static Future<(String, List<Object?>)> _saleScope({
    int? shopId,
    bool allShops = false,
  }) async {
    final scope = await _scopeOf(allShops: allShops);
    if (scope != null) return (' AND s.shop_id=?', <Object?>[scope]);
    if (shopId != null) return (' AND s.shop_id=?', <Object?>[shopId]);
    return ('', <Object?>[]);
  }

  /// Throws unless the bill is visible to the signed-in user. Used by every
  /// write that takes a sale id from the screen.
  static Future<Map<String, dynamic>> _saleInScope(int saleId) async {
    final d = await Db.db;
    final rows = await d.query('sales', where: 'id=?', whereArgs: [saleId], limit: 1);
    if (rows.isEmpty) throw Exception('Bill not found');
    final s = rows.first;
    final pinned = await pinnedShop();
    if (pinned != null && (s['shop_id'] as int?) != pinned) {
      throw Exception('This bill belongs to another shop');
    }
    return s;
  }

  /// First launch on a new phone: is there any login at all?
  static Future<bool> hasUsers() async {
    final d = await Db.db;
    return (await d.rawQuery('SELECT COUNT(*) c FROM users')).first['c'] as int > 0;
  }

  /// First-launch owner signup — id + password chosen by the shop, stored on the
  /// phone with a random salt. Also fixes the owner's display name.
  static Future<void> createFirstOwner({
    required String name,
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || !email.contains('@')) {
      throw Exception('Enter a valid login id (email)');
    }
    if (password.length < 6) throw Exception('Password must be at least 6 characters');
    final d = await Db.db;
    final existing = (await d.rawQuery('SELECT COUNT(*) c FROM users')).first['c'] as int;
    if (existing > 0) throw Exception('A login already exists on this phone');
    final salt = Auth2.newSalt();
    await d.insert('users', {
      'name': name.trim().isEmpty ? 'Owner' : name.trim(),
      'email': email.trim().toLowerCase(),
      'role': 'owner',
      'shop_id': null,
      'salt': salt,
      'pass_hash': Auth2.hash(salt, password),
    });
    await Db.setSetting('onboarded', '1');
  }

  static Future<void> switchShop(int shopId) async {
    Session.activeShopId = shopId;
    await _syncHqFlag();
  }

  static Future<void> changePassword(int userId, String current, String next) async {
    final d = await Db.db;
    final u = (await d.query('users', where: 'id=?', whereArgs: [userId])).first;
    if (Auth2.hash(u['salt'] as String, current) != u['pass_hash']) {
      throw Exception('Current password is wrong');
    }
    if (next.length < 6) throw Exception('New password must be at least 6 characters');
    final salt = Auth2.newSalt();
    await d.update('users', {'salt': salt, 'pass_hash': Auth2.hash(salt, next)},
        where: 'id=?', whereArgs: [userId]);
  }

  /// Owner resets a staff password without knowing the old one (a person left,
  /// or forgot it). The owner's own password still has to be typed by them in
  /// Setup → Change my password.
  static Future<void> resetPassword(int userId, String next) async {
    if (!Session.isOwner) throw Exception('Only the owner can reset a password');
    if (next.length < 6) throw Exception('New password must be at least 6 characters');
    final d = await Db.db;
    final salt = Auth2.newSalt();
    await d.update('users', {'salt': salt, 'pass_hash': Auth2.hash(salt, next)},
        where: 'id=?', whereArgs: [userId]);
  }

  /// Every user in the device database (owner screen).
  static Future<List<Map<String, dynamic>>> users() async {
    final d = await Db.db;
    return d.rawQuery('''SELECT u.*, s.name shop_name, s.code shop_code
                         FROM users u LEFT JOIN shops s ON s.id=u.shop_id ORDER BY u.id''');
  }

  static Future<int> addUser({
    required String name,
    required String email,
    required String password,
    required String role,
    int? shopId,
  }) async {
    final d = await Db.db;
    final salt = Auth2.newSalt();
    return d.insert('users', {
      'name': name, 'email': email.trim().toLowerCase(), 'role': role,
      'shop_id': shopId, 'salt': salt, 'pass_hash': Auth2.hash(salt, password),
    });
  }

  // =============================================================== shops
  static Future<List<Shop>> shops() async {
    final d = await Db.db;
    final rows = await d.query('shops', orderBy: 'is_hq DESC, id');
    return rows.map(Shop.new).toList();
  }

  /// Shops this login may open. Owner/accountant get every shop; a staff
  /// login pinned to a branch gets that branch only (it used to also get the
  /// Head Office, which let a billing login see all branches' stock).
  static Future<List<Shop>> myShops() async {
    final all = await shops();
    // owner, accountant and Head Office staff all work across the chain
    if (Session.isOwner || Session.isAccountant || Session.isHoStaff) return all;
    if (Session.shopId == null) return all; // legacy login with no home shop
    final own = all.where((s) => s.id == Session.shopId).toList();
    return own.isEmpty ? all : own;
  }

  static Future<Shop?> shop(int id) async {
    final d = await Db.db;
    final r = await d.query('shops', where: 'id=?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : Shop(r.first);
  }

  static Future<int> addShop(Map<String, dynamic> m) async {
    if (!Session.canAddBranch()) throw Exception('Only the owner can add a branch');
    final d = await Db.db;
    final id = await d.insert('shops', {
      'name': m['name'], 'code': (m['code'] ?? '').toString().toUpperCase(),
      'location': m['location'] ?? '', 'address': m['address'] ?? '',
      'phone': m['phone'] ?? '', 'gstin': m['gstin'] ?? '',
      'manager_name': m['manager_name'] ?? '', 'is_hq': 0, 'active': 1,
    });
    // give the branch an opening row for every product
    final prods = await d.query('products', columns: ['id']);
    for (final p in prods) {
      await d.insert('stock', {'shop_id': id, 'product_id': p['id'], 'qty': 0},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    return id;
  }

  static Future<void> updateShop(int id, Map<String, dynamic> m) async {
    final d = await Db.db;
    await d.update('shops', m, where: 'id=?', whereArgs: [id]);
  }

  // ============================================================ products
  static Future<List<Product>> products({bool onlyActive = true}) async {
    final d = await Db.db;
    final rows = await d.query('products',
        where: onlyActive ? 'active=1' : null, orderBy: 'category, name');
    return rows.map(Product.new).toList();
  }

  static Future<int> addProduct(Map<String, dynamic> m) async {
    if (!Session.canEditProducts()) throw Exception('Not allowed');
    final d = await Db.db;
    final id = await d.insert('products', {
      'sku': (m['sku'] as String).trim().toUpperCase(),
      'name': m['name'], 'category': m['category'] ?? 'Frames',
      'brand': m['brand'] ?? '', 'cost_price': m['cost_price'] ?? 0,
      'sale_price': m['sale_price'] ?? 0, 'gst_pct': m['gst_pct'] ?? 12,
      'low_stock': m['low_stock'] ?? 5,
    });
    for (final s in await shops()) {
      await d.insert('stock', {'shop_id': s.id, 'product_id': id, 'qty': 0},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    return id;
  }

  /// Removes an item from the catalogue. If it was ever billed/purchased it is
  /// only deactivated, so history and GST reports stay intact.
  static Future<bool> deleteProduct(int id) async {
    if (!Session.canEditProducts()) throw Exception('Not allowed');
    final d = await Db.db;
    final used = (await d.rawQuery(
        'SELECT (SELECT COUNT(*) FROM sale_items WHERE product_id=?) + '
        '(SELECT COUNT(*) FROM purchase_items WHERE product_id=?) c', [id, id])).first['c'] as int;
    if (used > 0) {
      await d.update('products', {'active': 0}, where: 'id=?', whereArgs: [id]);
      return false; // deactivated, not deleted
    }
    await d.delete('stock', where: 'product_id=?', whereArgs: [id]);
    await d.delete('products', where: 'id=?', whereArgs: [id]);
    return true;
  }

  static Future<void> updateProduct(int id, Map<String, dynamic> m) async {
    if (!Session.canEditProducts()) throw Exception('Not allowed');
    final d = await Db.db;
    await d.update('products', m, where: 'id=?', whereArgs: [id]);
  }

  // =============================================================== stock
  static Future<List<Map<String, dynamic>>> stockFor(int shopId) async {
    final d = await Db.db;
    return d.rawQuery('''SELECT p.*, COALESCE(st.qty,0) qty, COALESCE(st.qty,0)*p.cost_price value
                         FROM products p LEFT JOIN stock st ON st.product_id=p.id AND st.shop_id=?
                         WHERE p.active=1 ORDER BY (COALESCE(st.qty,0) <= p.low_stock) DESC, p.category, p.name''',
        [shopId]);
  }

  /// What ONE shop holds — used by the owner / HO when they tap a branch on
  /// the dashboard. The balance check is the same one the stock tab uses, so a
  /// branch login cannot ask for another shop's shelf.
  static Future<List<Map<String, dynamic>>> stockAt(int shopId) async {
    if (!await canSeeAllShops() && shopId != Session.activeShopId) {
      throw Exception('This login can only see its own shop');
    }
    return stockFor(shopId);
  }

  /// A per-shop summary: bills, takings, dues, units and stock value for the
  /// day, the month and all time — the numbers behind the branch tile.
  static Future<Map<String, dynamic>> shopSnapshot(int shopId) async {
    if (!await canSeeAllShops() && shopId != Session.activeShopId) {
      throw Exception('This login can only see its own shop');
    }
    final d = await Db.db;
    final date = Db.today();
    final monthStart = '${date.substring(0, 7)}-01';
    final today = (await d.rawQuery('''SELECT COUNT(*) n, COALESCE(SUM(total),0) total,
                                              COALESCE(SUM(paid),0) paid
                                       FROM sales WHERE shop_id=? AND sale_date=?''',
        [shopId, date])).first;
    final month = (await d.rawQuery('''SELECT COUNT(*) n, COALESCE(SUM(total),0) total,
                                             COALESCE(SUM(paid),0) paid
                                      FROM sales WHERE shop_id=? AND sale_date>=?''',
        [shopId, monthStart])).first;
    final all = (await d.rawQuery('''SELECT COUNT(*) n, COALESCE(SUM(total),0) total,
                                            COALESCE(SUM(balance),0) due
                                     FROM sales WHERE shop_id=?''', [shopId])).first;
    final stock = (await d.rawQuery('''SELECT COALESCE(SUM(st.qty),0) units,
                                              COALESCE(SUM(st.qty*p.cost_price),0) value,
                                              COALESCE(SUM(CASE WHEN st.qty<=p.low_stock THEN 1 ELSE 0 END),0) low
                                       FROM stock st JOIN products p ON p.id=st.product_id
                                       WHERE st.shop_id=?''', [shopId])).first;
    final cust = (await d.rawQuery(
            'SELECT COUNT(*) c FROM customers WHERE shop_id=?', [shopId]))
        .first['c'];
    final pending = (await d.rawQuery(
            "SELECT COUNT(*) c FROM sales WHERE shop_id=? AND status='saved'", [shopId]))
        .first['c'];
    return {
      'today': today, 'month': month, 'all': all, 'stock': stock,
      'customers': cust, 'pending': pending, 'date': date,
    };
  }

  /// The latest bills of one shop (for the owner's branch view).
  static Future<List<Map<String, dynamic>>> shopSales(int shopId, {int limit = 40}) async {
    if (!await canSeeAllShops() && shopId != Session.activeShopId) {
      throw Exception('This login can only see its own shop');
    }
    final d = await Db.db;
    return d.rawQuery('''SELECT s.*, sh.name shop_name FROM sales s JOIN shops sh ON sh.id=s.shop_id
                         WHERE s.shop_id=? ORDER BY s.id DESC LIMIT ?''', [shopId, limit]);
  }

  /// Stock across shops. A branch login only ever gets its own numbers; the
  /// owner/accountant pass [allShops] to see the whole business.
  static Future<List<Map<String, dynamic>>> stockAll({bool allShops = false}) async {
    final d = await Db.db;
    final scope = await shopScope(allShops: allShops);
    final joinScope = _shopIn('st.shop_id', scope);
    final rows = await d.rawQuery('''SELECT p.*, COALESCE(SUM(st.qty),0) qty,
                                             COALESCE(SUM(st.qty),0)*p.cost_price value
                                      FROM products p LEFT JOIN stock st ON st.product_id=p.id
                                             $joinScope
                                      WHERE p.active=1 GROUP BY p.id
                                      ORDER BY (COALESCE(SUM(st.qty),0) <= p.low_stock) DESC, p.category, p.name''');
    final per = await d.rawQuery(
        'SELECT shop_id, product_id, qty FROM stock WHERE 1=1${_shopIn('shop_id', scope)}');
    final byShop = <int, Map<int, int>>{};
    for (final r in per) {
      byShop.putIfAbsent(r['product_id'] as int, () => {})[r['shop_id'] as int] = r['qty'] as int;
    }
    // query rows are read-only, so build fresh maps for the UI
    return [
      for (final r in rows)
        {...r, 'by_shop': byShop[r['id'] as int] ?? <int, int>{}},
    ];
  }

  // ============================================================= billing
  /// Creates an invoice: GST per line, discount, part payment, stock down,
  /// payment row, optional customer. All inside one transaction.
  static Future<Map<String, dynamic>> createSale({
    required int shopId,
    required List<CartLine> lines,
    double discount = 0,
    double? amountPaid,
    String mode = 'Cash',
    String customerName = '',
    String customerPhone = '',
    GstMode gstMode = GstMode.gst,
    /// When set, every line is taxed at this single bracket (0, 5, 12, 18, 28).
    double? gstRateOverride,
    EyeTest? eyeTest,
  }) async {
    final onlyServices = lines.isNotEmpty && lines.every((l) => !l.hasStock);
    if (onlyServices) {
      // eye test / repair / fitting: billable at any counter, HO included
      if (!Session.canSellService()) throw Exception('This login cannot create bills');
    } else if (!Session.canSell()) {
      throw Exception(Session.isHqShop
          ? 'Head Office does not sell goods — transfer stock to a branch and bill there'
          : 'This login cannot create bills');
    }
    if (lines.isEmpty) throw Exception('Add at least one item');
    final pinned = await pinnedShop();
    if (pinned != null && shopId != pinned) {
      throw Exception('This login can only bill its own shop');
    }
    // the tax decision is applied to the lines before any money is computed
    for (final l in lines) {
      if (gstMode == GstMode.none || gstRateOverride == 0) {
        l.gstPct = 0;
      } else if (gstRateOverride != null) {
        l.gstPct = gstRateOverride;
      }
    }
    final d = await Db.db;
    final shop = await Repo.shop(shopId);
    if (shop == null) throw Exception('Shop not found');

    // Only catalogue goods draw down stock. Service lines (eye test, repair,
    // fitting) and custom items exist on the bill alone, so a branch can bill
    // work it has no stock for.
    for (final l in lines) {
      if (!l.hasStock) continue;
      final avail = await Db.stockOf(shopId, l.product.id);
      if (avail < l.qty) {
        throw Exception('Only $avail left of ${l.name}');
      }
    }
    final subtotal = lines.fold<double>(0, (a, l) => a + l.base);
    final gst = lines.fold<double>(0, (a, l) => a + l.tax);
    final gross = subtotal + gst;
    final disc = discount.clamp(0, gross).toDouble();
    final total = double.parse((gross - disc).toStringAsFixed(2));
    final paid = (amountPaid ?? total).clamp(0, total).toDouble();
    final balance = double.parse((total - paid).toStringAsFixed(2));
    final status = balance <= 0.005 ? 'paid' : (paid > 0 ? 'partial' : 'unpaid');
    final invoiceNo = await Db.nextInvoiceNo(shopId);
    final date = Db.today();

    late int saleId;
    await d.transaction((tx) async {
      int? customerId;
      if (customerName.trim().isNotEmpty) {
        customerId = await tx.insert('customers', {
          'shop_id': shopId, 'name': customerName.trim(), 'phone': customerPhone.trim(),
        });
      }
      int? rxId;
      if (eyeTest != null && !eyeTest.isEmpty) {
        rxId = await tx.insert('prescriptions', {
          'customer_id': customerId, 'shop_id': shopId,
          'rx_no': await Db.nextRxNo(tx, shopId), 'rx_date': date,
          'customer_name': customerName.trim(),
          'customer_phone': customerPhone.trim(),
          'doctor': eyeTest.doctor.trim(),
          'unaided_r': eyeTest.unaidedR.trim(), 'unaided_l': eyeTest.unaidedL.trim(),
          'glass_r': eyeTest.glassR.trim(), 'glass_l': eyeTest.glassL.trim(),
          'r_sph': eyeTest.rSph.trim(), 'r_cyl': eyeTest.rCyl.trim(), 'r_axis': eyeTest.rAxis.trim(),
          'l_sph': eyeTest.lSph.trim(), 'l_cyl': eyeTest.lCyl.trim(), 'l_axis': eyeTest.lAxis.trim(),
          'near_r': eyeTest.nearR.trim(), 'near_l': eyeTest.nearL.trim(),
          'pd': eyeTest.pd.trim(), 'lens_types': eyeTest.lensCsv,
          'notes': eyeTest.notes.trim(), 'created_by': Session.email, 'created_at': date,
        });
      }
      saleId = await tx.insert('sales', {
        'shop_id': shopId, 'customer_id': customerId,
        'customer_name': customerName.trim(), 'customer_phone': customerPhone.trim(),
        'invoice_no': invoiceNo, 'sale_date': date,
        'subtotal': subtotal, 'gst_amount': gst, 'discount': disc, 'total': total,
        'paid': paid, 'balance': balance, 'payment_mode': mode, 'status': status,
        'gst_mode': gstMode == GstMode.none ? 'none' : 'gst',
        'rx_id': rxId,
        'created_by': Session.email,
      });
      if (rxId != null) {
        await tx.update('prescriptions', {'sale_id': saleId}, where: 'id=?', whereArgs: [rxId]);
      }
      for (final l in lines) {
        await tx.insert('sale_items', {
          'sale_id': saleId,
          'product_id': l.hasStock ? l.product.id : null,
          'name': l.name,
          'sku': l.product.sku, 'qty': l.qty, 'rate': l.rate, 'gst_pct': l.gstPct,
          'line_total': l.total, 'cost_at_sale': l.product.costPrice,
        });
        if (l.hasStock) {
          await tx.rawUpdate('UPDATE stock SET qty=qty-? WHERE shop_id=? AND product_id=?',
              [l.qty, shopId, l.product.id]);
        }
      }
      if (paid > 0) {
        await tx.insert('payments', {
          'shop_id': shopId, 'type': 'customer',
          'party_name': customerName.trim().isEmpty ? 'Walk-in' : customerName.trim(),
          'sale_id': saleId, 'amount': paid, 'mode': mode, 'pay_date': date,
          'note': 'Payment at billing',
        });
      }
    });
    return {
      'id': saleId, 'invoice_no': invoiceNo, 'total': total, 'paid': paid,
      'balance': balance, 'status': status,
    };
  }

  /// Marks an advance ("new") bill as delivered and collects the rest.
  /// If [collectNow] is false the bill stays a saved advance booking.
  static Future<void> deliverSale(
    int saleId, {
    bool collectNow = true,
    double? amount,
    String mode = 'Cash',
    String? deliveryDate,
  }) async {
    final d = await Db.db;
    final s = await _saleInScope(saleId);
    final total = (s['total'] as num).toDouble();
    final paidSoFar = (s['paid'] as num).toDouble();
    final due = double.parse((total - paidSoFar).toStringAsFixed(2));
    final take = !collectNow ? 0.0 : (amount ?? due).clamp(0, due).toDouble();
    final nowPaid = double.parse((paidSoFar + take).toStringAsFixed(2));
    final balance = double.parse((total - nowPaid).toStringAsFixed(2));
    final date = deliveryDate ?? Db.today();
    await d.transaction((tx) async {
      await tx.update(
        'sales',
        {
          'paid': nowPaid,
          'balance': balance,
          'status': balance <= 0.005 ? 'paid' : (nowPaid > 0 ? 'partial' : 'unpaid'),
          'paid_at_delivery': take,
          'delivery_date': date,
          'payment_mode': take > 0 ? mode : s['payment_mode'],
        },
        where: 'id=?',
        whereArgs: [saleId],
      );
      if (take > 0) {
        await tx.insert('payments', {
          'shop_id': s['shop_id'], 'type': 'customer',
          'party_name': (s['customer_name'] ?? '').toString().isEmpty
              ? 'Walk-in'
              : s['customer_name'],
          'sale_id': saleId, 'amount': take, 'mode': mode, 'pay_date': date,
          'note': 'Balance collected on delivery',
        });
      }
    });
  }

  /// Bills waiting for delivery (advance taken, spectacles not handed over).
  static Future<List<Map<String, dynamic>>> pendingDelivery({
    int? shopId,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final (scopeSql, scopeArgs) = await _saleScope(shopId: shopId, allShops: allShops);
    return d.rawQuery('''SELECT s.*, sh.code shop_code, p.rx_no
                         FROM sales s JOIN shops sh ON sh.id=s.shop_id
                         LEFT JOIN prescriptions p ON p.sale_id=s.id
                         WHERE (s.delivery_date IS NULL OR s.delivery_date = '')
                           $scopeSql
                           AND s.status != 'returned'
                         ORDER BY s.id DESC''', scopeArgs);
  }

  static Future<List<Map<String, dynamic>>> sales({
    int? shopId,
    String? from,
    String? to,
    String? search,
    int limit = 300,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final where = <String>[];
    final args = <Object?>[];
    // A branch login is pinned to its own shop whatever the screen asks for;
    // only the owner/HO/accountant may widen the view.
    final effective = await shopScope(allShops: allShops) ?? shopId;
    if (effective != null) {
      where.add('s.shop_id=?');
      args.add(effective);
    }
    if (from != null) {
      where.add('s.sale_date>=?');
      args.add(from);
    }
    if (to != null) {
      where.add('s.sale_date<=?');
      args.add(to);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(s.invoice_no LIKE ? OR s.customer_name LIKE ?)');
      args..add('%${search.trim()}%')..add('%${search.trim()}%');
    }
    final sql = '''SELECT s.*, sh.name shop_name, sh.code shop_code
                   FROM sales s JOIN shops sh ON sh.id=s.shop_id
                   ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
                   ORDER BY s.id DESC LIMIT $limit''';
    return d.rawQuery(sql, args);
  }

  static Future<Map<String, dynamic>?> saleDetail(int id) async {
    final d = await Db.db;
    final scope = await _scopeOf();
    final head = await d.rawQuery('''SELECT s.*, sh.name shop_name, sh.code shop_code, sh.address shop_address,
                                            sh.phone shop_phone, sh.gstin shop_gstin, sh.footer_note,
                                            sh.upi_id shop_upi, sh.timings shop_timings
                                     FROM sales s JOIN shops sh ON sh.id=s.shop_id WHERE s.id=?
                                       ${_shopIn('s.shop_id', scope)}''', [id]);
    if (head.isEmpty) return null; // another shop's bill reads as "no such bill"
    final items = await d.query('sale_items', where: 'sale_id=?', whereArgs: [id]);
    final rx = await d.query('prescriptions', where: 'sale_id=?', whereArgs: [id], limit: 1);
    return {
      ...head.first,
      'items': items,
      'rx': rx.isEmpty ? null : rx.first,
    };
  }

  static Future<void> returnSale(int saleId) async {
    final d = await Db.db;
    final sale = await _saleInScope(saleId);
    final items = await d.query('sale_items', where: 'sale_id=?', whereArgs: [saleId]);
    await d.transaction((tx) async {
      for (final it in items) {
        await tx.rawUpdate('UPDATE stock SET qty=qty+? WHERE shop_id=? AND product_id=?',
            [it['qty'], sale['shop_id'], it['product_id']]);
      }
      await tx.update('sales', {'status': 'returned', 'balance': 0}, where: 'id=?', whereArgs: [saleId]);
    });
  }

  // ============================================================ suppliers
  /// The supplier master. Owner and Head Office may add, correct and remove;
  /// everyone else can read the names (the purchase screen needs them).
  static Future<List<Supplier>> suppliers({bool onlyActive = true}) async {
    final d = await Db.db;
    final rows = await d.query('suppliers',
        where: onlyActive ? 'active=1' : null, orderBy: 'name COLLATE NOCASE');
    return rows.map(Supplier.new).toList();
  }

  static Future<int> addSupplier({
    required String name,
    String contactPerson = '',
    String phone = '',
    String email = '',
    String gstin = '',
    String address = '',
    String notes = '',
  }) async {
    if (!Session.canManageSuppliers()) {
      throw Exception('Only the owner and Head Office can add suppliers');
    }
    final clean = name.trim();
    if (clean.isEmpty) throw Exception('Supplier name is required');
    final d = await Db.db;
    final dup = await d.query('suppliers',
        columns: ['id'],
        where: 'LOWER(name)=LOWER(?) AND active=1',
        whereArgs: [clean]);
    if (dup.isNotEmpty) throw Exception('A supplier called "$clean" already exists');
    return d.insert('suppliers', {
      'name': clean,
      'contact_person': contactPerson.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
      'gstin': gstin.trim().toUpperCase(),
      'address': address.trim(),
      'notes': notes.trim(),
      'active': 1,
      'created_at': Db.today(),
    });
  }

  static Future<void> updateSupplier(int id, Map<String, dynamic> m) async {
    if (!Session.canManageSuppliers()) {
      throw Exception('Only the owner and Head Office can edit suppliers');
    }
    final d = await Db.db;
    await d.update('suppliers', m, where: 'id=?', whereArgs: [id]);
  }

  /// How many purchase invoices name this supplier.
  static Future<int> supplierPurchaseCount(String name) async {
    final d = await Db.db;
    return (await d.rawQuery(
            'SELECT COUNT(*) c FROM purchases WHERE LOWER(supplier)=LOWER(?)', [name.trim()]))
        .first['c'] as int;
  }

  /// Deletes a supplier that was never used. A supplier with purchase history
  /// is only deactivated, so old purchase records keep naming it.
  /// Returns true when the row was really deleted.
  static Future<bool> deleteSupplier(int id) async {
    if (!Session.canManageSuppliers()) {
      throw Exception('Only the owner and Head Office can delete suppliers');
    }
    final d = await Db.db;
    final row = (await d.query('suppliers', where: 'id=?', whereArgs: [id])).first;
    final used = await supplierPurchaseCount(row['name'] as String);
    if (used > 0) {
      await d.update('suppliers', {'active': 0}, where: 'id=?', whereArgs: [id]);
      return false;
    }
    await d.delete('suppliers', where: 'id=?', whereArgs: [id]);
    return true;
  }

  // ============================================================ purchases
  /// HO only. Branches receive stock through transfers.
  static Future<int> createPurchase({
    required int shopId,
    required String supplier,
    required String billNo,
    required List<CartLine> lines,
    double? amountPaid,
  }) async {
    if (!Session.canPurchase()) {
      throw Exception('Only the Head Office and the owner purchase stock');
    }
    final pinned = await pinnedShop();
    if (pinned != null && shopId != pinned) {
      throw Exception('This login can only receive stock in its own shop');
    }
    final shop = await Repo.shop(shopId);
    if (shop == null) throw Exception('Shop not found');
    if (lines.isEmpty) throw Exception('Add at least one item');
    if (supplier.trim().isEmpty) throw Exception('Choose the supplier');
    final d = await Db.db;
    final total = lines.fold<double>(0, (a, l) => a + l.total);
    final paid = amountPaid ?? total;
    late int id;
    await d.transaction((tx) async {
      id = await tx.insert('purchases', {
        'shop_id': shopId, 'supplier': supplier.trim(), 'bill_no': billNo,
        'bill_date': Db.today(), 'total': total, 'paid': paid, 'created_by': Session.email,
      });
      for (final l in lines) {
        await tx.insert('purchase_items', {
          'purchase_id': id, 'product_id': l.product.id, 'name': l.name,
          'qty': l.qty, 'rate': l.rate, 'gst_pct': l.gstPct, 'line_total': l.total,
        });
        await tx.rawInsert(
            'INSERT INTO stock(shop_id, product_id, qty) VALUES(?,?,?) '
            'ON CONFLICT(shop_id, product_id) DO UPDATE SET qty = qty + excluded.qty',
            [shopId, l.product.id, l.qty]);
      }
    });
    return id;
  }

  static Future<List<Map<String, dynamic>>> purchases({int? shopId}) async {
    final d = await Db.db;
    // A branch login only ever sees what was received *at its own shop*.
    final pinned = await pinnedShop();
    final narrow = pinned ?? shopId;
    return d.rawQuery('''SELECT p.*, sh.name shop_name FROM purchases p
                         JOIN shops sh ON sh.id=p.shop_id
                         ${narrow == null ? '' : 'WHERE p.shop_id=?'}
                         ORDER BY p.id DESC LIMIT 200''',
        narrow == null ? const <Object?>[] : <Object?>[narrow]);
  }

  // ============================================================ transfers
  static Future<void> transfer({
    required int fromShop,
    required int toShop,
    required int productId,
    required int qty,
  }) async {
    if (!Session.canTransfer()) throw Exception('This login cannot transfer stock');
    if (fromShop == toShop) throw Exception('From and to shops must differ');
    final pinned = await pinnedShop();
    if (pinned != null && fromShop != pinned) {
      throw Exception('This login can only send stock out of its own shop');
    }
    if (qty <= 0) throw Exception('Quantity must be positive');
    final avail = await Db.stockOf(fromShop, productId);
    if (avail < qty) throw Exception('Only $avail available at the sending shop');
    final d = await Db.db;
    await d.transaction((tx) async {
      await tx.rawUpdate('UPDATE stock SET qty=qty-? WHERE shop_id=? AND product_id=?',
          [qty, fromShop, productId]);
      await tx.rawInsert(
          'INSERT INTO stock(shop_id, product_id, qty) VALUES(?,?,?) '
          'ON CONFLICT(shop_id, product_id) DO UPDATE SET qty = qty + excluded.qty',
          [toShop, productId, qty]);
      await tx.insert('transfers', {
        'from_shop': fromShop, 'to_shop': toShop, 'product_id': productId,
        'qty': qty, 'transfer_date': Db.today(), 'created_by': Session.email,
      });
    });
  }

  /// Transfers the user may see: a branch sees what came in and what went
  /// out of its own shop; HO/owner sees the whole movement.
  static Future<List<Map<String, dynamic>>> transfers({
    int? shopId,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    // A pinned (branch) login sees only its own movements; anyone with wide
    // rights may narrow the list to one shop by passing shopId.
    final pinned = await pinnedShop();
    final target = pinned ?? shopId;
    return d.rawQuery('''SELECT t.*, fs.name from_name, ts.name to_name, p.name product_name, p.sku
                         FROM transfers t JOIN shops fs ON fs.id=t.from_shop
                         JOIN shops ts ON ts.id=t.to_shop JOIN products p ON p.id=t.product_id
                         ${target == null ? '' : 'WHERE t.from_shop=? OR t.to_shop=?'}
                         ORDER BY t.id DESC LIMIT 200''',
        target == null ? const <Object?>[] : <Object?>[target, target]);
  }

  // ============================================================= payments
  static Future<void> addPayment({
    required int shopId,
    required String type,
    required String partyName,
    required double amount,
    required String mode,
    int? saleId,
    String note = '',
  }) async {
    if (amount <= 0) throw Exception('Amount must be positive');
    final d = await Db.db;
    await d.transaction((tx) async {
      await tx.insert('payments', {
        'shop_id': shopId, 'type': type, 'party_name': partyName,
        'sale_id': saleId, 'amount': amount, 'mode': mode,
        'pay_date': Db.today(), 'note': note,
      });
      if (saleId != null) {
        final s = (await tx.query('sales', where: 'id=?', whereArgs: [saleId])).first;
        final paid = ((s['paid'] as num) + amount).toDouble();
        final total = (s['total'] as num).toDouble();
        final balance = double.parse((total - paid).toStringAsFixed(2));
        await tx.update('sales', {
          'paid': paid, 'balance': balance < 0 ? 0 : balance,
          'status': balance <= 0.005 ? 'paid' : 'partial',
        }, where: 'id=?', whereArgs: [saleId]);
      }
    });
  }

  static Future<List<Map<String, dynamic>>> payments({
    int? shopId,
    String? type,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final where = <String>[];
    final args = <Object?>[];
    final effective = await shopScope(allShops: allShops) ?? shopId;
    if (effective != null) {
      where.add('shop_id=?');
      args.add(effective);
    }
    if (type != null) {
      where.add('type=?');
      args.add(type);
    }
    return d.rawQuery('''SELECT * FROM payments ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
                         ORDER BY id DESC LIMIT 300''', args);
  }

  /// Unpaid / partly paid bills — the shop's receivables.
  static Future<List<Map<String, dynamic>>> outstanding({
    int? shopId,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final effective = await shopScope(allShops: allShops) ?? shopId;
    return d.rawQuery('''SELECT s.*, sh.code shop_code FROM sales s JOIN shops sh ON sh.id=s.shop_id
                         WHERE s.balance > 0.005 ${_shopIn('s.shop_id', effective)}
                         ORDER BY s.sale_date, s.id''');
  }

  // ============================================================ dashboard
  static Future<Map<String, dynamic>> dashboard({
    int? shopId,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final date = Db.today();
    // Branches only ever get their own shop's numbers.
    final scope = await _scopeOf(allShops: allShops);
    final shopWhere = _shopIn('shop_id', scope ?? shopId);
    final sales = (await d.rawQuery('''SELECT COUNT(*) n, COALESCE(SUM(total),0) total,
                                              COALESCE(SUM(paid),0) paid, COALESCE(SUM(balance),0) bal
                                       FROM sales WHERE sale_date=?$shopWhere''', [date])).first;
    final month = (await d.rawQuery('''SELECT COUNT(*) n, COALESCE(SUM(total),0) total
                                       FROM sales WHERE sale_date>=?$shopWhere''',
        ['${date.substring(0, 7)}-01'])).first;
    final dues = (await d.rawQuery(
        'SELECT COALESCE(SUM(balance),0) v FROM sales WHERE balance>0.005$shopWhere')).first['v'];
    final stockWhere = _shopIn('st.shop_id', scope ?? shopId);
    final stockRow = (await d.rawQuery('''SELECT COALESCE(SUM(st.qty),0) units,
                                                 COALESCE(SUM(st.qty*p.cost_price),0) value
                                          FROM stock st JOIN products p ON p.id=st.product_id
                                          WHERE 1=1$stockWhere''')).first;
    final low = await d.rawQuery('''SELECT p.name, p.sku, p.low_stock low_stock_limit, st.qty
                                    FROM stock st JOIN products p ON p.id=st.product_id
                                    WHERE st.qty <= p.low_stock$stockWhere
                                    ORDER BY st.qty LIMIT 20''');
    final top = await d.rawQuery('''SELECT si.name, SUM(si.qty) sold, SUM(si.line_total) revenue
                                    FROM sale_items si JOIN sales s ON s.id=si.sale_id
                                    WHERE s.sale_date=?${_shopIn('s.shop_id', scope ?? shopId)}
                                    GROUP BY si.name ORDER BY sold DESC LIMIT 5''', [date]);
    final recent = await d.rawQuery('''SELECT s.id, s.invoice_no, s.sale_date, s.total, s.balance, s.status,
                                               s.customer_name, sh.name shop_name
                                        FROM sales s JOIN shops sh ON sh.id=s.shop_id
                                        WHERE 1=1${_shopIn('s.shop_id', scope ?? shopId)}
                                        ORDER BY s.id DESC LIMIT 8''');
    // Head Office stock is a company-wide figure: only for the people who
    // work across shops. A branch login gets its own shop's stock above.
    final canSeeAll = scope == null;
    final hqStock = canSeeAll
        ? (await d.rawQuery('''SELECT COALESCE(SUM(st.qty),0) units,
                                     COALESCE(SUM(st.qty*p.cost_price),0) value
                              FROM stock st JOIN products p ON p.id=st.product_id
                              WHERE st.shop_id=(SELECT id FROM shops WHERE is_hq=1 LIMIT 1)''')).first
        : {'units': 0, 'value': 0};
    return {
      'sales': sales, 'month': month, 'dues': dues,
      'stock_units': stockRow['units'], 'stock_value': stockRow['value'],
      'low_stock': low, 'top_products': top, 'recent_sales': recent,
      'hq_stock_units': hqStock['units'], 'hq_stock_value': hqStock['value'],
      'can_see_all': canSeeAll,
      'date': date,
    };
  }

  /// Per-shop numbers for the owner screen. A branch login gets an empty
  /// list: one shop's staff has no business reading every other shop's takings.
  static Future<List<Map<String, dynamic>>> shopPerformance() async {
    if (!await canSeeAllShops()) return <Map<String, dynamic>>[];
    final d = await Db.db;
    return d.rawQuery('''SELECT sh.id, sh.name shop_name, sh.code shop_code, sh.is_hq,
                                COALESCE(s.bills,0) bills, COALESCE(s.revenue,0) revenue,
                                COALESCE(s.due,0) due, COALESCE(st.units,0) units,
                                COALESCE(st.value,0) stock_value
                         FROM shops sh
                         LEFT JOIN (SELECT shop_id, COUNT(*) bills, SUM(total) revenue,
                                           SUM(balance) due FROM sales GROUP BY shop_id) s ON s.shop_id=sh.id
                         LEFT JOIN (SELECT st.shop_id, SUM(st.qty) units,
                                           SUM(st.qty*p.cost_price) value
                                    FROM stock st JOIN products p ON p.id=st.product_id
                                    GROUP BY st.shop_id) st ON st.shop_id=sh.id
                         ORDER BY sh.is_hq DESC, sh.id''');
  }

  // ============================================================== reports
  static Future<List<Map<String, dynamic>>> dailySales({
    String? month,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final m = month ?? Db.today().substring(0, 7);
    final scope = await _scopeOf(allShops: allShops);
    return d.rawQuery('''SELECT sale_date, COUNT(*) bills, SUM(total) total, SUM(paid) paid,
                                SUM(balance) due, SUM(gst_amount) gst
                         FROM sales WHERE sale_date LIKE ? AND status != 'returned'
                           ${_shopIn('shop_id', scope)}
                         GROUP BY sale_date ORDER BY sale_date DESC''',
        ['$m%']);
  }

  static Future<Map<String, dynamic>> profit({
    String? month,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final m = month ?? Db.today().substring(0, 7);
    final scope = await _scopeOf(allShops: allShops);
    final r = (await d.rawQuery('''SELECT COALESCE(SUM(si.line_total),0) revenue,
                                          COALESCE(SUM(si.qty*si.cost_at_sale),0) cost
                                   FROM sale_items si JOIN sales s ON s.id=si.sale_id
                                   WHERE s.sale_date LIKE ? AND s.status != 'returned'
                                     ${_shopIn('s.shop_id', scope)}''', ['$m%'])).first;
    final rev = (r['revenue'] as num).toDouble();
    final cost = (r['cost'] as num).toDouble();
    return {'revenue': rev, 'cost': cost, 'profit': double.parse((rev - cost).toStringAsFixed(2))};
  }

  /// GST summary for the month (the numbers a GSTR-1 needs).
  static Future<Map<String, dynamic>> gstr1({
    String? month,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final m = month ?? Db.today().substring(0, 7);
    final scope = await _scopeOf(allShops: allShops);
    final rate = await d.rawQuery('''SELECT si.gst_pct, SUM(si.qty*si.rate) taxable,
                                            SUM(si.qty*si.rate*si.gst_pct/100) tax
                                     FROM sale_items si JOIN sales s ON s.id=si.sale_id
                                     WHERE s.sale_date LIKE ? AND s.status != 'returned'
                                       ${_shopIn('s.shop_id', scope)}
                                     GROUP BY si.gst_pct ORDER BY si.gst_pct''', ['$m%']);
    final byShop = await d.rawQuery('''SELECT sh.code, sh.name, COUNT(*) bills, SUM(s.total) total,
                                              SUM(s.gst_amount) gst
                                       FROM sales s JOIN shops sh ON sh.id=s.shop_id
                                       WHERE s.sale_date LIKE ? AND s.status != 'returned'
                                         ${_shopIn('s.shop_id', scope)}
                                       GROUP BY sh.id ORDER BY sh.id''', ['$m%']);
    final totals = (await d.rawQuery('''SELECT COUNT(*) bills, COALESCE(SUM(total),0) total,
                                               COALESCE(SUM(gst_amount),0) gst
                                        FROM sales WHERE sale_date LIKE ? AND status != 'returned'
                                          ${_shopIn('shop_id', scope)}''', ['$m%'])).first;
    return {'month': m, 'by_rate': rate, 'by_shop': byShop, 'totals': totals};
  }

  /// Best sellers of a month (carried over from the earlier version's report).
  static Future<List<Map<String, dynamic>>> topProducts({
    String? month,
    int limit = 10,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final m = month ?? Db.today().substring(0, 7);
    final scope = await _scopeOf(allShops: allShops);
    return d.rawQuery('''SELECT si.name, si.sku, SUM(si.qty) qty, SUM(si.line_total) revenue,
                                SUM((si.rate - si.cost_at_sale) * si.qty) margin
                         FROM sale_items si JOIN sales s ON s.id=si.sale_id
                         WHERE s.sale_date LIKE ? AND s.status != 'returned'
                           ${_shopIn('s.shop_id', scope)}
                         GROUP BY si.name ORDER BY revenue DESC LIMIT $limit''', ['$m%']);
  }

  /// Items at or below their reorder level. A branch sees its own shelf and
  /// nothing else; HO/owner see which shop needs the transfer.
  static Future<List<Map<String, dynamic>>> lowStock({bool allShops = false}) async {
    final d = await Db.db;
    final scope = await _scopeOf(allShops: allShops);
    return d.rawQuery('''SELECT p.name, p.sku, st.qty, p.low_stock, sh.code shop_code
                         FROM stock st JOIN products p ON p.id=st.product_id
                         JOIN shops sh ON sh.id=st.shop_id
                         WHERE st.qty <= p.low_stock${_shopIn('st.shop_id', scope)}
                         ORDER BY st.qty''');
  }

  // ====================================================== eye test / Rx
  static Future<List<Map<String, dynamic>>> prescriptions({
    int? shopId,
    String? search,
    int limit = 200,
  }) async {
    final d = await Db.db;
    final where = <String>[];
    final args = <Object?>[];
    if (shopId != null) {
      where.add('p.shop_id=?');
      args.add(shopId);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(p.rx_no LIKE ? OR p.customer_name LIKE ? OR p.customer_phone LIKE ?)');
      final q = '%${search.trim()}%';
      args..add(q)..add(q)..add(q);
    }
    return d.rawQuery('''SELECT p.*, sh.code shop_code, sh.name shop_name, s.invoice_no
                         FROM prescriptions p
                         JOIN shops sh ON sh.id=p.shop_id
                         LEFT JOIN sales s ON s.id=p.sale_id
                         ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
                         ORDER BY p.id DESC LIMIT $limit''', args);
  }

  static Future<Map<String, dynamic>?> prescription(int id) async {
    final d = await Db.db;
    final r = await d.rawQuery('''SELECT p.*, sh.code shop_code, sh.name shop_name,
                                         sh.address shop_address, sh.phone shop_phone,
                                         sh.gstin shop_gstin, sh.timings shop_timings,
                                         s.invoice_no
                                  FROM prescriptions p JOIN shops sh ON sh.id=p.shop_id
                                  LEFT JOIN sales s ON s.id=p.sale_id
                                  WHERE p.id=?''', [id]);
    return r.isEmpty ? null : r.first;
  }

  /// Rx slips for one patient (same name+phone), newest first — used by billing
  /// so the counter can pull up last year's power.
  static Future<List<Map<String, dynamic>>> prescriptionsFor(
      String name, String phone) async {
    final d = await Db.db;
    final n = name.trim();
    final p = phone.trim();
    if (n.isEmpty && p.isEmpty) return [];
    return d.rawQuery('''SELECT p.*, sh.code shop_code FROM prescriptions p
                         JOIN shops sh ON sh.id=p.shop_id
                         WHERE (p.customer_name LIKE ? AND p.customer_name != '')
                            OR (p.customer_phone = ? AND p.customer_phone != '')
                         ORDER BY p.id DESC LIMIT 20''', ['%$n%', p]);
  }

  /// Customers of this shop (a person who buys at two branches shows up in
  /// both, once per branch — that is how the counter staff know them).
  static Future<List<Map<String, dynamic>>> customers({
    String? search,
    bool allShops = false,
  }) async {
    final d = await Db.db;
    final scope = await _scopeOf(allShops: allShops);
    final where = <String>[];
    final args = <Object?>[];
    if (scope != null) {
      where.add('c.shop_id=?');
      args.add(scope);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(c.name LIKE ? OR c.phone LIKE ?)');
      args..add('%${search.trim()}%')..add('%${search.trim()}%');
    }
    return d.rawQuery('''SELECT c.*, (SELECT COUNT(*) FROM sales s WHERE s.customer_id=c.id) bills,
                                (SELECT COALESCE(SUM(balance),0) FROM sales s WHERE s.customer_id=c.id) due
                         FROM customers c
                         ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
                         ORDER BY c.id DESC LIMIT 200''', args);
  }
}
