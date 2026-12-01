import 'package:auto_redial/core/models/auto_redial_state.dart';
import 'package:auto_redial/core/models/call_attempt.dart';
import 'package:auto_redial/core/models/call_state.dart';
import 'package:auto_redial/core/models/retry_policy.dart';
import 'package:auto_redial/core/models/session_record.dart';
import 'package:auto_redial/core/services/history_service.dart';
import 'package:auto_redial/core/utils/phone_number_utils.dart';
import 'package:auto_redial/features/activity/controllers/history_controller.dart';
import 'package:auto_redial/features/session/controllers/auto_redial_controller.dart';
import 'package:auto_redial/features/session/controllers/session_recorder.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_call_service.dart';

SessionRecord session(SessionOutcome outcome, {int calls = 2, String? number}) {
  final start = DateTime(2026, 10, 1, 10);
  return SessionRecord(
    number: number ?? '+923001234567',
    startedAt: start,
    endedAt: start.add(const Duration(minutes: 1)),
    outcome: outcome,
    summary: 'done',
    maxAttempts: 5,
    attempts: [
      for (var i = 1; i <= calls; i++)
        CallAttempt(
          attemptNumber: i,
          startedAt: start,
          endedAt: start.add(const Duration(seconds: 20)),
          finalState: CallState.disconnected,
          displayResult: CallAttempt.ended,
        ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('session record survives a JSON round trip', () {
    final original = session(SessionOutcome.connected, calls: 3);
    final copy = SessionRecord.fromJson(original.toJson());
    expect(copy.number, original.number);
    expect(copy.outcome, SessionOutcome.connected);
    expect(copy.callsPlaced, 3);
    expect(copy.startedAt, original.startedAt);
    expect(copy.attempts.last.displayResult, CallAttempt.ended);
  });

  test('no record for a running session or one without calls', () {
    const running = AutoRedialState(
      status: AutoRedialStatus.calling,
      callState: CallState.idle,
      targetNumber: '+923001234567',
      currentAttempt: 1,
      maxAttempts: 3,
      statusMessage: 'Calling...',
    );
    expect(
      SessionRecord.fromFinishedState(running, startedAt: DateTime.now()),
      isNull,
    );
    final failedEarly = running.copyWith(status: AutoRedialStatus.error);
    expect(
      SessionRecord.fromFinishedState(failedEarly, startedAt: DateTime.now()),
      isNull,
    );
  });

  test('stats count sessions, success rate and calls to connect', () {
    final stats = HistoryStats.of([
      session(SessionOutcome.connected, calls: 2),
      session(SessionOutcome.connected, calls: 4),
      session(SessionOutcome.completed, calls: 5),
      session(SessionOutcome.stopped, calls: 1),
    ]);
    expect(stats.sessions, 4);
    expect(stats.connected, 2);
    expect(stats.successRate, 50);
    expect(stats.callsPlaced, 12);
    expect(stats.averageCallsToConnect, 3.0);
    expect(HistoryStats.of([]).successRate, isNull);
  });

  test('history persists, lists recent numbers and clears', () async {
    final controller = HistoryController(HistoryService());
    await controller.add(
      session(SessionOutcome.completed, number: '+923001111111'),
    );
    await controller.add(
      session(SessionOutcome.connected, number: '+923002222222'),
    );
    await controller.add(
      session(SessionOutcome.stopped, number: '+923001111111'),
    );

    expect(controller.recentNumbers(), ['+923001111111', '+923002222222']);

    final reloaded = HistoryController(HistoryService());
    await reloaded.load();
    expect(reloaded.sessions.length, 3);
    expect(reloaded.sessions.first.outcome, SessionOutcome.stopped);

    await reloaded.clear();
    final empty = HistoryController(HistoryService());
    await empty.load();
    expect(empty.sessions, isEmpty);
  });

  test('recorder saves a finished session only when enabled', () {
    fakeAsync((async) {
      final service = FakeCallService();
      final redial = AutoRedialController(service);
      final history = HistoryController(HistoryService());
      var enabled = true;
      final recorder = SessionRecorder(
        redial: redial,
        history: history,
        isEnabled: () => enabled,
      );
      const policy = RetryPolicy(intervalSeconds: 10, maxAttempts: 3);

      redial.start('03001234567', policy);
      async.flushMicrotasks();
      service.dial(answered: true);
      async.flushMicrotasks();
      expect(history.sessions.length, 1);
      expect(history.sessions.first.outcome, SessionOutcome.connected);
      expect(
        history.sessions.first.number,
        normalizePhoneNumber('03001234567'),
      );

      enabled = false;
      redial.start('03001234567', policy);
      async.flushMicrotasks();
      redial.stop();
      async.flushMicrotasks();
      expect(history.sessions.length, 1);

      recorder.dispose();
      redial.dispose();
    });
  });
}
