import 'package:flutter/material.dart';

/// The Ainak design system (matches the v2.0 web console: near-black canvas,
/// amber brand colour, cyan accents).
class AinakColors {
  static const bg = Color(0xFF0B0B14);
  static const surface = Color(0xFF14141F);
  static const surfaceAlt = Color(0xFF1B1B2A);
  static const line = Color(0xFF2A2A3C);
  static const brand = Color(0xFFF5B301); // amber
  static const brandDark = Color(0xFFB98500);
  static const cyan = Color(0xFF37E0C8);
  static const green = Color(0xFF3DD68C);
  static const red = Color(0xFFFF6B6B);
  static const text = Color(0xFFF2F3F7);
  static const muted = Color(0xFF9AA0B4);
}

ThemeData ainakTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AinakColors.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: AinakColors.brand,
      secondary: AinakColors.cyan,
      surface: AinakColors.surface,
      error: AinakColors.red,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AinakColors.bg,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AinakColors.text,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      iconTheme: IconThemeData(color: AinakColors.text),
    ),
    cardTheme: CardThemeData(
      color: AinakColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AinakColors.line),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AinakColors.surfaceAlt,
      labelStyle: const TextStyle(color: AinakColors.muted),
      hintStyle: const TextStyle(color: AinakColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AinakColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AinakColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AinakColors.brand, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AinakColors.brand,
        foregroundColor: const Color(0xFF101018),
        minimumSize: const Size(0, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AinakColors.text,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AinakColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AinakColors.line, thickness: 1, space: 1),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AinakColors.surface,
      indicatorColor: Color(0x33F5B301),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11, color: AinakColors.muted)),
    ),
    snackBarTheme: const SnackBarThemeData(backgroundColor: AinakColors.surfaceAlt, behavior: SnackBarBehavior.floating),
  );
}

/// ₹ formatting the way the shop writes it: ₹1,23,456.78 (Indian grouping).
String inr(num v, {bool decimals = true}) {
  final neg = v < 0;
  v = v.abs();
  final s = decimals ? v.toStringAsFixed(2) : v.round().toString();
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

String dateShort(String iso) {
  if (iso.length < 10) return iso;
  return '${iso.substring(8, 10)}-${iso.substring(5, 7)}-${iso.substring(0, 4)}';
}
