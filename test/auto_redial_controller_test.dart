import 'package:auto_redial/core/models/auto_redial_state.dart';
import 'package:auto_redial/core/models/call_attempt.dart';
import 'package:auto_redial/core/models/call_error.dart';
import 'package:auto_redial/core/models/call_state.dart';
import 'package:auto_redial/core/models/retry_policy.dart';
import 'package:auto_redial/core/services/call_service.dart';
import 'package:auto_redial/features/session/controllers/auto_redial_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_call_service.dart';

const number = '03001234567';
const policy = RetryPolicy(intervalSeconds: 10, maxAttempts: 3);

void main() {
  late FakeCallService service;
  late AutoRedialController controller;

  setUp(() {
    service = FakeCallService();
    controller = AutoRedialController(service);
  });

  tearDown(() => controller.dispose());

  AutoRedialStatus status() => controller.state.status;

  test('first call starts with normalized number', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      expect(service.calls, ['+923001234567']);
      expect(status(), AutoRedialStatus.calling);
      expect(controller.state.currentAttempt, 1);
    });
  });

  test('disconnected then connected: stops and never places attempt 3', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();

      service.dial();
      expect(status(), AutoRedialStatus.waitingForRetry);
      expect(controller.state.secondsUntilRetry, 10);

      async.elapse(const Duration(seconds: 3));
      expect(controller.state.secondsUntilRetry, 7);

      async.elapse(const Duration(seconds: 7));
      expect(service.calls.length, 2);
      expect(controller.state.currentAttempt, 2);

      service.dial(answered: true);
      expect(status(), AutoRedialStatus.connected);
      expect(controller.state.statusMessage, contains('Call connected'));

      async.elapse(const Duration(minutes: 5));
      expect(service.calls.length, 2);
      expect(controller.state.attempts.map((a) => a.displayResult), [
        CallAttempt.ended,
        CallAttempt.connected,
      ]);
    });
  });

  test('maximum attempts: completes after the last ended call', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      for (var i = 0; i < 3; i++) {
        service.dial();
        async.elapse(const Duration(seconds: 10));
      }
      expect(service.calls.length, 3);
      expect(status(), AutoRedialStatus.completed);
      expect(
        controller.state.statusMessage,
        contains('Maximum attempts reached'),
      );

      async.elapse(const Duration(minutes: 5));
      expect(service.calls.length, 3);
    });
  });

  test('STOP during countdown: no further call', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      service.dial();
      async.elapse(const Duration(seconds: 4));

      controller.stop();
      expect(status(), AutoRedialStatus.stopped);
      expect(controller.state.secondsUntilRetry, isNull);

      async.elapse(const Duration(minutes: 5));
      expect(service.calls.length, 1);
      expect(service.stopMonitoringCount, greaterThan(0));
    });
  });

  test('STOP during a call: later events are ignored', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      controller.stop();

      service.dial();
      async.elapse(const Duration(minutes: 5));
      expect(status(), AutoRedialStatus.stopped);
      expect(service.calls.length, 1);
    });
  });

  test('events from a previous session do not affect a new session', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      final oldCallId = service.lastCallId;
      controller.stop();

      controller.start(number, policy);
      async.flushMicrotasks();
      expect(service.calls.length, 2);

      service.dial(answered: true, callId: oldCallId);
      expect(status(), AutoRedialStatus.calling);
      expect(controller.state.currentAttempt, 1);

      service.dial();
      expect(status(), AutoRedialStatus.waitingForRetry);
    });
  });

  test('event arriving during countdown is ignored', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      final callId = service.lastCallId;
      service.dial();

      service.dial(answered: true, callId: callId);
      expect(status(), AutoRedialStatus.waitingForRetry);
    });
  });

  test('second START while running is ignored', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      CallErrorCode? second;
      controller.start(number, policy).then((code) => second = code);
      async.flushMicrotasks();
      expect(second, CallErrorCode.sessionAlreadyRunning);
      expect(service.calls.length, 1);
    });
  });

  test('call that never appears (failed) is retried', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      service.events.add(
        CallEvent(callId: service.lastCallId, state: CallState.failed),
      );
      expect(status(), AutoRedialStatus.waitingForRetry);
      expect(controller.state.attempts.last.displayResult, CallAttempt.failed);
      async.elapse(const Duration(seconds: 10));
      expect(service.calls.length, 2);
    });
  });

  test('refuses to start unless it is the default Phone app', () {
    fakeAsync((async) {
      service.defaultDialer = false;
      CallErrorCode? code;
      controller.start(number, policy).then((c) => code = c);
      async.flushMicrotasks();
      expect(code, CallErrorCode.notDefaultPhoneApp);
      expect(status(), AutoRedialStatus.error);
      expect(service.calls, isEmpty);
    });
  });

  test('initiation failure is retried', () {
    fakeAsync((async) {
      service.nextResult = const CallResult.failure(
        CallErrorCode.callInitiationFailed,
        'Another call is in progress',
      );
      controller.start(number, policy);
      async.flushMicrotasks();
      expect(status(), AutoRedialStatus.waitingForRetry);
      expect(
        controller.state.attempts.last.displayResult,
        CallAttempt.initiationFailed,
      );
      async.elapse(const Duration(seconds: 10));
      expect(service.calls.length, 2);
    });
  });

  test('permission revoked mid-session stops the session', () {
    fakeAsync((async) {
      controller.start(number, policy);
      async.flushMicrotasks();
      service.dial();
      service.nextResult = const CallResult.failure(
        CallErrorCode.callPermissionDenied,
        'Phone permission is required',
      );
      async.elapse(const Duration(seconds: 10));
      expect(status(), AutoRedialStatus.error);
      expect(controller.state.errorCode, CallErrorCode.callPermissionDenied);
      async.elapse(const Duration(minutes: 5));
      expect(service.calls.length, 2);
    });
  });

  test('missing permission or capability prevents any call', () {
    fakeAsync((async) {
      service.permission = PhonePermissionStatus.denied;
      controller.start(number, policy);
      async.flushMicrotasks();
      expect(controller.state.errorCode, CallErrorCode.callPermissionDenied);

      service.permission = PhonePermissionStatus.granted;
      service.capabilities = const TelephonyCapabilities(
        canPlaceCalls: false,
        message: 'No SIM',
      );
      controller.start(number, policy);
      async.flushMicrotasks();
      expect(controller.state.errorCode, CallErrorCode.noCellularCapability);
      expect(service.calls, isEmpty);
    });
  });

  test('invalid number or policy is rejected without calling', () {
    fakeAsync((async) {
      CallErrorCode? code;
      controller.start('abc', policy).then((c) => code = c);
      async.flushMicrotasks();
      expect(code, CallErrorCode.phoneNumberInvalid);

      controller
          .start(number, const RetryPolicy(intervalSeconds: 4, maxAttempts: 3))
          .then((c) => code = c);
      async.flushMicrotasks();
      expect(code, CallErrorCode.unknownError);
      expect(service.calls, isEmpty);
    });
  });

  test('STOP while starting prevents the first call', () {
    fakeAsync((async) {
      controller.start(number, policy);
      controller.stop();
      async.flushMicrotasks();
      expect(status(), AutoRedialStatus.stopped);
      expect(service.calls, isEmpty);
    });
  });

  group('Phone-app mode', () {
    test('answered call stops immediately, while still in the call', () {
      fakeAsync((async) {
        controller.start(number, policy);
        async.flushMicrotasks();
        service.dial(reason: CallEndReason.noAnswer);
        async.elapse(const Duration(seconds: 10));

        service.dial(answered: true);
        expect(status(), AutoRedialStatus.connected);
        expect(controller.state.callState, CallState.active);
        async.elapse(const Duration(minutes: 5));
        expect(service.calls.length, 2);
      });
    });

    test('ring timeout is passed to the native layer', () {
      fakeAsync((async) {
        controller.start(
          number,
          const RetryPolicy(
            intervalSeconds: 10,
            maxAttempts: 3,
            ringTimeoutSeconds: 45,
          ),
        );
        async.flushMicrotasks();
        expect(service.ringTimeouts, [45]);
      });
    });

    test('dialing state is shown as ringing', () {
      fakeAsync((async) {
        controller.start(number, policy);
        async.flushMicrotasks();
        service.events.add(
          CallEvent(callId: service.lastCallId, state: CallState.dialing),
        );
        expect(controller.state.callState, CallState.dialing);
        expect(controller.state.statusMessage, 'Ringing...');
      });
    });

    test('busy and no-answer are labelled and retried', () {
      fakeAsync((async) {
        controller.start(number, policy);
        async.flushMicrotasks();
        service.dial(reason: CallEndReason.busy);
        expect(status(), AutoRedialStatus.waitingForRetry);
        expect(controller.state.statusMessage, 'Number is busy.');

        async.elapse(const Duration(seconds: 10));
        service.dial(reason: CallEndReason.noAnswer);
        expect(status(), AutoRedialStatus.waitingForRetry);

        expect(controller.state.attempts.map((a) => a.displayResult), [
          CallAttempt.busy,
          CallAttempt.noAnswer(RetryPolicy.defaultRingTimeoutSeconds),
        ]);
      });
    });

    test('stale active event from a stopped session is ignored', () {
      fakeAsync((async) {
        controller.start(number, policy);
        async.flushMicrotasks();
        final oldId = service.lastCallId;
        controller.stop();
        controller.start(number, policy);
        async.flushMicrotasks();

        service.events.add(CallEvent(callId: oldId, state: CallState.active));
        expect(status(), AutoRedialStatus.calling);
      });
    });
  });
}
