// First launch on a device that has no logins yet (the shop's own owner signup).
// This runs against an EMPTY database, so it lives in its own file: the other
// suites start from the build's shipped logins.
// Run with:  flutter test test/first_owner_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_ainak/data/db.dart';
import 'package:the_ainak/data/models.dart';
import 'package:the_ainak/data/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    Db.initPlatform();
    Db.folderOverride =
        Directory.systemTemp.createTempSync('ainak_first_owner').path;
  });

  test('an empty phone can create its owner login once', () async {
    expect(await Repo.hasUsers(), isFalse);
    expect(Db.isDesktop, isTrue, reason: 'tests run on the host, not a phone');
    await Repo.createFirstOwner(
      name: 'Desk Owner',
      email: 'desk@theainak.in',
      password: 'deskpass1',
    );
    expect(await Repo.hasUsers(), isTrue);
    final u = await Repo.login('desk@theainak.in', 'deskpass1');
    expect(u, isNotNull);
    expect(Session.role, 'owner');
    // a second signup on the same phone must be refused
    await expectLater(
      Repo.createFirstOwner(
          name: 'Second', email: 'second@theainak.in', password: 'another1'),
      throwsA(isA<Exception>()),
    );
  });
}
