// The rule the shop actually asked for:
//
//   * a branch login sees only its own shop — its bills, its customers, the
//     stock it holds, what it received and what it sent back to HO;
//   * Head Office / the owner sees every branch, buys from suppliers and moves
//     stock to any branch;
//   * and none of it can be undone by calling a repository method directly —
//     the filter lives in the SQL, not in a hidden button.
//
// Run with:  flutter test test/access_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/demo_accounts.dart';
import 'package:the_ainak/data/models.dart';
import 'package:the_ainak/data/repo.dart';

/// the per-person passwords the build ships with, by login id
final Map<String, String> pw = {
  for (final a in DemoAccounts.accounts) a.$2: a.$5,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Db.initPlatform();
    Db.folderOverride = Directory.systemTemp
        .createTempSync('ainak_access')
        .path;
    await Db.db;
    // the same seeding the app does on first launch
    await DemoAccounts.seedIfEmpty();
  });

  test('the shipped logins exist and sign in', () async {
    expect(await Repo.hasUsers(), isTrue);
    expect(await DemoAccounts.isDemoDevice(), isTrue);
    for (final (name, email, role, code, pass) in DemoAccounts.accounts) {
      final u = await Repo.login(email, pass);
      expect(u, isNotNull, reason: '$email should sign in');
      expect(Session.role, role, reason: '$email has role $role');
      if (code != null) {
        expect(
          (await Repo.myShops()).map((s) => s.code),
          contains(code),
          reason: 'a $code login must be able to open $code',
        );
        // HO staff work across the chain (they run the godown for every
        // branch); a branch login is locked to its own shop.
        expect(
          (await Repo.myShops()).length,
          code == 'HO' ? 6 : 1,
          reason: code == 'HO'
              ? 'the Head Office login must be able to open every shop'
              : 'a $code login must see only its own shop (${name})',
        );
      } else {
        expect(
          (await Repo.myShops()).length,
          6,
          reason: '$email works across all six shops',
        );
      }
      Session.clear();
    }
    // wrong password is refused
    expect(await Repo.login('nar@theainak.in', 'not-the-password'), isNull);
  });

  test(
    'owner: catalogue, HO purchase, transfers to branches, bills at a branch',
    () async {
      await DemoAccounts.seedIfEmpty();
      await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
      final shopIds = {for (final s in await Repo.shops()) s.code: s.id};
      await Repo.switchShop(shopIds['HO']!);

      for (final [sku, name, cost, price] in <List<Object>>[
        ['AC-FR-1', 'Introductory Frame', 400, 999],
        ['AC-LN-1', 'CR-39 Lens', 120, 399],
      ]) {
        await Repo.addProduct({
          'sku': sku,
          'name': name,
          'category': 'Frames',
          'brand': 'Ainak',
          'cost_price': cost,
          'sale_price': price,
          'gst_pct': 12,
          'low_stock': 2,
        });
      }
      final prods = await Repo.products();
      await Repo.createPurchase(
        shopId: shopIds['HO']!,
        supplier: 'Test Supplier',
        billNo: 'AC-1',
        lines: [
          for (final p in prods) CartLine(p, qty: 20)..rate = p.costPrice,
        ],
      );
      for (final p in prods) {
        await Repo.transfer(
          fromShop: shopIds['HO']!,
          toShop: shopIds['NAR']!,
          productId: p.id,
          qty: 6,
        );
        await Repo.transfer(
          fromShop: shopIds['HO']!,
          toShop: shopIds['SIG']!,
          productId: p.id,
          qty: 4,
        );
      }

      // a bill at Naryanpur with a customer name
      await Repo.switchShop(shopIds['NAR']!);
      await Repo.createSale(
        shopId: shopIds['NAR']!,
        lines: [CartLine(prods.first, qty: 1)],
        customerName: 'Naryanpur Customer',
        customerPhone: '9000000001',
      );
      // a bill at Sigra
      await Repo.switchShop(shopIds['SIG']!);
      await Repo.createSale(
        shopId: shopIds['SIG']!,
        lines: [CartLine(prods.first, qty: 1)],
        customerName: 'Sigra Customer',
        customerPhone: '9000000002',
      );

      // the owner sees both bills, both customers, the whole transfer trail
      expect((await Repo.sales(allShops: true)).length, 2);
      expect((await Repo.customers(allShops: true)).length, 2);
      expect(await Repo.canSeeAllShops(), isTrue);
      expect((await Repo.shopPerformance()).length, 6);
      expect((await Repo.dashboard(allShops: true))['can_see_all'], isTrue);
    },
  );

  test(
    'a branch login sees its own shop only — and cannot dig out the rest',
    () async {
      final shopIds = {for (final s in await Repo.shops()) s.code: s.id};
      final nar = shopIds['NAR']!;
      final sig = shopIds['SIG']!;

      await Repo.login('nar@theainak.in', pw['nar@theainak.in']!);
      expect(await Repo.canSeeAllShops(), isFalse);
      expect(await Repo.shopScope(), nar);

      // 1. bills: only Naryanpur's, even when the screen asks for all shops
      final own = await Repo.sales();
      expect(own, isNotEmpty);
      expect(own.every((r) => r['shop_id'] == nar), isTrue);
      final sneaky = await Repo.sales(
        allShops: true,
      ); // screen asks; repo refuses
      expect(sneaky.every((r) => r['shop_id'] == nar), isTrue);
      expect(sneaky.length, own.length);

      // 2. a bill of another branch cannot be opened
      final sigSale = await Repo.sales(shopId: sig); // the id is ignored, not honoured
      expect(sigSale, isNotEmpty);
      expect(sigSale.every((r) => r['shop_id'] == nar), isTrue);
      final sigBillId = sigSale.first['id'] as int;
      expect(await Repo.saleDetail(sigBillId), isNotNull); // it is a NAR bill

      // 3. customers: own shop's book only
      final customers = await Repo.customers(allShops: true);
      expect(customers.map((c) => c['name']), contains('Naryanpur Customer'));
      expect(
        customers.map((c) => c['name']),
        isNot(contains('Sigra Customer')),
      );

      // 4. stock: own shelf; "all shops" gives the same own-shop figure
      final shelf = await Repo.stockAll();
      final shelfAll = await Repo.stockAll(allShops: true);
      expect(shelf.first['by_shop'].keys, everyElement(nar));
      expect(shelfAll.first['by_shop'].keys, everyElement(nar));

      // 5. dashboard low-stock and the six-shop board stay inside the branch
      final dash = await Repo.dashboard(allShops: true);
      expect(dash['can_see_all'], isFalse);
      expect((dash['hq_stock_units'] as num), 0);
      expect(await Repo.shopPerformance(), isEmpty);

      // 6. reports: own month only
      final g = await Repo.gstr1(allShops: true);
      final byShop = (g['by_shop'] as List).cast<Map<String, dynamic>>();
      expect(byShop.every((r) => r['code'] == 'NAR'), isTrue);

      // 7. transfers: what came in, what went out — nothing between other shops
      final trail = await Repo.transfers(allShops: true);
      expect(
        trail.every((t) => t['from_shop'] == nar || t['to_shop'] == nar),
        isTrue,
      );

      // 8. supplier purchases are HO business
      expect(await Repo.purchases(), isEmpty);

      // 9. writes: cannot bill another shop, cannot return another shop's bill
      final prods = await Repo.products();
      await expectLater(
        Repo.createSale(shopId: sig, lines: [CartLine(prods.first, qty: 1)]),
        throwsA(isA<Exception>()),
      );
      final d = await Db.db;
      final sigBill = await d.query(
        'sales',
        where: 'shop_id=?',
        whereArgs: [sig],
        limit: 1,
      );
      final sigSaleId = sigBill.first['id'] as int; // really a SIG bill
      await expectLater(Repo.returnSale(sigSaleId), throwsA(isA<Exception>()));
      await expectLater(Repo.deliverSale(sigSaleId), throwsA(isA<Exception>()));

      // 10. cannot pull another branch's stock: the sender must be its own shop
      await expectLater(
        Repo.transfer(
          fromShop: sig,
          toShop: nar,
          productId: prods.first.id,
          qty: 1,
        ),
        throwsA(isA<Exception>()),
      );
    },
  );

  test(
    'HO login: buys, sees every branch, but still cannot bill customers',
    () async {
      await Repo.login('ho@theainak.in', pw['ho@theainak.in']!);
      final shopIds = {for (final s in await Repo.shops()) s.code: s.id};
      await Repo.switchShop(shopIds['HO']!);

      expect(
        await Repo.canSeeAllShops(),
        isTrue,
        reason: 'HO works across the business',
      );
      expect((await Repo.purchases()).length, greaterThan(0));
      expect((await Repo.sales(allShops: true)).length, 2, reason: 'all branches\' bills');
      expect((await Repo.shopPerformance()).length, 6);
      expect(Session.isHqShop, isTrue);

      // HO is a warehouse: no customer billing
      final prods = await Repo.products();
      await expectLater(
        Repo.createSale(
          shopId: shopIds['HO']!,
          lines: [CartLine(prods.first, qty: 1)],
        ),
        throwsA(isA<Exception>()),
      );

      // and it can send stock anywhere
      await Repo.transfer(
        fromShop: shopIds['HO']!,
        toShop: shopIds['ASH']!,
        productId: prods.first.id,
        qty: 1,
      );
    },
  );

  test('accountant login: reads the books, cannot change them', () async {
    await Repo.login('accounts@theainak.in', pw['accounts@theainak.in']!);
    expect(await Repo.canSeeAllShops(), isTrue);
    expect((await Repo.sales(allShops: true)).length, 2);
    expect(Session.canSell(), isFalse);
    final shopIds = {for (final s in await Repo.shops()) s.code: s.id};
    await Repo.switchShop(shopIds['NAR']!);
    final prods = await Repo.products();
    await expectLater(
      Repo.createSale(
        shopId: shopIds['NAR']!,
        lines: [CartLine(prods.first, qty: 1)],
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('branch stock book: HO transfer in, HO transfer back out', () async {
    await Repo.login('sig@theainak.in', pw['sig@theainak.in']!);
    final shopIds = {for (final s in await Repo.shops()) s.code: s.id};
    await Repo.switchShop(shopIds['SIG']!);
    final prods = await Repo.products();
    final before =
        (await Repo.stockFor(shopIds['SIG']!))
                .firstWhere((r) => r['id'] == prods.first.id)['qty']
            as int;

    // a shop can send its own stock back to Head Office
    await Repo.transfer(
      fromShop: shopIds['SIG']!,
      toShop: shopIds['HO']!,
      productId: prods.first.id,
      qty: 1,
    );
    final after =
        (await Repo.stockFor(shopIds['SIG']!))
                .firstWhere((r) => r['id'] == prods.first.id)['qty']
            as int;
    expect(after, before - 1);

    // and it cannot touch another branch's shelf
    await expectLater(
      Repo.transfer(
        fromShop: shopIds['NAR']!,
        toShop: shopIds['HO']!,
        productId: prods.first.id,
        qty: 1,
      ),
      throwsA(isA<Exception>()),
    );
  });
}
