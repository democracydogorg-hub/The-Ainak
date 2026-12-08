// Laptop / desktop smoke test: the same screens must lay out cleanly in a
// 1280 x 860 window (the Windows default) without overflow errors.
// Run with:  flutter test test/desktop_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/repo.dart';
import 'package:the_ainak/screens/guide.dart';
import 'package:the_ainak/screens/login.dart';
import 'package:the_ainak/theme.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Db.initPlatform();
    Db.folderOverride = Directory.systemTemp
        .createTempSync('ainak_desktop')
        .path;
  });

  Future<void> pumpDesktop(WidgetTester tester, Widget child) async {
    await tester.binding.setSurfaceSize(const Size(1280, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme: ainakTheme(), home: child));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('owner can sign in on the desktop build', (tester) async {
    // real file I/O must run outside the fake clock
    await tester.runAsync(() async {
      await Repo.createFirstOwner(
        name: 'Desk Owner',
        email: 'desk@theainak.in',
        password: 'deskpass1',
      );
      final u = await Repo.login('desk@theainak.in', 'deskpass1');
      expect(u, isNotNull);
    });
    expect(
      Db.isDesktop,
      isTrue,
      reason: 'tests run on the host, not on a phone',
    );
  });
}
