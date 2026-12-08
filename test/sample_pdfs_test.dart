// Renders sample documents (invoice + reports) into a temp folder and prints
// where they went, so the layout can be eyeballed without a phone. The folder is
// configurable (PDF_SAMPLES) because a CI runner has no /home/user.
//   flutter test test/sample_pdfs_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/models.dart';
import 'package:the_ainak/data/pdf_service.dart';
import 'package:the_ainak/data/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('write samples', () async {
    final out = Directory(
        Platform.environment['PDF_SAMPLES'] ?? '${Directory.systemTemp.path}/ainak_pdf_samples');
    if (!out.existsSync()) out.createSync(recursive: true);
    PdfService.outputDirOverride = out.path;

    Db.initPlatform();
    final tmp = await Directory.systemTemp.createTemp('ainak_samples');
    Db.folderOverride = tmp.path;

    // a fresh install starts empty: create the owner + the items we bill
    await Repo.createFirstOwner(name: 'Owner', email: 'owner@theainak.in', password: 'admin123');
    await Repo.login('owner@theainak.in', 'admin123');
    await Repo.switchShop(1);
    for (final c in <List<Object>>[
      ['FR-1001', 'Ray-Ban Aviator RB3025', 'Frames', 'Ray-Ban', 4500, 7999, 12],
      ['FR-1004', 'Fastrack Trendy Frame', 'Frames', 'Fastrack', 700, 1499, 12],
      ['LN-3002', 'Anti-Glare Coated Lens', 'Lenses', 'Generic', 600, 1499, 12],
      ['LN-3003', 'Progressive Lens', 'Lenses', 'Generic', 2500, 5999, 12],
    ]) {
      await Repo.addProduct({
        'sku': c[0], 'name': c[1], 'category': c[2], 'brand': c[3],
        'cost_price': c[4], 'sale_price': c[5], 'gst_pct': c[6], 'low_stock': 5,
      });
    }
    final catalogue = await Repo.products();
    await Repo.createPurchase(shopId: 5, supplier: 'Opening', billNo: 'OPEN-1',
        lines: [for (final p in catalogue) CartLine(p, qty: 20)..rate = p.costPrice]);
    for (final p in catalogue) {
      await Repo.transfer(fromShop: 5, toShop: 1, productId: p.id, qty: 10);
    }
    final products = await Repo.products();
    final frame = products.firstWhere((p) => p.sku == 'FR-1001');
    final lens = products.firstWhere((p) => p.sku == 'LN-3002');
    final sun = products.firstWhere((p) => p.sku == 'FR-1004');

    final first = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(frame, qty: 1), CartLine(lens, qty: 2)],
      discount: 300,
      amountPaid: 10000,
      mode: 'UPI',
      customerName: 'Ravi Kumar',
      customerPhone: '9876543210',
    );
    await Repo.createSale(
      shopId: 1,
      lines: [CartLine(sun, qty: 1)],
      mode: 'Cash',
      customerName: 'Sunita Devi',
    );
    await Repo.addPayment(
        shopId: 1, type: 'customer', partyName: 'Ravi Kumar',
        amount: (first['balance'] as double), mode: 'Cash', saleId: first['id'] as int);

    // a bill with an eye test attached + one cash memo without GST
    final eye = EyeTest()
      ..doctor = 'Dr. Shivanshu Chaurasia'
      ..unaidedR = '6/18'..unaidedL = '6/12'
      ..glassR = '6/6'..glassL = '6/9'
      ..rSph = '-1.75'..rCyl = '-0.50'..rAxis = '90'
      ..lSph = '-0.60'..lCyl = '-0.75'..lAxis = '180'
      ..nearR = '+1.00'..nearL = '+1.25'
      ..pd = '62'..notes = 'Slip No. 395 · reviewed in 6 months'
      ..lensTypes.addAll(['Polycarbonate', 'Anti-reflection coating', 'Progressive']);
    final rxSale = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(frame), CartLine(products.firstWhere((p) => p.sku == 'LN-3003'))],
      customerName: 'Ramesh Kumar',
      customerPhone: '9898989898',
      mode: 'Card',
      eyeTest: eye,
    );
    final memo = await Repo.createSale(
      shopId: 1,
      lines: [CartLine(products.firstWhere((p) => p.sku == 'FR-1004'))],
      customerName: 'Cash Memo Customer',
      gstMode: GstMode.none,
      mode: 'Cash',
    );

    final detail = await Repo.saleDetail(first['id'] as int);
    await PdfService.invoicePdf(detail!);
    final rxDetail = await Repo.saleDetail(rxSale['id'] as int);
    await PdfService.invoicePdf(rxDetail!);
    await PdfService.rxSlipPdf((await Repo.prescription((rxDetail['rx'] as Map)['id'] as int))!);
    await PdfService.invoicePdf((await Repo.saleDetail(memo['id'] as int))!);
    await PdfService.stockReport(await Repo.stockAll(), 'ALL SHOPS');
    await PdfService.gstReport(await Repo.gstr1());
    await PdfService.paymentsReport(await Repo.payments(), 'ALL SHOPS');
    await PdfService.salesReport(await Repo.sales(), 'ALL SHOPS');
    print('written to ${out.path}');
  });
}
