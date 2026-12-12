import 'package:circle_of_interest/data/repositories/in_memory_app_repository.dart';
import 'package:circle_of_interest/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(CircleOfInterestApp(
    repository: InMemoryAppRepository(latency: Duration.zero),
  ));
  await tester.pumpAndSettle();
}

Future<void> _logIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'demo@circle.app');
  await tester.enterText(find.byType(TextFormField).at(1), 'password123');
  await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('login then discover renders without overflow at $size',
        (tester) async {
      await _pumpApp(tester, size);
      expect(find.text('Log in'), findsWidgets);

      await _logIn(tester);

      expect(find.text('Sunday Mystery Book Club'), findsOneWidget);
      expect(find.text('Public'), findsWidgets);
    });
  }

  testWidgets('wrong password shows error', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    await tester.enterText(find.byType(TextFormField).at(0), 'demo@circle.app');
    await tester.enterText(find.byType(TextFormField).at(1), 'nope123');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('open event detail and RSVP toggles', (tester) async {
    await _pumpApp(tester, const Size(1280, 800));
    await _logIn(tester);

    await tester.tap(find.text('Watercolour for Beginners'));
    await tester.pumpAndSettle();
    expect(find.text("I'm in"), findsOneWidget);

    await tester.tap(find.text("I'm in"));
    await tester.pumpAndSettle();
    expect(find.text("You're going · Leave"), findsOneWidget);
  });
}
