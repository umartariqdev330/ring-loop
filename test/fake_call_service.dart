import 'dart:async';

import 'package:auto_redial/core/models/call_error.dart';
import 'package:auto_redial/core/models/call_state.dart';
import 'package:auto_redial/core/models/retry_policy.dart';
import 'package:auto_redial/core/services/call_service.dart';

/// In-memory [CallService] that records calls and lets tests emit events.
class FakeCallService implements CallService {
  final events = StreamController<CallEvent>.broadcast(sync: true);
  final List<String> calls = [];
  final List<int> ringTimeouts = [];
  int stopMonitoringCount = 0;
  int _nextId = 1;
  CallResult? nextResult;
  PhonePermissionStatus permission = PhonePermissionStatus.granted;
  bool defaultDialer = true;
  TelephonyCapabilities capabilities = const TelephonyCapabilities(
    canPlaceCalls: true,
  );

  int get lastCallId => _nextId - 1;

  /// Simulates a call: ringing, then answered or ended with a reason.
  void dial({bool answered = false, CallEndReason? reason, int? callId}) {
    final id = callId ?? lastCallId;
    events.add(CallEvent(callId: id, state: CallState.dialing));
    events.add(
      answered
          ? CallEvent(callId: id, state: CallState.active)
          : CallEvent(
              callId: id,
              state: CallState.disconnected,
              reason: reason,
            ),
    );
  }

  @override
  Stream<CallEvent> get callEvents => events.stream;

  @override
  Future<CallResult> startCall(
    String phoneNumber, {
    int ringTimeoutSeconds = RetryPolicy.defaultRingTimeoutSeconds,
  }) async {
    calls.add(phoneNumber);
    ringTimeouts.add(ringTimeoutSeconds);
    final result = nextResult;
    nextResult = null;
    return result ?? CallResult.success(_nextId++);
  }

  @override
  Future<void> stopMonitoring() async => stopMonitoringCount++;

  @override
  Future<TelephonyCapabilities> getTelephonyCapabilities() async =>
      capabilities;

  @override
  Future<PhonePermissionStatus> checkPermissions() async => permission;

  @override
  Future<PhonePermissionStatus> requestPermissions() async => permission;

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<bool> isDefaultDialer() async => defaultDialer;

  @override
  Future<bool> requestDefaultDialer() async => defaultDialer = true;

  @override
  Future<void> openDefaultAppsSettings() async {}
}
