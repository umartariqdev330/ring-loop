import 'package:flutter/services.dart';

import '../models/call_error.dart';
import '../models/call_state.dart';
import '../models/retry_policy.dart';
import 'call_service.dart';

/// [CallService] backed by the Kotlin telephony layer via platform channels.
///
/// Channel calls can throw PlatformException or MissingPluginException; both
/// are mapped to structured results so the UI never sees raw errors.
class AndroidCallService implements CallService {
  static const MethodChannel _methodChannel = MethodChannel(
    'com.autoredial.app/call',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.autoredial.app/call_events',
  );

  late final Stream<CallEvent> _events = _eventChannel
      .receiveBroadcastStream()
      .map((event) => CallEvent.fromMap(event as Map<dynamic, dynamic>));

  @override
  Stream<CallEvent> get callEvents => _events;

  @override
  Future<CallResult> startCall(
    String phoneNumber, {
    int ringTimeoutSeconds = RetryPolicy.defaultRingTimeoutSeconds,
  }) async {
    try {
      final result = await _methodChannel.invokeMapMethod<String, dynamic>(
        'startCall',
        {'phoneNumber': phoneNumber, 'ringTimeoutSeconds': ringTimeoutSeconds},
      );
      if (result == null) {
        return const CallResult.failure(
          CallErrorCode.callInitiationFailed,
          'No response from the phone service',
        );
      }
      return CallResult.fromMap(result);
    } on Exception {
      return const CallResult.failure(
        CallErrorCode.unknownError,
        'The phone service reported an unexpected error',
      );
    }
  }

  @override
  Future<void> stopMonitoring() async {
    try {
      await _methodChannel.invokeMethod<void>('stopMonitoring');
    } on Exception {
      // Nothing to recover: the session is ending anyway.
    }
  }

  @override
  Future<TelephonyCapabilities> getTelephonyCapabilities() async {
    try {
      final map = await _methodChannel.invokeMapMethod<String, dynamic>(
        'getTelephonyCapabilities',
      );
      return TelephonyCapabilities(
        canPlaceCalls: map?['canPlaceCalls'] == true,
        message: map?['message'] as String?,
      );
    } on Exception {
      return const TelephonyCapabilities(
        canPlaceCalls: false,
        message: 'Could not check whether this device can make calls',
      );
    }
  }

  @override
  Future<PhonePermissionStatus> checkPermissions() =>
      _permissionCall('checkPermissions');

  @override
  Future<PhonePermissionStatus> requestPermissions() =>
      _permissionCall('requestPermissions');

  @override
  Future<void> openAppSettings() async {
    try {
      await _methodChannel.invokeMethod<void>('openAppSettings');
    } on Exception {
      // The settings screen is a convenience; ignore failures.
    }
  }

  @override
  Future<bool> isDefaultDialer() => _boolCall('isDefaultDialer');

  @override
  Future<bool> requestDefaultDialer() => _boolCall('requestDefaultDialer');

  @override
  Future<void> openDefaultAppsSettings() async {
    try {
      await _methodChannel.invokeMethod<void>('openDefaultAppsSettings');
    } on Exception {
      // Convenience only; ignore failures.
    }
  }

  Future<bool> _boolCall(String method) async {
    try {
      return await _methodChannel.invokeMethod<bool>(method) ?? false;
    } on Exception {
      return false;
    }
  }

  Future<PhonePermissionStatus> _permissionCall(String method) async {
    try {
      final status = await _methodChannel.invokeMethod<String>(method);
      return PhonePermissionStatus.values.firstWhere(
        (s) => s.name == status,
        orElse: () => PhonePermissionStatus.denied,
      );
    } on Exception {
      return PhonePermissionStatus.denied;
    }
  }
}
