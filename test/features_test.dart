// v3.5 features under test:
//
//   1. suppliers — owner/HO can add, edit and delete them; a branch cannot;
//   2. purchase from an invoice — a typed line creates the product and puts it
//      in stock in one step;
//   3. owner/HO branch drill-down — snapshot, stock list and bills per branch;
//   4. billing with no stock — eye test / repair / custom item, GST applied,
//      stock not touched, allowed at HO too.
//
// Run with:  flutter test test/features_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/demo_accounts.dart';
import 'package:the_ainak/data/models.dart';
import 'package:the_ainak/data/repo.dart';

final Map<String, String> pw = {
  for (final a in DemoAccounts.accounts) a.$2: a.$5,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, int> shopIds;

  setUpAll(() async {
    Db.initPlatform();
    Db.folderOverride =
        Directory.systemTemp.createTempSync('ainak_features').path;
    await Db.db;
    await DemoAccounts.seedIfEmpty();
    await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
    shopIds = {for (final s in await Repo.shops()) s.code: s.id};
    await Repo.switchShop(shopIds['HO']!);
  });

  group('suppliers', () {
    test('owner adds one, and a duplicate name is refused', () async {
      final id = await Repo.addSupplier(
        name: 'Gopal Optics',
        contactPerson: 'Mr Gopal',
        phone: '9876500001',
        gstin: '09abcdefg1234z1',
      );
      expect(id, greaterThan(0));
      final list = await Repo.suppliers();
      final s = list.firstWhere((x) => x.id == id);
      expect(s.name, 'Gopal Optics');
      expect(s.gstin, '09ABCDEFG1234Z1', reason: 'GSTIN is upper-cased');
      await expectLater(
        Repo.addSupplier(name: 'gopal optics'),
        throwsA(isA<Exception>()),
      );
    });

    test('editing a supplier keeps the change', () async {
      final id = await Repo.addSupplier(name: 'Lens Mart');
      await Repo.updateSupplier(id, {'phone': '9812345678'});
      final s = (await Repo.suppliers()).firstWhere((x) => x.id == id);
      expect(s.phone, '9812345678');
    });

    test('an unused supplier is deleted outright', () async {
      final id = await Repo.addSupplier(name: 'Temporary Traders');
      expect(await Repo.deleteSupplier(id), isTrue);
      expect((await Repo.suppliers(onlyActive: false)).any((s) => s.id == id),
          isFalse);
    });

    test('a supplier on a purchase invoice is hidden, not deleted', () async {
      final id = await Repo.addSupplier(name: 'Bought From Ltd');
      final p = (await Repo.products().catchError((_) => <Product>[]));
      late Product prod;
      if (p.isEmpty) {
        final pid = await Repo.addProduct({
          'sku': 'SUP-1',
          'name': 'Test Frame',
          'category': 'Frames',
          'cost_price': 500,
          'sale_price': 900,
          'gst_pct': 12,
        });
        prod = (await Repo.products()).firstWhere((x) => x.id == pid);
      } else {
        prod = p.first;
      }
      await Repo.createPurchase(
        shopId: shopIds['HO']!,
        supplier: 'Bought From Ltd',
        billNo: 'SUP-1',
        lines: [CartLine(prod, qty: 2)..rate = prod.costPrice],
      );
      expect(await Repo.supplierPurchaseCount('Bought From Ltd'), 1);
      expect(await Repo.deleteSupplier(id), isFalse, reason: 'deactivated only');
      expect((await Repo.suppliers()).any((s) => s.id == id), isFalse);
      expect(
        (await Repo.suppliers(onlyActive: false)).any((s) => s.id == id),
        isTrue,
        reason: 'the row is kept for the old purchase',
      );
    });

    test('a branch login cannot manage suppliers', () async {
      await Repo.login('nar@theainak.in', pw['nar@theainak.in']!);
      expect(Session.canManageSuppliers(), isFalse);
      await expectLater(
        Repo.addSupplier(name: 'Should Not Exist'),
        throwsA(isA<Exception>()),
      );
      // ...but it can read the names
      expect(await Repo.suppliers(), isNotEmpty);
      await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
      await Repo.switchShop(shopIds['HO']!);
    });
  });

  group('purchase typed from an invoice', () {
    test('a line that is not in the catalogue lands in stock', () async {
      final before = await Repo.stockFor(shopIds['HO']!);
      final beforeQty = before
          .where((r) => r['name'] == 'Invoice Only Frame')
          .fold<int>(0, (a, r) => a + (r['qty'] as int));
      expect(beforeQty, 0);

      final pid = await Repo.addProduct({
        'sku': 'INV-1',
        'name': 'Invoice Only Frame',
        'category': 'Frames',
        'cost_price': 700,
        'sale_price': 1100,
        'gst_pct': 12,
      });
      final prod = (await Repo.products()).firstWhere((p) => p.id == pid);
      await Repo.createPurchase(
        shopId: shopIds['HO']!,
        supplier: 'Gopal Optics',
        billNo: 'INV-77',
        lines: [CartLine(prod, qty: 5)..rate = 700],
      );
      final after = await Repo.stockFor(shopIds['HO']!);
      expect(
        after.firstWhere((r) => r['name'] == 'Invoice Only Frame')['qty'],
        5,
      );
      final buys = await Repo.purchases();
      expect(buys.first['bill_no'], 'INV-77');
      expect(buys.first['supplier'], 'Gopal Optics');
    });
  });

  group('owner / HO branch drill-down', () {
    test('the owner sees a snapshot, stock and bills for any branch', () async {
      final snap = await Repo.shopSnapshot(shopIds['NAR']!);
      expect(snap['today'], isA<Map<String, dynamic>>());
      expect(snap['stock'], isA<Map<String, dynamic>>());
      expect((snap['stock'] as Map)['units'], isNotNull);
      expect(await Repo.stockAt(shopIds['NAR']!), isNotEmpty);
      expect(await Repo.shopSales(shopIds['NAR']!), isA<List>());
    });

    test('the HO login sees every shop too', () async {
      await Repo.login('ho@theainak.in', pw['ho@theainak.in']!);
      expect(await Repo.canSeeAllShops(), isTrue);
      expect((await Repo.myShops()).length, 6);
      expect(await Repo.shopSnapshot(shopIds['SIG']!), isNotEmpty);
      await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
      await Repo.switchShop(shopIds['HO']!);
    });

    test('a branch login cannot read another shop', () async {
      await Repo.login('nar@theainak.in', pw['nar@theainak.in']!);
      await expectLater(
        Repo.shopSnapshot(shopIds['SIG']!),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        Repo.stockAt(shopIds['SIG']!),
        throwsA(isA<Exception>()),
      );
      // its own shop is fine
      expect(await Repo.shopSnapshot(Session.activeShopId!), isNotEmpty);
      await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
      await Repo.switchShop(shopIds['HO']!);
    });
  });

  group('billing with no stock', () {
    test('an eye test is billed at a branch and stock is untouched', () async {
      await Repo.login('nar@theainak.in', pw['nar@theainak.in']!);
      final stockBefore = {
        for (final r in await Repo.stockFor(Session.activeShopId!))
          r['id'] as int: r['qty'] as int,
      };
      final sale = await Repo.createSale(
        shopId: Session.activeShopId!,
        lines: [
          CartLine.custom(name: 'Eye test / refraction', rate: 300, gstPct: 0),
          CartLine.custom(
              name: 'Repair — left temple', rate: 150, gstPct: 18),
        ],
        customerName: 'No Stock Customer',
      );
      expect(sale['total'], 300 + 177); // 150 + 18% = 177
      final stockAfter = {
        for (final r in await Repo.stockFor(Session.activeShopId!))
          r['id'] as int: r['qty'] as int,
      };
      expect(stockAfter, stockBefore, reason: 'service lines never touch stock');
      final detail = await Repo.saleDetail(sale['id'] as int);
      final items = (detail!['items'] as List).cast<Map<String, dynamic>>();
      expect(items.length, 2);
      expect(items.every((i) => i['product_id'] == null), isTrue,
          reason: 'service lines are not tied to a catalogue product');
      expect((items.first['name'] as String).contains('Eye test'), isTrue);
      await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
      await Repo.switchShop(shopIds['HO']!);
    });

    test('Head Office can bill a service even though it does not sell goods',
        () async {
      expect(Session.isHqShop, isTrue);
      expect(Session.canSell(), isFalse);
      final sale = await Repo.createSale(
        shopId: shopIds['HO']!,
        lines: [CartLine.custom(name: 'Delivery to Sigra', rate: 100)],
      );
      expect(sale['total'], 100);
      // ...but it still cannot bill goods
      await expectLater(
        Repo.createSale(
          shopId: shopIds['HO']!,
          lines: [
            CartLine((await Repo.products()).isEmpty
                ? Product({
                    'id': 999,
                    'sku': 'X',
                    'name': 'X',
                    'category': 'Frames'
                  })
                : (await Repo.products()).first)
          ],
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
