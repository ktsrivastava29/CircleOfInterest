import 'package:circle_of_interest/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app_repository.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(CircleOfInterestApp(repository: FakeAppRepository()));
  await _settle(tester);
}

Future<void> _logIn(WidgetTester tester, {String password = 'password123'}) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'demo@circle.app');
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
  await _settle(tester);
}

void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('login then discover renders without overflow at $size', (tester) async {
      await _pumpApp(tester, size);
      expect(find.text('Log in'), findsWidgets);

      await _logIn(tester);

      expect(find.text('Sunday Mystery Book Club'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('wrong password shows error', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    await _logIn(tester, password: 'nope123');
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('join a private event with an invite code from Discover', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    await _logIn(tester);

    await tester.tap(find.text('Have an invite code?'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField).last, 'secret42');
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text("You're in! See you there."), findsOneWidget);
  });
}
