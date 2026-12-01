import '../models/call_error.dart';
import '../models/call_state.dart';
import '../models/retry_policy.dart';

enum PhonePermissionStatus { granted, denied, permanentlyDenied }

/// Result of the native "can this device place cellular calls?" check.
class TelephonyCapabilities {
  const TelephonyCapabilities({required this.canPlaceCalls, this.message});

  final bool canPlaceCalls;

  /// Why calls are not possible (only set when [canPlaceCalls] is false).
  final String? message;
}

/// Everything the app needs from the platform's telephony stack.
/// The controller depends on this interface so it can be tested with a fake.
abstract class CallService {
  /// Places a cellular call. On success the result carries a call id that
  /// matches the [CallEvent.callId] of the events for that call.
  /// [ringTimeoutSeconds] is only used when the app is the default Phone app.
  Future<CallResult> startCall(
    String phoneNumber, {
    int ringTimeoutSeconds = RetryPolicy.defaultRingTimeoutSeconds,
  });

  /// Stops tracking the current call and releases native listeners.
  Future<void> stopMonitoring();

  Stream<CallEvent> get callEvents;

  Future<TelephonyCapabilities> getTelephonyCapabilities();

  Future<PhonePermissionStatus> checkPermissions();

  Future<PhonePermissionStatus> requestPermissions();

  Future<void> openAppSettings();

  /// Whether this app is the device's default Phone app.
  Future<bool> isDefaultDialer();

  /// Shows Android's "set default Phone app" dialog; returns the new status.
  Future<bool> requestDefaultDialer();

  /// Opens Android's default-apps settings (fallback for the dialog).
  Future<void> openDefaultAppsSettings();
}
