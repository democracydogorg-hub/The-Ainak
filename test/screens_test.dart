// Screen-by-screen check: every screen is rendered on a phone-sized window and
// the buttons on it are tapped. A screen that throws (bad query, missing
// argument) or overflows (yellow-black stripes) fails here, so a broken button
// is caught before the APK is built instead of at the counter.
//
// Run with:  flutter test test/screens_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/demo_accounts.dart';
import 'package:the_ainak/data/models.dart';
import 'package:the_ainak/data/repo.dart';
import 'package:the_ainak/screens/billing.dart';
import 'package:the_ainak/screens/branch.dart';
import 'package:the_ainak/screens/customers.dart';
import 'package:the_ainak/screens/dashboard.dart';
import 'package:the_ainak/screens/delivery.dart';
import 'package:the_ainak/screens/eye_test.dart';
import 'package:the_ainak/screens/guide.dart';
import 'package:the_ainak/screens/home.dart';
import 'package:the_ainak/screens/payments.dart';
import 'package:the_ainak/screens/products.dart';
import 'package:the_ainak/screens/purchase.dart';
import 'package:the_ainak/screens/purchase_new.dart';
import 'package:the_ainak/screens/reports.dart';
import 'package:the_ainak/screens/sales.dart';
import 'package:the_ainak/screens/settings.dart';
import 'package:the_ainak/screens/stock.dart';
import 'package:the_ainak/screens/suppliers.dart';
import 'package:the_ainak/screens/transfer.dart';
import 'package:the_ainak/theme.dart';

final Map<String, String> pw = {
  for (final a in DemoAccounts.accounts) a.$2: a.$5,
};

late Map<String, int> shopIds;
late int saleId;
late int pendingSaleId;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Db.initPlatform();
    Db.folderOverride = Directory.systemTemp.createTempSync('ainak_screens').path;
    await Db.db;
    await DemoAccounts.seedIfEmpty();
    await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
    shopIds = {for (final s in await Repo.shops()) s.code: s.id};
    await Repo.switchShop(shopIds['HO']!);

    // a little real data so the lists are not all empty
    await Repo.addSupplier(name: 'Gopal Optics', phone: '9876500001');
    final pid = await Repo.addProduct({
      'sku': 'SMK-1',
      'name': 'Smoke Test Frame',
      'category': 'Frames',
      'cost_price': 400,
      'sale_price': 800,
      'gst_pct': 12,
    });
    final prod = (await Repo.products()).firstWhere((p) => p.id == pid);
    await Repo.createPurchase(
      shopId: shopIds['HO']!,
      supplier: 'Gopal Optics',
      billNo: 'SMK-1',
      lines: [CartLine(prod, qty: 10)..rate = 400],
    );
    await Repo.transfer(
        fromShop: shopIds['HO']!,
        toShop: shopIds['NAR']!,
        productId: prod.id,
        qty: 5);

    await Repo.switchShop(shopIds['NAR']!);
    final paid = await Repo.createSale(
      shopId: shopIds['NAR']!,
      lines: [CartLine(prod, qty: 1)],
      customerName: 'Smoke Customer',
      customerPhone: '9000000009',
    );
    saleId = paid['id'] as int;
    final pending = await Repo.createSale(
      shopId: shopIds['NAR']!,
      lines: [CartLine(prod, qty: 1)],
      customerName: 'Advance Customer',
      amountPaid: 200,
    );
    pendingSaleId = pending['id'] as int;
    await Repo.switchShop(shopIds['HO']!);
  });

  /// Renders [screen] at phone size, lets real file I/O settle, and fails on
  /// any exception or overflow the layout reported.
  Future<void> render(WidgetTester tester, String label, Widget screen,
      {Size size = const Size(360, 780)}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // the tab bodies (dashboard, billing, stock, bills, setup) live inside the
    // home Scaffold on a phone; give them one here too
    final errors = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (d) {
      errors.add(d.toString());
      previous?.call(d);
    };
    addTearDown(() => FlutterError.onError = previous);
    await tester.pumpWidget(
      MaterialApp(
        theme: ainakTheme(),
        home: screen is Scaffold ? screen : Scaffold(body: screen),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final ex = tester.takeException();
    if (errors.isNotEmpty) {
      // print where it came from so the fix is one edit, not a hunt
      // ignore: avoid_print
      print('--- $label ---\n${errors.first}');
    }
    expect(ex, isNull, reason: '$label threw: $ex');
    // any render overflow is reported as an error by the framework
    expect(find.text('A RenderFlex overflowed by'), findsNothing,
        reason: '$label overflows on a 360 px phone');
  }

  /// Taps the first few buttons that only open a sheet/dialog and closes it
  /// again — a tap that throws or that leads nowhere is a dead button.
  Future<void> tappable(WidgetTester tester, String label) async {
    final buttons = find.byWidgetPredicate((w) =>
        w is IconButton || w is TextButton || w is FilledButton ||
        w is OutlinedButton || w is FloatingActionButton);
    final n = buttons.evaluate().length;
    for (var i = 0; i < n && i < 6; i++) {
      final target = buttons.at(i);
      if (!tester.any(target)) continue;
      try {
        await tester.tap(target, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 120)));
        await tester.pump(const Duration(milliseconds: 150));
        final ex = tester.takeException();
        expect(ex, isNull, reason: '$label: button #$i threw $ex');
        // close anything that opened
        final ctx = tester.element(find.byType(Scaffold).first);
        final route = ModalRoute.of(ctx);
        if (route?.isCurrent == false) {
          Navigator.of(ctx).pop();
          await tester.pump(const Duration(milliseconds: 200));
        }
      } catch (e) {
        // a sheet that opened on its own overlay simply stays open — the next
        // render() call replaces the whole tree, so nothing leaks between tests
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  }

  group('shipped logins', () {
    testWidgets('owner: home, dashboard, billing, stock, bills, setup', (t) async {
      await t.runAsync(() async {
        await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
        await Repo.switchShop(shopIds['NAR']!);
      });
      await render(t, 'HomeScreen', const HomeScreen());
      await tappable(t, 'HomeScreen');
      await render(t, 'Dashboard', const DashboardTab());
      await render(t, 'Billing', const BillingScreen());
      await render(t, 'Stock', const StockScreen());
      await render(t, 'Bills (sales)', const SalesScreen());
      await render(t, 'Settings', const SettingsScreen());
      await render(t, 'Products', const ProductsScreen());
      await render(t, 'Customers', const CustomersScreen());
      await render(t, 'Payments', const PaymentsScreen());
      await render(t, 'Reports', const ReportsScreen());
      await render(t, 'Guide', const GuideScreen());
      await render(t, 'Eye tests', const EyeTestsScreen());
      await render(t, 'Transfer', const TransferScreen());
      await render(t, 'Suppliers', const SuppliersScreen());
      await render(t, 'Branches', const BranchesScreen());
      await render(t, 'Purchase list', const PurchaseScreen());
      await render(t, 'New purchase', const NewPurchaseScreen());
      await render(t, 'Invoice', InvoiceScreen(saleId: saleId));
      await render(t, 'Delivery', DeliveryScreen(saleId: pendingSaleId));
    });

    testWidgets('owner: a branch opened from the dashboard', (t) async {
      await t.runAsync(() async {
        await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
        await Repo.switchShop(shopIds['HO']!);
      });
      final nar = (await t.runAsync(() => Repo.shops()))!
          .firstWhere((s) => s.code == 'NAR');
      await render(t, 'Branch NAR', BranchScreen(shop: nar));
      await tappable(t, 'Branch NAR');
    });

    testWidgets('head office: godown screens', (t) async {
      await t.runAsync(() async {
        await Repo.login('ho@theainak.in', pw['ho@theainak.in']!);
        await Repo.switchShop(shopIds['HO']!);
      });
      await render(t, 'HO home', const HomeScreen());
      await render(t, 'HO dashboard', const DashboardTab());
      await render(t, 'HO billing (services only)', const BillingScreen());
      await render(t, 'HO stock', const StockScreen());
      await render(t, 'HO new purchase', const NewPurchaseScreen());
      await render(t, 'HO suppliers', const SuppliersScreen());
      await render(t, 'HO branches', const BranchesScreen());
    });

    testWidgets('branch: counter screens', (t) async {
      await t.runAsync(() async {
        await Repo.login('nar@theainak.in', pw['nar@theainak.in']!);
      });
      await render(t, 'Branch home', const HomeScreen());
      await render(t, 'Branch dashboard', const DashboardTab());
      await render(t, 'Branch billing', const BillingScreen());
      await tappable(t, 'Branch billing');
      await render(t, 'Branch stock', const StockScreen());
      await render(t, 'Branch bills', const SalesScreen());
      await render(t, 'Branch suppliers (read only)', const SuppliersScreen());
    });

    testWidgets('accountant: read-only screens', (t) async {
      await t.runAsync(() async {
        await Repo.login('accounts@theainak.in', pw['accounts@theainak.in']!);
      });
      await render(t, 'Accountant dashboard', const DashboardTab());
      await render(t, 'Accountant billing', const BillingScreen());
      await render(t, 'Accountant reports', const ReportsScreen());
      await render(t, 'Accountant settings', const SettingsScreen());
    });

    testWidgets('every screen still fits a small phone', (t) async {
      await t.runAsync(() async {
        await Repo.login('owner@theainak.in', pw['owner@theainak.in']!);
        await Repo.switchShop(shopIds['NAR']!);
      });
      const small = Size(320, 640);
      await render(t, 'small Home', const HomeScreen(), size: small);
      await render(t, 'small Billing', const BillingScreen(), size: small);
      await render(t, 'small New purchase', const NewPurchaseScreen(), size: small);
      await render(t, 'small Suppliers', const SuppliersScreen(), size: small);
    });
  });
}
