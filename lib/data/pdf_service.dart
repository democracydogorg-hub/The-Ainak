/// PDF output: GST tax invoice for each bill, plus stock / payment / GST reports.
/// Files are written into the app's documents folder and then shared out
/// (WhatsApp, Drive, Gmail, or "Save to Downloads") with the system sheet.
library;

import 'dart:io';

import 'package:flutter/services.dart' show rootBundle, ByteData;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'db.dart';
import 'models.dart';

class PdfService {
  static const _ink = PdfColor.fromInt(0xFF14181F);
  static const _muted = PdfColor.fromInt(0xFF6B7280);
  static const _line = PdfColor.fromInt(0xFFD8DEE7);
  static const _accent = PdfColor.fromInt(0xFF0E7C7B);
  static const _band = PdfColor.fromInt(0xFFF2F5F8);

  static pw.Font? _regular;
  static pw.Font? _bold;
  static pw.ThemeData? _theme;

  static pw.MemoryImage? _logoWide;
  static pw.MemoryImage? _logoMark;

  static Future<ByteData> _bytes(String path) => rootBundle.load(path);

  /// The Ainak eye logo, as used on the earlier versions' invoices.
  static Future<pw.MemoryImage?> logoWide() async {
    if (_logoWide != null) return _logoWide;
    try {
      _logoWide = pw.MemoryImage(
        (await _bytes('assets/logo_wide.jpg')).buffer.asUint8List(),
      );
    } catch (_) {
      _logoWide = null;
    }
    return _logoWide;
  }

  static Future<pw.MemoryImage?> logoMark() async {
    if (_logoMark != null) return _logoMark;
    try {
      _logoMark = pw.MemoryImage(
        (await _bytes('assets/logo_mark.png')).buffer.asUint8List(),
      );
    } catch (_) {
      _logoMark = null;
    }
    return _logoMark;
  }

  /// The default PDF fonts cannot draw ₹ or —, so the bundled DejaVu faces
  /// (they carry the rupee sign) are used for every document.
  static Future<pw.ThemeData> _themeData() async {
    if (_theme != null) return _theme!;
    _regular ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
    );
    _bold ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'),
    );
    _theme = pw.ThemeData.withFont(base: _regular, bold: _bold);
    return _theme!;
  }

  static pw.TextStyle _t(double s, {bool bold = false, PdfColor? color}) =>
      pw.TextStyle(
        fontSize: s,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color ?? _ink,
      );

  /// Set this in tests (or anywhere without a platform channel) to redirect
  /// the generated files.
  static String? outputDirOverride;

  static Future<Directory> _dir() async {
    final base =
        outputDirOverride ?? (await getApplicationDocumentsDirectory()).path;
    final d = Directory('$base/ainak_pdf');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static String _safe(String s) =>
      s.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');

  // ------------------------------------------------------------- invoice
  /// Renders one bill as an A5-ish GST invoice (fits a thermal/A5 print too).
  static Future<String> invoicePdf(Map<String, dynamic> sale) async {
    final doc = pw.Document(
      title: 'Invoice ${sale['invoice_no']}',
      author: 'The Ainak',
      theme: await _themeData(),
    );
    final logo = await logoMark();
    final items = (sale['items'] as List).cast<Map<String, dynamic>>();
    final total = (sale['total'] as num).toDouble();
    final paid = (sale['paid'] as num).toDouble();
    final balance = (sale['balance'] as num).toDouble();
    final subtotal = (sale['subtotal'] as num).toDouble();
    final gst = (sale['gst_amount'] as num).toDouble();
    final disc = (sale['discount'] as num).toDouble();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(18),
        footer: (ctx) => pw.Column(
          children: [
            pw.Divider(color: _line, height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('The Ainak · Varanasi', style: _t(6.5, color: _muted)),
                pw.Text(
                  'Page ${ctx.pageNumber}/${ctx.pagesCount}',
                  style: _t(6.5, color: _muted),
                ),
              ],
            ),
          ],
        ),
        build: (ctx) => [
          // ---- header
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null)
                pw.ClipRRect(
                  horizontalRadius: 8,
                  verticalRadius: 8,
                  child: pw.Image(
                    logo,
                    width: 34,
                    height: 34,
                    fit: pw.BoxFit.contain,
                  ),
                )
              else
                pw.Container(
                  width: 34,
                  height: 34,
                  decoration: pw.BoxDecoration(
                    color: _accent,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'A',
                    style: _t(20, bold: true, color: PdfColors.white),
                  ),
                ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      sale['shop_name'] ?? 'The Ainak',
                      style: _t(13, bold: true),
                    ),
                    if ((sale['shop_address'] ?? '')
                        .toString()
                        .trim()
                        .isNotEmpty)
                      pw.Text(
                        '${sale['shop_address']}',
                        style: _t(7.5, color: _muted),
                      ),
                    pw.Text(
                      [
                        if ((sale['shop_phone'] ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty)
                          'Phone ${sale['shop_phone']}',
                        if ((sale['shop_gstin'] ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty)
                          'GSTIN ${sale['shop_gstin']}',
                      ].join('  ·  '),
                      style: _t(7.5, color: _muted),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: pw.BoxDecoration(
                      color: _ink,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      (sale['gst_mode'] ?? 'gst') == 'none'
                          ? 'BILL OF SUPPLY'
                          : 'TAX INVOICE',
                      style: _t(7.5, bold: true, color: PdfColors.white),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(sale['invoice_no'] ?? '', style: _t(9, bold: true)),
                  pw.Text(
                    Money.dateShort(sale['sale_date'] ?? ''),
                    style: _t(7.5, color: _muted),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(height: 2, color: _accent),
          pw.SizedBox(height: 10),

          // ---- party
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: _band,
              borderRadius: pw.BorderRadius.circular(5),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BILLED TO',
                        style: _t(6.5, bold: true, color: _muted),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        (sale['customer_name'] ?? '').toString().isEmpty
                            ? 'Walk-in customer'
                            : sale['customer_name'],
                        style: _t(9, bold: true),
                      ),
                      pw.Text(
                        (sale['customer_phone'] ?? '').toString(),
                        style: _t(7.5, color: _muted),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'PAYMENT',
                      style: _t(6.5, bold: true, color: _muted),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '${sale['payment_mode'] ?? 'Cash'} · ${(sale['status'] ?? '').toString().toUpperCase()}',
                      style: _t(8, bold: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),

          // ---- items
          pw.Table(
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _line, width: .5),
            ),
            columnWidths: {
              0: const pw.FlexColumnWidth(4.4),
              1: const pw.FlexColumnWidth(1.1),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1.0),
              4: const pw.FlexColumnWidth(1.8),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _ink),
                children: [
                  _cell('ITEM', head: true),
                  _cell('QTY', head: true, right: true),
                  _cell('RATE', head: true, right: true),
                  _cell('GST', head: true, right: true),
                  _cell('AMOUNT', head: true, right: true),
                ],
              ),
              for (final it in items)
                pw.TableRow(
                  children: [
                    _cell('${it['name']}\n${it['sku']}', small: true),
                    _cell('${it['qty']}', right: true),
                    _cell(
                      Money.inr((it['rate'] as num), decimals: false),
                      right: true,
                    ),
                    _cell(
                      '${(it['gst_pct'] as num).toStringAsFixed(0)}%',
                      right: true,
                    ),
                    _cell(
                      Money.inr((it['line_total'] as num)),
                      right: true,
                      bold: true,
                    ),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 8),

          // ---- totals
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'AMOUNT IN WORDS',
                      style: _t(6.5, bold: true, color: _muted),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(Money.inWords(total), style: _t(7.5)),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'DECLARATION',
                      style: _t(6.5, bold: true, color: _muted),
                    ),
                    pw.Text(
                      (sale['footer_note'] ??
                              'Goods returnable with bill within 7 days.')
                          .toString(),
                      style: _t(7, color: _muted),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 12),
              pw.SizedBox(
                width: 150,
                child: pw.Column(
                  children: [
                    _tot('Taxable value', Money.inr(subtotal)),
                    _tot('GST', Money.inr(gst)),
                    if (disc > 0) _tot('Discount', '- ${Money.inr(disc)}'),
                    pw.Divider(color: _line, height: 6),
                    _tot('Grand total', Money.inr(total), strong: true),
                    _tot('Paid', Money.inr(paid)),
                    _tot(
                      'Balance due',
                      Money.inr(balance),
                      strong: balance > 0.005,
                      warn: balance > 0.005,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((sale['gst_mode'] ?? 'gst') == 'none')
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 6),
              child: pw.Text(
                'GST NOT APPLIED — cash memo (bill of supply).',
                style: _t(6.5, bold: true, color: PdfColors.red800),
              ),
            ),
          if (sale['rx'] != null)
            _rxBlock((sale['rx'] as Map).cast<String, dynamic>()),
          pw.SizedBox(height: 12),
          if ((sale['shop_upi'] ?? '').toString().isNotEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _line, width: .6),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'PAY BY UPI',
                    style: _t(6.5, bold: true, color: _muted),
                  ),
                  pw.Text('${sale['shop_upi']}', style: _t(7.5, bold: true)),
                  if (balance > 0.005)
                    pw.Text(
                      '₹${balance.toStringAsFixed(2)}',
                      style: _t(7.5, bold: true, color: _accent),
                    ),
                ],
              ),
            ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Thank you for shopping with The Ainak.',
                    style: _t(8, bold: true, color: _accent),
                  ),
                  pw.Text(
                    'This is a computer-generated invoice — valid without signature.',
                    style: _t(6.5, color: _muted),
                  ),
                  if ((sale['shop_timings'] ?? '').toString().isNotEmpty)
                    pw.Text(
                      'Shop hours ${sale['shop_timings']}',
                      style: _t(6.5, color: _muted),
                    ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(width: 90, height: .7, color: _line),
                  pw.SizedBox(height: 2),
                  pw.Text('For The Ainak', style: _t(6.5, color: _muted)),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    final dir = await _dir();
    final f = File('${dir.path}/Invoice_${_safe('${sale['invoice_no']}')}.pdf');
    await f.writeAsBytes(await doc.save());
    return f.path;
  }

  /// Compact "power box" appended to the invoice when an eye test was done.
  static pw.Widget _rxBlock(Map<String, dynamic> rx) {
    String v(Object? x) => (x ?? '').toString();
    pw.Widget line(String label, String re, String le) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Text(label, style: _t(6.5, color: _muted)),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              re.isEmpty ? '—' : re,
              textAlign: pw.TextAlign.center,
              style: _t(7.5, bold: true),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              le.isEmpty ? '—' : le,
              textAlign: pw.TextAlign.center,
              style: _t(7.5, bold: true),
            ),
          ),
        ],
      ),
    );
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line, width: .6),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'EYE TEST / POWER (Rx)',
                style: _t(6.5, bold: true, color: _accent),
              ),
              pw.Text(v(rx['rx_no']), style: _t(6.5, color: _muted)),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Row(
            children: [
              pw.Expanded(flex: 3, child: pw.Text('', style: _t(6))),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'R (RE)',
                  textAlign: pw.TextAlign.center,
                  style: _t(6.5, bold: true, color: _muted),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'L (LE)',
                  textAlign: pw.TextAlign.center,
                  style: _t(6.5, bold: true, color: _muted),
                ),
              ),
            ],
          ),
          line(
            'Distance  Sph / Cyl / Axis',
            '${v(rx['r_sph'])}${v(rx['r_cyl']).isEmpty ? '' : ' / ${v(rx['r_cyl'])}'}${v(rx['r_axis']).isEmpty ? '' : ' x ${v(rx['r_axis'])}'}',
            '${v(rx['l_sph'])}${v(rx['l_cyl']).isEmpty ? '' : ' / ${v(rx['l_cyl'])}'}${v(rx['l_axis']).isEmpty ? '' : ' x ${v(rx['l_axis'])}'}',
          ),
          line('Near / add', v(rx['near_r']), v(rx['near_l'])),
          line('Vision without glass', v(rx['unaided_r']), v(rx['unaided_l'])),
          line('Vision with glass', v(rx['glass_r']), v(rx['glass_l'])),
          line('Pupillary distance (PD)', v(rx['pd']), ''),
          if (v(rx['lens_types']).isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 3),
              child: pw.Text('Lens: ${v(rx['lens_types'])}', style: _t(6.5)),
            ),
          if (v(rx['doctor']).isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                'Tested by ${v(rx['doctor'])}',
                style: _t(6.5, color: _muted),
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _cell(
    String s, {
    bool head = false,
    bool right = false,
    bool bold = false,
    bool small = false,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(horizontal: 4, vertical: head ? 4 : 5),
      child: pw.Text(
        s,
        textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
        style: _t(
          head ? 6.5 : (small ? 7 : 8),
          bold: head || bold,
          color: head ? PdfColors.white : _ink,
        ),
      ),
    );
  }

  static pw.Widget _tot(
    String label,
    String value, {
    bool strong = false,
    bool warn = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: _t(
              strong ? 8.5 : 7.5,
              bold: strong,
              color: warn ? PdfColors.red800 : _muted,
            ),
          ),
          pw.Text(
            value,
            style: _t(
              strong ? 9 : 7.5,
              bold: strong,
              color: warn ? PdfColors.red800 : _ink,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- Rx slip
  /// A5 prescription / eye-test slip, laid out like the earlier version.
  static Future<String> rxSlipPdf(Map<String, dynamic> rx) async {
    String v(Object? x) => (x ?? '').toString();
    final lensChosen = v(rx['lens_types']).toLowerCase();
    final doc = pw.Document(
      title: 'Eye test ${rx['rx_no']}',
      theme: await _themeData(),
    );
    final logo = await logoMark();

    pw.Widget cellText(String s, {bool bold = false}) => pw.Text(
      s.isEmpty ? '—' : s,
      textAlign: pw.TextAlign.center,
      style: _t(9, bold: bold),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(18),
        build: (ctx) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null)
                pw.ClipRRect(
                  horizontalRadius: 7,
                  verticalRadius: 7,
                  child: pw.Image(
                    logo,
                    width: 32,
                    height: 32,
                    fit: pw.BoxFit.contain,
                  ),
                )
              else
                pw.Container(
                  width: 30,
                  height: 30,
                  decoration: pw.BoxDecoration(
                    color: _ink,
                    borderRadius: pw.BorderRadius.circular(7),
                  ),
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'A',
                    style: _t(18, bold: true, color: PdfColors.white),
                  ),
                ),
              pw.SizedBox(width: 9),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(v(rx['shop_name']), style: _t(12, bold: true)),
                    if (v(rx['shop_address']).trim().isNotEmpty)
                      pw.Text(
                        v(rx['shop_address']),
                        style: _t(7, color: _muted),
                      ),
                    pw.Text(
                      [
                        if (v(rx['shop_phone']).trim().isNotEmpty)
                          'Ph ${v(rx['shop_phone'])}',
                        if (v(rx['shop_gstin']).trim().isNotEmpty)
                          'GSTIN ${v(rx['shop_gstin'])}',
                      ].join('  ·  '),
                      style: _t(7, color: _muted),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'EYE TEST / Rx',
                    style: _t(8, bold: true, color: _accent),
                  ),
                  pw.Text(v(rx['rx_no']), style: _t(9, bold: true)),
                  pw.Text(
                    Money.dateShort(v(rx['rx_date'])),
                    style: _t(7.5, color: _muted),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Container(height: 1.4, color: _ink),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PATIENT',
                      style: _t(6.5, bold: true, color: _muted),
                    ),
                    pw.Text(
                      v(rx['customer_name']).isEmpty
                          ? 'Walk-in'
                          : v(rx['customer_name']),
                      style: _t(9.5, bold: true),
                    ),
                    pw.Text(
                      'Mobile ${v(rx['customer_phone'])}',
                      style: _t(7.5, color: _muted),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'TESTED BY',
                    style: _t(6.5, bold: true, color: _muted),
                  ),
                  pw.Text(
                    v(rx['doctor']).isEmpty ? 'Optometrist' : v(rx['doctor']),
                    style: _t(8.5, bold: true),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _band,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Vision without glass',
                        style: _t(7, color: _muted),
                      ),
                      pw.Text(
                        'R ${v(rx['unaided_r']).isEmpty ? '____' : v(rx['unaided_r'])}   L ${v(rx['unaided_l']).isEmpty ? '____' : v(rx['unaided_l'])}',
                        style: _t(7.5, bold: true),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: pw.BoxDecoration(
              color: _band,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Vision with glass', style: _t(7, color: _muted)),
                pw.Text(
                  'R ${v(rx['glass_r']).isEmpty ? '____' : v(rx['glass_r'])}   L ${v(rx['glass_l']).isEmpty ? '____' : v(rx['glass_l'])}',
                  style: _t(7.5, bold: true),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: _ink, width: .7),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FlexColumnWidth(1.4),
              2: const pw.FlexColumnWidth(1.4),
              3: const pw.FlexColumnWidth(1.4),
              4: const pw.FlexColumnWidth(1.4),
              5: const pw.FlexColumnWidth(1.4),
              6: const pw.FlexColumnWidth(1.4),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _band),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('PARTICULARS', style: _t(6.5, bold: true)),
                  ),
                  for (final h in [
                    'RE Sph',
                    'Cyl',
                    'Axis',
                    'LE Sph',
                    'Cyl',
                    'Axis',
                  ])
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        h,
                        textAlign: pw.TextAlign.center,
                        style: _t(6.5, bold: true),
                      ),
                    ),
                ],
              ),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('Distance', style: _t(8, bold: true)),
                  ),
                  for (final k in [
                    'r_sph',
                    'r_cyl',
                    'r_axis',
                    'l_sph',
                    'l_cyl',
                    'l_axis',
                  ])
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: cellText(v(rx[k]), bold: true),
                    ),
                ],
              ),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text('Near / add', style: _t(8, bold: true)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      v(rx['near_r']),
                      textAlign: pw.TextAlign.center,
                      style: _t(8, bold: true),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(''),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(''),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      v(rx['near_l']),
                      textAlign: pw.TextAlign.center,
                      style: _t(8, bold: true),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(''),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(''),
                  ),
                ],
              ),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      'Pupillary distance (PD)',
                      style: _t(8, bold: true),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(v(rx['pd']), style: _t(9, bold: true)),
                  ),
                  for (var i = 0; i < 5; i++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(''),
                    ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _ink, width: .7),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('TYPE OF LENS', style: _t(7, bold: true)),
                pw.SizedBox(height: 4),
                pw.Wrap(
                  spacing: 12,
                  runSpacing: 3,
                  children: [
                    for (final l in EyeTest.lensOptions)
                      pw.Text(
                        '${lensChosen.contains(l.toLowerCase().split(' ').first) ? '[x]' : '[  ]'} $l',
                        style: _t(
                          7.5,
                          bold: lensChosen.contains(
                            l.toLowerCase().split(' ').first,
                          ),
                        ),
                      ),
                  ],
                ),
                if (v(rx['lens_types']).isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 5),
                    child: pw.Text(
                      'Prescribed: ${v(rx['lens_types'])}',
                      style: _t(7, color: _muted),
                    ),
                  ),
              ],
            ),
          ),
          if (v(rx['notes']).isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 8),
              child: pw.Text('Notes: ${v(rx['notes'])}', style: _t(7.5)),
            ),
          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Keep this slip — quote ${v(rx['rx_no'])} at any branch to reorder.',
                style: _t(6.5, color: _muted),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(width: 90, height: .7, color: _line),
                  pw.SizedBox(height: 2),
                  pw.Text('For The Ainak', style: _t(6.5, color: _muted)),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    final dir = await _dir();
    final f = File('${dir.path}/EyeTest_${_safe(v(rx['rx_no']))}.pdf');
    await f.writeAsBytes(await doc.save());
    return f.path;
  }

  // -------------------------------------------------------------- reports
  static Future<String> _report(
    String name,
    String title,
    String subtitle,
    List<String> headers,
    List<List<String>> rows, {
    List<double>? widths,
    String? footerNote,
  }) async {
    final doc = pw.Document(title: title, theme: await _themeData());
    final wideLogo = await logoWide();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                if (wideLogo != null)
                  pw.Image(wideLogo, height: 26, fit: pw.BoxFit.contain)
                else
                  pw.Text('THE AINAK', style: _t(15, bold: true)),
                pw.Text(subtitle, style: _t(8, color: _muted)),
              ],
            ),
            pw.Text(title, style: _t(10, bold: true, color: _accent)),
            pw.SizedBox(height: 6),
            pw.Container(height: 1.2, color: _ink),
            pw.SizedBox(height: 6),
          ],
        ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              footerNote ??
                  'The Ainak · Optical Retail ERP · generated on device',
              style: _t(7, color: _muted),
            ),
            pw.Text(
              '${ctx.pageNumber}/${ctx.pagesCount}',
              style: _t(7, color: _muted),
            ),
          ],
        ),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: _t(8, bold: true, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: _ink),
            cellStyle: _t(8),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              for (var i = 1; i < headers.length; i++)
                i: pw.Alignment.centerRight,
            },
            columnWidths: widths == null
                ? null
                : {
                    for (var i = 0; i < widths.length; i++)
                      i: pw.FixedColumnWidth(widths[i]),
                  },
            oddRowDecoration: const pw.BoxDecoration(color: _band),
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _line, width: .4),
            ),
          ),
        ],
      ),
    );
    final dir = await _dir();
    final f = File('${dir.path}/${_safe(name)}.pdf');
    await f.writeAsBytes(await doc.save());
    return f.path;
  }

  static Future<String> stockReport(
    List<Map<String, dynamic>> rows,
    String heading,
  ) {
    final totals = rows.fold<double>(
      0,
      (a, r) => a + (r['value'] as num).toDouble(),
    );
    return _report(
      'Stock_${DateTime.now().toIso8601String().substring(0, 10)}',
      'STOCK STATEMENT — $heading',
      'As on ${Money.dateShort(DateTime.now().toIso8601String().substring(0, 10))}',
      ['Item', 'SKU', 'Qty', 'Cost', 'Value'],
      [
        for (final r in rows)
          [
            '${r['name']}',
            '${r['sku']}',
            '${r['qty']}',
            Money.inr((r['cost_price'] as num), decimals: false),
            Money.inr((r['value'] as num)),
          ],
        ['TOTAL', '', '', '${rows.length} items', Money.inr(totals)],
      ],
      widths: [230, 70, 45, 70, 80],
    );
  }

  static Future<String> paymentsReport(
    List<Map<String, dynamic>> rows,
    String heading,
  ) {
    final total = rows.fold<double>(
      0,
      (a, r) => a + (r['amount'] as num).toDouble(),
    );
    return _report(
      'Payments_${DateTime.now().toIso8601String().substring(0, 10)}',
      'PAYMENT LEDGER — $heading',
      'The Ainak',
      ['Date', 'Party', 'Type', 'Mode', 'Amount'],
      [
        for (final r in rows)
          [
            Money.dateShort('${r['pay_date']}'),
            '${r['party_name']}',
            '${r['type']}',
            '${r['mode']}',
            Money.inr((r['amount'] as num)),
          ],
        ['', '', '', 'TOTAL', Money.inr(total)],
      ],
      widths: [70, 190, 70, 70, 90],
    );
  }

  static Future<String> gstReport(Map<String, dynamic> g) {
    final byRate = (g['by_rate'] as List).cast<Map<String, dynamic>>();
    final totals = g['totals'] as Map<String, dynamic>;
    return _report(
      'GST_${g['month']}',
      'GST SUMMARY (GSTR-1 basis) — ${g['month']}${g['scope'] == null ? '' : ' · ${g['scope']}'}',
      '${totals['bills']} bills · ${Money.inr((totals['total'] as num))}',
      ['GST rate', 'Taxable value', 'GST collected', 'Total'],
      [
        for (final r in byRate)
          [
            '${(r['gst_pct'] as num).toStringAsFixed(0)}%',
            Money.inr((r['taxable'] as num)),
            Money.inr((r['tax'] as num)),
            Money.inr((r['taxable'] as num) + (r['tax'] as num)),
          ],
        [
          'TOTAL',
          Money.inr((totals['total'] as num) - (totals['gst'] as num)),
          Money.inr((totals['gst'] as num)),
          Money.inr((totals['total'] as num)),
        ],
      ],
      widths: [90, 130, 130, 130],
      footerNote:
          'The Ainak · GST summary for ${g['month']} · generated on device',
    );
  }

  static Future<String> salesReport(
    List<Map<String, dynamic>> rows,
    String heading,
  ) {
    final total = rows.fold<double>(
      0,
      (a, r) => a + (r['total'] as num).toDouble(),
    );
    return _report(
      'Sales_${DateTime.now().toIso8601String().substring(0, 10)}',
      'SALES REGISTER — $heading',
      '${rows.length} bills',
      ['Date', 'Invoice', 'Shop', 'Customer', 'Status', 'Total', 'Balance'],
      [
        for (final r in rows)
          [
            Money.dateShort('${r['sale_date']}'),
            '${r['invoice_no']}',
            '${r['shop_code']}',
            (r['customer_name'] ?? '').toString().isEmpty
                ? 'Walk-in'
                : '${r['customer_name']}',
            '${r['status']}',
            Money.inr((r['total'] as num)),
            Money.inr((r['balance'] as num)),
          ],
        ['', '', '', '', 'TOTAL', Money.inr(total), ''],
      ],
      widths: [58, 92, 40, 110, 50, 75, 75],
    );
  }

  // --------------------------------------------------- desktop file handling
  /// Where PDFs and backups are written. On Android the app's documents
  /// folder; on a Windows/Linux/macOS laptop the user's own folder
  /// (Desktop if it exists, otherwise the documents folder) so the counter
  /// staff can find the files without hunting inside AppData.
  static Future<Directory> outputFolder() async {
    if (Db.isDesktop) {
      final home =
          Platform.environment['USERPROFILE'] ??
          Platform.environment['HOME'] ??
          '.';
      final candidates = <String>[
        p.join(home, 'Desktop'),
        (await getApplicationDocumentsDirectory()).path,
      ];
      for (final c in candidates) {
        if (Directory(c).existsSync()) {
          final d = Directory(p.join(c, 'The Ainak'));
          if (!d.existsSync()) d.createSync(recursive: true);
          return d;
        }
      }
    }
    return getApplicationDocumentsDirectory();
  }

  /// Makes a file unique-ish for the destination folder and copies it there.
  static Future<String> saveCopy(String path, {String? name}) async {
    final target = await outputFolder();
    final fname = name ?? p.basename(path);
    var dest = p.join(target.path, fname);
    var n = 1;
    while (File(dest).existsSync() && !p.equals(dest, path)) {
      final base = p.basenameWithoutExtension(fname);
      final ext = p.extension(fname);
      dest = p.join(target.path, '$base ($n)$ext');
      n++;
    }
    if (!p.equals(dest, path)) File(path).copySync(dest);
    return dest;
  }

  /// Opens the folder that holds the saved PDFs (Windows Explorer / Linux).
  static Future<void> openOutputFolder() async {
    try {
      final d = await outputFolder();
      if (Platform.isWindows) {
        await Process.run('explorer', [d.path]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [d.path]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [d.path]);
      }
    } catch (_) {
      // Nothing to open — the path is shown to the user anyway.
    }
  }

  // --------------------------------------------------------------- sharing
  /// Hands a generated PDF to the user.
  /// Android: the system share sheet (WhatsApp, Drive, Gmail…).
  /// Windows/laptop: a copy is placed in "The Ainak" on the Desktop (or in
  /// Documents) and its folder opens, ready to print or attach.
  static Future<String> share(String path, {String? text}) async {
    if (Db.isDesktop) return saveCopy(path);
    try {
      await Share.shareXFiles(
        [XFile(path, mimeType: 'application/pdf')],
        text: text ?? 'The Ainak — document',
        subject: 'The Ainak',
      );
      return path;
    } catch (_) {
      return saveCopy(path);
    }
  }

  /// Print, or "Save as PDF" through the system dialog.
  static Future<String> printFile(String path) async {
    if (Db.isDesktop) return saveCopy(path);
    try {
      await Printing.layoutPdf(onLayout: (_) async => File(path).readAsBytes());
    } catch (_) {
      return saveCopy(path);
    }
    return path;
  }

  /// The "Share / save PDF" button. On a laptop that means: the file is ready.
  static Future<String> preview(String path, String name) async {
    if (Db.isDesktop) return saveCopy(path, name: p.basename(path));
    return printFile(path);
  }
}
