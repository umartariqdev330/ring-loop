import 'package:auto_redial/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_call_service.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AutoRedialApp(callService: FakeCallService()));
    await tester.pumpAndSettle();
  }

  testWidgets('first launch shows the introduction', (tester) async {
    await pumpApp(tester, {});
    expect(find.text('Get through, automatically'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your phone'), findsOneWidget);

    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();
    expect(find.text('START AUTO-REDIAL'), findsOneWidget);
  });

  testWidgets('tabs show dialer, activity and settings', (tester) async {
    await pumpApp(tester, {'onboarding_done': true});

    expect(find.text('TARGET NUMBER'), findsOneWidget);
    expect(find.text('CALLING RHYTHM'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('No sessions yet'), findsOneWidget);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('RETRY SETTINGS'), findsOneWidget);
    expect(find.text('Default Phone app'), findsOneWidget);
  });

  testWidgets('start is enabled only for a valid number', (tester) async {
    await pumpApp(tester, {'onboarding_done': true});
    FilledButton startButton() => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('START AUTO-REDIAL'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
    );

    expect(startButton().onPressed, isNull);
    await tester.enterText(find.byType(TextField), '03001234567');
    await tester.pump();
    expect(startButton().onPressed, isNotNull);
  });

  testWidgets('dialpad and presets work end-to-end into live session', (
    tester,
  ) async {
    final service = FakeCallService();
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AutoRedialApp(callService: service));
    await tester.pumpAndSettle();

    // Tap preset "Fast Retry"
    await tester.tap(find.text('Fast Retry'));
    await tester.pump();

    // Enter number and start
    await tester.enterText(find.byType(TextField), '03001234567');
    await tester.pump();
    await tester.tap(find.text('START AUTO-REDIAL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Live Session'), findsOneWidget);
    expect(find.text('STOP SESSION'), findsOneWidget);

    await tester.tap(find.text('STOP SESSION'));
    await tester.pumpAndSettle();
    expect(find.text('Session Summary'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });
}
