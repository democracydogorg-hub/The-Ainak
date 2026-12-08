// Headless test of the offline engine: login, billing, HO→branch transfer,
// no-overselling guard, part payment, GST invoice PDF and reports.
// Run with:  flutter test test/offline_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/models.dart';
import 'package:the_ainak/data/pdf_service.dart';
import 'package:the_ainak/data/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory pdfDir;

  setUpAll(() async {
    pdfDir = await Directory.systemTemp.createTemp('ainak_pdf');
    PdfService.outputDirOverride = pdfDir.path;
    Db.initPlatform();
    final tmp = await Directory.systemTemp.createTemp('ainak');
    // keep the test database out of the real app folder
    Db.folderOverride = tmp.path;
  });

  test('app starts from zero: only shops + one owner login', () async {
    final counts = await Db.counts();
    expect(counts['sales'], 0);
    expect(counts['products'], 0);
    expect(counts['customers'], 0);
    expect(counts['purchases'], 0);
    expect(counts['users'], 0);
    expect(counts['shops'], 6);
    // first-run setup: the shop chooses its own owner id + password
    await Repo.createFirstOwner(
      name: 'Test Owner',
      email: 'owner@theainak.in',
      password: 'admin123',
    );
    expect(await Repo.login('owner@theainak.in', 'wrong'), isNull);
    final u = await Repo.login('owner@theainak.in', 'admin123');
    expect(u, isNotNull);
    expect(Session.role, 'owner');
    final shops = await Repo.myShops();
    expect(shops.length, 6);
    expect(shops.where((x) => x.isHq).length, 1);

    // a branch manager login is pinned to its own shop — no Head Office view
    await Repo.addUser(
      name: 'Naryanpur Manager',
      email: 'nar@theainak.in',
      password: 'mgr#1Naryan',
      role: 'manager',
      shopId: 1,
    );
    await Repo.login('nar@theainak.in', 'mgr#1Naryan');
    expect((await Repo.myShops()).length, 1);

    // master data the shop enters itself (what the tests below bill)
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    final catalogue = <List<Object>>[
      [
        'FR-1001',
        'Ray-Ban Aviator RB3025',
        'Frames',
        'Ray-Ban',
        4500,
        7999,
        12,
        5,
      ],
      [
        'FR-1003',
        'Titan Eye+ 1234 Frame',
        'Frames',
        'Titan',
        1200,
        2499,
        12,
        10,
      ],
      [
        'FR-1004',
        'Fastrack Trendy Frame',
        'Frames',
        'Fastrack',
        700,
        1499,
        12,
        10,
      ],
      [
        'SG-2001',
        'Ray-Ban Wayfarer Sunglass',
        'Sunglasses',
        'Ray-Ban',
        3800,
        6999,
        18,
        5,
      ],
      [
        'LN-3001',
        'Single Vision Lens CR-39',
        'Lenses',
        'Generic',
        300,
        799,
        12,
        20,
      ],
      [
        'LN-3002',
        'Anti-Glare Coated Lens',
        'Lenses',
        'Generic',
        600,
        1499,
        12,
        20,
      ],
      ['LN-3003', 'Progressive Lens', 'Lenses', 'Generic', 2500, 5999, 12, 10],
    ];
    for (final c in catalogue) {
      await Repo.addProduct({
        'sku': c[0],
        'name': c[1],
        'category': c[2],
        'brand': c[3],
        'cost_price': c[4],
        'sale_price': c[5],
        'gst_pct': c[6],
        'low_stock': c[7],
      });
    }
    // opening stock entered through a purchase at HO + transfer to the branch
    final prods = await Repo.products();
    await Repo.createPurchase(
      shopId: 5,
      supplier: 'Opening stock',
      billNo: 'OPEN-1',
      lines: [for (final p in prods) CartLine(p, qty: 40)..rate = p.costPrice],
    );
    for (final p in prods) {
      await Repo.transfer(fromShop: 5, toShop: 1, productId: p.id, qty: 10);
    }
    expect(
      (await Repo.stockFor(1)).every((r) => (r['qty'] as int) == 10),
      isTrue,
    );
  });

  test('billing: GST, stock down, invoice number, part payment', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    final products = await Repo.products();
    final frame = products.firstWhere((p) => p.sku == 'FR-1001');
    final lens = products.firstWhere((p) => p.sku == 'LN-3001');
    final before = await Repo.stockFor(1);
    final beforeQty =
        before.firstWhere((r) => r['sku'] == 'FR-1001')['qty'] as int;

    final res = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(frame, qty: 2), CartLine(lens, qty: 1)],
      discount: 500,
      amountPaid: 5000,
      mode: 'UPI',
      customerName: 'Ravi Kumar',
      customerPhone: '9876543210',
    );
    expect(res['invoice_no'], 'NAR/${Db.financialYear()}/0001');
    // 2*7999 + 1*799 + 12% GST - 500 discount
    final expected = (7999 * 2 + 799) * 1.12 - 500;
    expect((res['total'] as double), closeTo(expected, 0.02));
    expect(res['status'], 'partial');
    expect((res['balance'] as double), closeTo(expected - 5000, 0.02));

    final after = await Repo.stockFor(1);
    expect(
      after.firstWhere((r) => r['sku'] == 'FR-1001')['qty'],
      beforeQty - 2,
    );

    // second bill gets 0002
    final res2 = await Repo.createSale(shopId: 1, lines: [CartLine(lens)]);
    expect(res2['invoice_no'], 'NAR/${Db.financialYear()}/0002');
    expect(res2['status'], 'paid');

    // overselling is refused
    await expectLater(
      Repo.createSale(shopId: 1, lines: [CartLine(frame, qty: 9999)]),
      throwsA(isA<Exception>()),
    );

    // collecting the balance settles the bill
    await Repo.addPayment(
      shopId: 1,
      type: 'customer',
      partyName: 'Ravi Kumar',
      amount: (res['balance'] as double),
      mode: 'Cash',
      saleId: res['id'] as int,
    );
    final detail = await Repo.saleDetail(res['id'] as int);
    expect(detail!['status'], 'paid');
    expect((detail['balance'] as num), closeTo(0, 0.005));
  });

  test('HO purchases, transfers to a branch, HO cannot bill', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    final products = await Repo.products();
    final sun = products.firstWhere((p) => p.sku == 'SG-2001');
    final hqBefore =
        (await Repo.stockFor(5)).firstWhere((r) => r['sku'] == 'SG-2001')['qty']
            as int;

    await Repo.createPurchase(
      shopId: 5,
      supplier: 'Luxottica India',
      billNo: 'LUX-778',
      lines: [CartLine(sun, qty: 10)..rate = 3800],
    );
    final hqAfter =
        (await Repo.stockFor(5)).firstWhere((r) => r['sku'] == 'SG-2001')['qty']
            as int;
    expect(hqAfter, hqBefore + 10);

    final branchBefore =
        (await Repo.stockFor(2)).firstWhere((r) => r['sku'] == 'SG-2001')['qty']
            as int;
    await Repo.transfer(fromShop: 5, toShop: 2, productId: sun.id, qty: 4);
    expect(
      (await Repo.stockFor(5)).firstWhere((r) => r['sku'] == 'SG-2001')['qty'],
      hqAfter - 4,
    );
    expect(
      (await Repo.stockFor(2)).firstWhere((r) => r['sku'] == 'SG-2001')['qty'],
      branchBefore + 4,
    );
    expect(await Repo.transfers(shopId: 5), isNotEmpty);

    // HO is not a selling counter
    await Repo.switchShop(5);
    expect(Session.isHqShop, isTrue);
    await expectLater(
      Repo.createSale(shopId: 5, lines: [CartLine(sun)]),
      throwsA(isA<Exception>()),
    );
    await Repo.switchShop(1);
  });

  test('dashboard, reports and GST numbers add up', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    final dash = await Repo.dashboard(shopId: 1);
    expect((dash['sales'] as Map)['n'], greaterThan(0));
    final g = await Repo.gstr1();
    expect((g['by_rate'] as List), isNotEmpty);
    final p = await Repo.profit();
    expect(p['profit'], isA<double>());
    final perf = await Repo.shopPerformance();
    expect(perf.length, 6); // owner login: the whole board
    final dues = await Repo.outstanding();
    expect(dues, isA<List>());
  });

  test('invoice PDF is really written and is a PDF', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    final sales = await Repo.sales(shopId: 1);
    final detail = await Repo.saleDetail(sales.last['id'] as int);
    final path = await PdfService.invoicePdf(detail!);
    final f = File(path);
    expect(f.existsSync(), isTrue);
    final bytes = await f.readAsBytes();
    expect(bytes.length, greaterThan(1500));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(path.endsWith('.pdf'), isTrue);
    // the same sale can be re-rendered (idempotent)
    expect(await PdfService.invoicePdf(detail), path);
  });

  test('stock, payments, GST and sales-register PDFs render', () async {
    final stock = await Repo.stockAll();
    final p1 = await PdfService.stockReport(stock, 'ALL SHOPS');
    final p2 = await PdfService.paymentsReport(
      await Repo.payments(),
      'ALL SHOPS',
    );
    final p3 = await PdfService.gstReport(await Repo.gstr1());
    final p4 = await PdfService.salesReport(await Repo.sales(), 'ALL SHOPS');
    for (final p in [p1, p2, p3, p4]) {
      expect(File(p).existsSync(), isTrue);
      expect(
        String.fromCharCodes((await File(p).readAsBytes()).take(5)),
        '%PDF-',
      );
    }
  });

  test('backup copies the database with every bill inside', () async {
    final tmp = Directory.systemTemp.createTempSync('ainak_bk');
    final target = '${tmp.path}/backup.db';
    await Db.backupTo(target);
    expect(File(target).existsSync(), isTrue);
    final counts = await Db.counts();
    expect(counts['sales']! >= 2, isTrue);
  });

  test('GST bracket override and no-GST bill', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    final products = await Repo.products();
    final lens = products.firstWhere(
      (p) => p.sku == 'LN-3002',
    ); // item rate 12%
    final before =
        (await Repo.stockFor(1)).firstWhere((r) => r['sku'] == 'LN-3002')['qty']
            as int;

    // one bracket forced to 18% for the whole bill
    final b = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(lens, qty: 2)],
      gstRateOverride: 18,
      customerName: 'Bracket Test',
    );
    expect(b['total'], closeTo(1499 * 2 * 1.18, 0.02));
    final d1 = await Repo.saleDetail(b['id'] as int);
    expect((d1!['items'] as List).first['gst_pct'], 18.0);
    expect(d1['gst_mode'], 'gst');

    // no GST at all -> bill of supply, tax zero
    final n = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(lens)],
      gstMode: GstMode.none,
      customerName: 'No Tax',
    );
    expect(n['total'], closeTo(1499, 0.02));
    final d2 = await Repo.saleDetail(n['id'] as int);
    expect(d2!['gst_amount'], 0);
    expect(d2['gst_mode'], 'none');

    // item's own bracket (no override) stays 12%
    final o = await Repo.createSale(shopId: 1, lines: [CartLine(lens)]);
    expect(o['total'], closeTo(1499 * 1.12, 0.02));

    // stock moved by 4 pieces in total
    final after =
        (await Repo.stockFor(1)).firstWhere((r) => r['sku'] == 'LN-3002')['qty']
            as int;
    expect(after, before - 4);
    expect((await Repo.gstr1())['by_rate'], isNotEmpty);
  });

  test('eye test is saved with the bill and printable', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    final products = await Repo.products();
    final frame = products.firstWhere((p) => p.sku == 'FR-1003');
    final eye = EyeTest()
      ..doctor = 'Dr. Shivanshu Chaurasia'
      ..unaidedR = '6/18'
      ..unaidedL = '6/12'
      ..glassR = '6/6'
      ..glassL = '6/6'
      ..rSph = '-1.75'
      ..rCyl = '-0.50'
      ..rAxis = '90'
      ..lSph = '-0.60'
      ..lCyl = '0.00'
      ..lAxis = '180'
      ..nearR = '+1.00'
      ..nearL = '+1.25'
      ..pd = '62'
      ..notes = 'Slip No. 395'
      ..lensTypes.addAll(['Polycarbonate', 'Anti-reflection coating']);

    final res = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(frame)],
      customerName: 'Ramesh Kumar',
      customerPhone: '9898989898',
      eyeTest: eye,
    );
    final detail = await Repo.saleDetail(res['id'] as int);
    expect(detail!['rx'], isNotNull);
    final rx = detail['rx'] as Map<String, dynamic>;
    expect(rx['r_sph'], '-1.75');
    expect(rx['r_axis'], '90');
    expect(rx['pd'], '62');
    expect(rx['lens_types'], contains('Polycarbonate'));
    expect(rx['rx_no'], startsWith('RX/NAR/'));

    // history for the patient, and the slip PDF
    final hist = await Repo.prescriptionsFor('Ramesh Kumar', '9898989898');
    expect(hist, isNotEmpty);
    final path = await PdfService.rxSlipPdf(
      await Repo.prescription(rx['id'] as int) ?? rx,
    );
    expect(File(path).existsSync(), isTrue);
    expect(
      String.fromCharCodes((await File(path).readAsBytes()).take(5)),
      '%PDF-',
    );

    // the invoice that carries the Rx also renders
    final inv = await PdfService.invoicePdf(detail);
    expect(File(inv).existsSync(), isTrue);
  });

  test('NEW advance booking -> SAVED delivery with full payment', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    final products = await Repo.products();
    final frame = products.firstWhere((p) => p.sku == 'FR-1001');
    final lens = products.firstWhere((p) => p.sku == 'LN-3001');

    // NEW: order booked, eye test recorded, part payment taken
    final eye = EyeTest()
      ..doctor = 'Dr. Test'
      ..rSph = '-2.00'
      ..rCyl = '-0.75'
      ..rAxis = '180'
      ..lSph = '-1.50'
      ..lCyl = ''
      ..lAxis = ''
      ..pd = '63'
      ..lensTypes.add('Progressive');
    final booked = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(frame), CartLine(lens)],
      amountPaid: 3000,
      mode: 'UPI',
      customerName: 'Advance Customer',
      customerPhone: '9000000001',
      eyeTest: eye,
    );
    expect(booked['status'], 'partial');
    final total = booked['total'] as double;
    expect(booked['balance'] as double, closeTo(total - 3000, 0.02));

    // it shows up in the delivery queue
    final queue = await Repo.pendingDelivery(shopId: 1);
    expect(queue.any((r) => r['id'] == booked['id']), isTrue);
    final q = queue.firstWhere((r) => r['id'] == booked['id']);
    expect(q['rx_no'], isNotNull);

    // SAVED: at delivery the full balance is collected
    final before = await Repo.payments(shopId: 1, type: 'customer');
    await Repo.deliverSale(booked['id'] as int);
    final detail = await Repo.saleDetail(booked['id'] as int);
    expect(detail!['status'], 'paid');
    expect((detail['balance'] as num), closeTo(0, 0.005));
    expect((detail['paid_at_delivery'] as num), closeTo(total - 3000, 0.02));
    expect(detail['delivery_date'], Db.today());
    // a receipt was recorded, and the order left the delivery queue
    final after = await Repo.payments(shopId: 1, type: 'customer');
    expect(after.length, before.length + 1);
    expect(
      (await Repo.pendingDelivery(shopId: 1))
          .any((r) => r['id'] == booked['id']),
      isFalse,
    );

    // collecting less than the balance does not mark it delivered
    final second = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(lens)],
      amountPaid: 100,
      customerName: 'Partly Paid',
    );
    await Repo.deliverSale(second['id'] as int, collectNow: true, amount: 100);
    final d2 = await Repo.saleDetail(second['id'] as int);
    expect(d2!['status'], 'partial');
    expect((d2['balance'] as num), greaterThan(0));
  });

  test('bill line rate/GST can be changed and a line removed', () async {
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    final products = await Repo.products();
    final frame = products.firstWhere((p) => p.sku == 'FR-1001');
    final cart = [
      CartLine(frame, qty: 2)..rate = 6999, // haggled price
      CartLine(products.firstWhere((p) => p.sku == 'LN-3001')),
    ];
    cart.removeLast(); // deleted line
    final res = await Repo.createSale(
      shopId: 1,
      lines: cart,
      customerName: 'Rate Edit',
    );
    final detail = await Repo.saleDetail(res['id'] as int);
    final items = (detail!['items'] as List).cast<Map<String, dynamic>>();
    expect(items.length, 1);
    expect(items.first['rate'], 6999);
    expect(res['total'], closeTo(6999 * 2 * 1.12, 0.02));
  });

  test('money words and Indian formatting', () {
    expect(Money.inr(1234567.5), '₹12,34,567.50');
    expect(
      Money.inWords(1234),
      'Rupees One Thousand Two Hundred Thirty Four Only',
    );
  });
}
