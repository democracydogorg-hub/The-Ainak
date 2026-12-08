/// Small plain models + the on-device auth/roles logic.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class Auth2 {
  static final Random _r = Random.secure();

  static String newSalt() {
    final b = List<int>.generate(16, (_) => _r.nextInt(256));
    return base64Url.encode(b);
  }

  /// Same shape as the server build: sha256(salt + password), hex.
  static String hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt$password')).toString();
}

/// The signed-in user (kept in memory + nothing else — the app asks for the
/// password every time it is opened, like a till should).
class Session {
  static int? userId;
  static String name = '';
  static String email = '';
  static String role = 'billing'; // owner | manager | billing | accountant
  static int? shopId;
  static int? activeShopId;

  static bool get isLoggedIn => userId != null;
  static bool get isOwner => role == 'owner';
  static bool get isAccountant => role == 'accountant';

  /// Head-office staff (the `ho@` login) sit in the HO shop as a manager.
  /// They run the godown, so they get the owner's day-to-day rights there
  /// (suppliers, purchases, stock view) but not the owner-only ones
  /// (passwords, wiping data, opening branches).
  static bool get isHoStaff => !isOwner && role == 'manager' && isHqShop;

  /// Owner or Head Office: the two logins that run the whole chain.
  static bool get managesChain => isOwner || isHoStaff;

  /// Services / custom lines: the owner, HO and branch managers may bill work
  /// with no stock (eye test, repair, fitting). Not the accountant.
  static bool canSellService() => role != 'accountant';

  static bool canSell() => role != 'accountant' && !isHqShop;
  static bool canPurchase() => managesChain; // HO + owner buy; branches never
  static bool canTransfer() => role == 'owner' || role == 'manager';
  static bool canAddBranch() => isOwner;
  static bool canSeeReports() => true;
  static bool canBackup() => isOwner || isAccountant || isHoStaff;
  static bool canEditProducts() => isOwner || role == 'manager';
  static bool canManageSuppliers() => managesChain;
  static bool canSeeAllShopsAllowed() => isOwner || isAccountant || isHoStaff;

  /// True when the working shop is the Head Office (HO does not sell).
  static bool isHqShop = false;

  static void clear() {
    userId = null;
    name = '';
    email = '';
    role = 'billing';
    shopId = null;
    activeShopId = null;
    isHqShop = false;
  }
}

class Shop {
  final int id;
  final String name, code, location, address, phone, gstin, upiId, managerName, timings, footerNote;
  final bool isHq;
  Shop(Map<String, dynamic> m)
      : id = m['id'] as int,
        name = m['name'] as String,
        code = (m['code'] ?? '') as String,
        location = (m['location'] ?? '') as String,
        address = (m['address'] ?? '') as String,
        phone = (m['phone'] ?? '') as String,
        gstin = (m['gstin'] ?? '') as String,
        upiId = (m['upi_id'] ?? '') as String,
        managerName = (m['manager_name'] ?? '') as String,
        timings = (m['timings'] ?? '') as String,
        footerNote = (m['footer_note'] ?? '') as String,
        isHq = (m['is_hq'] ?? 0) == 1;
  String get shortName => name.replaceFirst('The Ainak — ', '');
}

class Product {
  final int id;
  final String sku, name, category, brand;
  final double costPrice, salePrice, gstPct;
  final int lowStock;
  Product(Map<String, dynamic> m)
      : id = m['id'] as int,
        sku = m['sku'] as String,
        name = m['name'] as String,
        category = (m['category'] ?? '') as String,
        brand = (m['brand'] ?? '') as String,
        costPrice = ((m['cost_price'] ?? 0) as num).toDouble(),
        salePrice = ((m['sale_price'] ?? 0) as num).toDouble(),
        gstPct = ((m['gst_pct'] ?? 0) as num).toDouble(),
        lowStock = (m['low_stock'] ?? 0) as int;
}

class Supplier {
  final int id;
  final String name, contactPerson, phone, email, gstin, address, notes;
  final bool active;
  Supplier(Map<String, dynamic> m)
      : id = m['id'] as int,
        name = (m['name'] ?? '') as String,
        contactPerson = (m['contact_person'] ?? '') as String,
        phone = (m['phone'] ?? '') as String,
        email = (m['email'] ?? '') as String,
        gstin = (m['gstin'] ?? '') as String,
        address = (m['address'] ?? '') as String,
        notes = (m['notes'] ?? '') as String,
        active = (m['active'] ?? 1) == 1;
}

/// Eye-test / prescription captured at the counter (the Rx slip of the earlier
/// version, now saved on the phone with the bill).
class EyeTest {
  String doctor = '';
  String unaidedR = '', unaidedL = '';
  String glassR = '', glassL = '';
  String rSph = '', rCyl = '', rAxis = '';
  String lSph = '', lCyl = '', lAxis = '';
  String nearR = '', nearL = '';
  String pd = '';
  final Set<String> lensTypes = <String>{};
  String notes = '';

  static const lensOptions = <String>[
    'Glass',
    'Plastic (CR-39)',
    'Polycarbonate',
    'Photochromatic',
    'Bi-focal',
    'Progressive',
    'High Index',
    'Anti-reflection coating',
    'Contact Lenses',
  ];

  bool get isEmpty =>
      [doctor, unaidedR, unaidedL, glassR, glassL, rSph, rCyl, rAxis, lSph, lCyl,
        lAxis, nearR, nearL, pd, notes].every((v) => v.trim().isEmpty) &&
      lensTypes.isEmpty;

  String get lensCsv => lensTypes.join(', ');

  /// Compact one-liner for lists: "R -1.75/-0.50 x 90 · L -0.60".
  String get summary {
    String eye(String sph, String cyl, String axis) {
      final s = sph.trim(), c = cyl.trim(), a = axis.trim();
      if (s.isEmpty && c.isEmpty) return '—';
      final buf = StringBuffer(s.isEmpty ? '0.00' : s);
      if (c.isNotEmpty) buf.write('/$c');
      if (a.isNotEmpty) buf.write(' x $a');
      return buf.toString();
    }

    return 'R ${eye(rSph, rCyl, rAxis)} · L ${eye(lSph, lCyl, lAxis)}';
  }
}

class CartLine {
  final Product product;
  int qty;
  double rate;
  double gstPct;

  /// A service line (eye test, fitting, repair, delivery, lens edging…) has no
  /// stock row and never touches inventory — the shop can bill work it does
  /// not hold as goods.
  final bool isService;

  /// Free-text item typed at the counter ("Zeiss lens 1.67 pair"). Only used
  /// when the line is not tied to a catalogue product.
  final String customName;

  CartLine(this.product, {this.qty = 1})
      : rate = product.salePrice,
        gstPct = product.gstPct,
        isService = product.category == kServiceCategory,
        customName = '';

  /// A line that exists only on this bill: a service, a repair, a special
  /// order, or any item not (yet) in the catalogue. Stock is not checked and
  /// not reduced for it.
  CartLine.custom({
    required String name,
    this.qty = 1,
    required this.rate,
    this.gstPct = 0,
    this.isService = false,
  })  : customName = name.trim(),
        product = Product({
          'id': 0,
          'sku': '',
          'name': name.trim(),
          'category': isService ? kServiceCategory : 'Custom',
          'sale_price': rate,
          'gst_pct': gstPct,
        });

  /// What prints on the bill and in the reports.
  String get name => customName.isEmpty ? product.name : customName;

  /// True when this line draws down stock (i.e. it is a catalogue item).
  bool get hasStock => product.id > 0 && !isService;

  double get base => qty * rate;
  double get tax => base * gstPct / 100;
  double get total => base + tax;
}

/// Category used for labour / service lines: eye tests, repairs, fitting, delivery.
const String kServiceCategory = 'Services';

/// How the bill is taxed.
enum GstMode {
  /// Every line uses the item's own GST rate (or one bracket picked for all).
  gst,

  /// No GST at all — a plain cash memo / kaccha bill.
  none,
}

class Money {
  /// ₹1,23,456.78 — Indian grouping, the way the shop writes it.
  static String inr(num v, {bool decimals = true}) {
    final neg = v < 0;
    final a = v.abs();
    final s = decimals ? a.toStringAsFixed(2) : a.round().toString();
    final parts = s.split('.');
    var intPart = parts[0];
    String grouped;
    if (intPart.length <= 3) {
      grouped = intPart;
    } else {
      final last3 = intPart.substring(intPart.length - 3);
      var rest = intPart.substring(0, intPart.length - 3);
      final chunks = <String>[];
      while (rest.length > 2) {
        chunks.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) chunks.insert(0, rest);
      grouped = '${chunks.join(',')},$last3';
    }
    final out = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
    return '${neg ? '-' : ''}₹$out';
  }

  static String dateShort(String iso) =>
      iso.length < 10 ? iso : '${iso.substring(8, 10)}-${iso.substring(5, 7)}-${iso.substring(0, 4)}';

  /// Amount in words, as printed on Indian invoices.
  static String inWords(double amount) {
    final n = amount.round();
    if (n == 0) return 'Rupees Zero Only';
    const ones = ['', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten',
      'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen'];
    const tens = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'];
    String two(int x) => x < 20 ? ones[x] : '${tens[x ~/ 10]}${x % 10 > 0 ? ' ${ones[x % 10]}' : ''}';
    String three(int x) =>
        x >= 100 ? '${ones[x ~/ 100]} Hundred${x % 100 > 0 ? ' ${two(x % 100)}' : ''}' : two(x);
    final parts = <String>[];
    final crore = n ~/ 10000000;
    final lakh = (n ~/ 100000) % 100;
    final thousand = (n ~/ 1000) % 100;
    final rest = n % 1000;
    if (crore > 0) parts.add('${three(crore)} Crore');
    if (lakh > 0) parts.add('${two(lakh)} Lakh');
    if (thousand > 0) parts.add('${two(thousand)} Thousand');
    if (rest > 0) parts.add(three(rest));
    final paise = ((amount - n) * 100).round();
    final w = parts.join(' ');
    return paise > 0
        ? 'Rupees $w and ${two(paise)} Paise Only'
        : 'Rupees $w Only';
  }
}
