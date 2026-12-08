import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/demo_accounts.dart';
import 'package:the_ainak/screens/login.dart';
import 'package:the_ainak/theme.dart';

void main() {
  setUpAll(() {
    // the widget test runs on the host (no Android/iOS plugins): use the
    // desktop SQLite backend and a throwaway folder
    Db.initPlatform();
  });

  test('Indian rupee grouping', () {
    expect(inr(1499), '₹1,499.00');
    expect(inr(167888.5, decimals: false), '₹1,67,889');
    expect(inr(0), '₹0.00');
    expect(inr(-250.5), '-₹250.50');
  });

  testWidgets('login screen asks for id + password and lists the build logins', (
    tester,
  ) async {
    Db.folderOverride = Directory.systemTemp
        .createTempSync('ainak_widget')
        .path;
    // what main() does on a real device before the login screen appears
    await tester.runAsync(() async {
      await Db.db;
      await DemoAccounts.seedIfEmpty();
      await DemoAccounts.isDemoDevice();
    });
    await tester.pumpWidget(
      MaterialApp(theme: ainakTheme(), home: const LoginScreen()),
    );
    // the first-run check opens the database (real I/O), so give it real time
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    // the login check resolves a moment later; let the next frame see it
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    // the login screen animates the logo forever, so pump fixed frames
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.text('Login id (email)'), findsOneWidget);
    expect(find.textContaining('assword'), findsWidgets);
    expect(find.text('All data is stored on this phone'), findsOneWidget);
    // a fresh install has logins, so it never shows the owner signup
    expect(find.text('Set up this phone'), findsNothing);
    // the shipped logins are listed, so the shop can actually get in
    expect(find.text('Logins for this build'), findsOneWidget);
    expect(find.text('owner@theainak.in'), findsOneWidget);
    expect(find.text('nar@theainak.in'), findsOneWidget);
    expect(find.text(DemoAccounts.password), findsOneWidget);
    // tapping an entry fills the form rather than signing in silently
    await tester.tap(find.text('sig@theainak.in'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(DemoAccounts.password), findsOneWidget);
  });
}
