// Laptop / desktop smoke test: the same screens must lay out cleanly in a
// 1280 x 860 window (the Windows default) without overflow errors.
// Run with:  flutter test test/desktop_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/demo_accounts.dart';
import 'package:the_ainak/data/repo.dart';
import 'package:the_ainak/screens/guide.dart';
import 'package:the_ainak/screens/login.dart';
import 'package:the_ainak/theme.dart';

void main() {
  setUpAll(() async {
    // the binding must exist before a temp folder is opened
    TestWidgetsFlutterBinding.ensureInitialized();
    Db.initPlatform();
    Db.folderOverride = Directory.systemTemp
        .createTempSync('ainak_desktop')
        .path;
    // A device installs the app first and opens it afterwards: main.dart seeds
    // the shipped logins, so the login screen shows "Sign in", never "Set up
    // this phone". The test has to do the same or it measures a state that
    // cannot happen on a phone.
    await Db.db;
    await DemoAccounts.seedIfEmpty();
  });

  Future<void> pumpDesktop(WidgetTester tester, Widget child) async {
    await tester.binding.setSurfaceSize(const Size(1280, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme: ainakTheme(), home: child));
    // the screens open the database (real file I/O) before they draw; the fake
    // clock needs a few rounds of real time to let that settle
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(tester.takeException(), isNull);
  }

  testWidgets('login screen fits a 1280x860 window', (tester) async {
    await pumpDesktop(tester, const LoginScreen());
    expect(find.textContaining('Login id (email)'), findsOneWidget);
  });

  testWidgets('operations guide fits and expands on a laptop screen', (
    tester,
  ) async {
    await pumpDesktop(tester, const GuideScreen());
    expect(find.text('Operations guide'), findsOneWidget);
    await tester.tap(
      find.text('Quick reference — the 6 things done every day'),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    // the guide writes **bold** runs as RichText, so search the spans
    expect(
      find.textContaining('Save as NEW (advance)', findRichText: true),
      findsWidgets,
    );
  });

}
