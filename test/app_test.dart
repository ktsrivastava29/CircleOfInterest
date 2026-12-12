import 'dart:io';

import 'package:circle_of_interest/data/db/app_database.dart';
import 'package:circle_of_interest/data/repositories/app_repository.dart';
import 'package:circle_of_interest/data/repositories/local_app_repository.dart';
import 'package:circle_of_interest/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

late Directory _tmp;

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = await tester.runAsync(() async =>
      LocalAppRepository(await AppDatabase.open(overridePath: p.join(_tmp.path, 'test.db'))))
      as AppRepository;
  await tester.pumpWidget(CircleOfInterestApp(repository: repo));
  await _settle(tester);
}

Future<void> _logIn(WidgetTester tester, {String password = 'password123'}) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'demo@circle.app');
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
  await _settle(tester);
}

void main() {
  setUp(() {
    _tmp = Directory.systemTemp.createTempSync('coi_test_');
  });

  tearDown(() {
    try {
      _tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // SQLite may still hold the file on Windows; the temp dir is harmless.
    }
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('login then discover renders without overflow at $size', (tester) async {
      await _pumpApp(tester, size);
      expect(find.text('Log in'), findsWidgets);

      await _logIn(tester);

      expect(find.text('Sunday Mystery Book Club'), findsOneWidget);
      expect(find.text('Going'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('wrong password shows error', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    await _logIn(tester, password: 'nope123');
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('open event detail and RSVP toggles', (tester) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _logIn(tester);

    await tester.tap(find.text('Watercolour for Beginners').first);
    await _settle(tester);
    expect(find.text('Count me in'), findsOneWidget);

    await tester.tap(find.text('Count me in'));
    await _settle(tester);
    expect(find.text("You're going · Leave"), findsOneWidget);
  });
}

/// Spinners never settle, and sqflite uses real async IO, so pump in steps
/// while letting real time pass instead of using pumpAndSettle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
