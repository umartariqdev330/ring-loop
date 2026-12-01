import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/models/auto_redial_state.dart';
import '../../../core/models/call_attempt.dart';
import '../../../core/models/call_error.dart';
import '../../../core/models/call_state.dart';
import '../../../core/models/retry_policy.dart';
import '../../../core/services/call_service.dart';
import '../../../core/utils/phone_number_utils.dart';

/// Runs one auto-redial session at a time.
///
/// Flow: place call -> if answered, stop; if it ends unanswered (or is cut
/// after [RetryPolicy.ringTimeoutSeconds]), wait
/// [RetryPolicy.intervalSeconds] and call again, until
/// [RetryPolicy.maxAttempts] is reached or the user presses STOP.
///
/// Every async callback captures the session id it was created for and is
/// ignored if the session has since ended, so stale events and timers can
/// never affect a newer session.
class AutoRedialController extends ChangeNotifier {
  AutoRedialController(this._callService);

  final CallService _callService;

  AutoRedialState _state = AutoRedialState.initial;
  AutoRedialState get state => _state;

  int _sessionId = 0;
  RetryPolicy _policy = RetryPolicy.defaults;
  int? _activeCallId;
  Timer? _retryTimer;
  StreamSubscription<CallEvent>? _eventSubscription;
  bool _disposed = false;

  RetryPolicy get activePolicy => _policy;

  Future<PhonePermissionStatus> checkPermissions() =>
      _callService.checkPermissions();

  Future<PhonePermissionStatus> requestPermissions() =>
      _callService.requestPermissions();

  Future<void> openAppSettings() => _callService.openAppSettings();

  Future<bool> isDefaultDialer() => _callService.isDefaultDialer();

  Future<bool> requestDefaultDialer() => _callService.requestDefaultDialer();

  Future<void> openDefaultAppsSettings() =>
      _callService.openDefaultAppsSettings();

  /// Starts a session. Returns null on success, or the reason it did not start.
  Future<CallErrorCode?> start(
    String rawNumber,
    RetryPolicy policy, {
    String? targetLabel,
  }) async {
    if (_state.isRunning) {
      _log('start ignored: session already running');
      return CallErrorCode.sessionAlreadyRunning;
    }
    final number = normalizePhoneNumber(rawNumber);
    if (number == null) {
      return _fail(
        CallErrorCode.phoneNumberInvalid,
        'Enter a valid phone number.',
      );
    }
    if (!policy.isValid) {
      return _fail(
        CallErrorCode.unknownError,
        'Retry settings are out of range.',
      );
    }

    final session = ++_sessionId;
    _policy = policy;
    _setState(
      AutoRedialState(
        status: AutoRedialStatus.starting,
        callState: CallState.idle,
        targetNumber: number,
        targetLabel: targetLabel?.trim().isEmpty == true ? null : targetLabel,
        currentAttempt: 0,
        maxAttempts: policy.maxAttempts,
        statusMessage: 'Starting...',
      ),
    );
    _log('session $session started for ${redactPhoneNumber(number)}');

    final isDefaultDialer = await _callService.isDefaultDialer();
    if (!_isCurrent(session)) return CallErrorCode.sessionNotRunning;
    if (!isDefaultDialer) {
      return _fail(
        CallErrorCode.notDefaultPhoneApp,
        'Set $appName as your default Phone app to start auto-redial.',
      );
    }

    final permission = await _callService.checkPermissions();
    if (!_isCurrent(session)) return CallErrorCode.sessionNotRunning;
    if (permission != PhonePermissionStatus.granted) {
      return _fail(
        CallErrorCode.callPermissionDenied,
        'Phone permissions are required to place and monitor calls.',
      );
    }

    final capabilities = await _callService.getTelephonyCapabilities();
    if (!_isCurrent(session)) return CallErrorCode.sessionNotRunning;
    if (!capabilities.canPlaceCalls) {
      return _fail(
        CallErrorCode.noCellularCapability,
        capabilities.message ??
            'This device does not support cellular phone calls.',
      );
    }

    _eventSubscription = _callService.callEvents.listen(
      (event) => _onCallEvent(session, event),
    );
    await _placeCall(session, 1);
    return null;
  }

  /// Skips the remaining countdown during [AutoRedialStatus.waitingForRetry]
  /// and places the next attempt immediately.
  void callNow() {
    if (_state.status != AutoRedialStatus.waitingForRetry) return;
    final session = _sessionId;
    if (!_isCurrent(session)) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    _log('user triggered immediate retry');
    unawaited(_placeCall(session, _state.currentAttempt + 1));
  }

  /// Stops the session immediately. No further calls are placed, and a call
  /// that is still ringing is hung up by the native layer.
  void stop() {
    if (!_state.isRunning) return;
    if (_state.status == AutoRedialStatus.calling) {
      _finishAttempt(_state.callState, CallAttempt.cancelled);
    }
    _log('session $_sessionId stopped by user');
    _endSession(AutoRedialStatus.stopped, 'Auto-redial stopped.');
  }

  /// Resets a finished session back to [AutoRedialState.initial].
  void reset() {
    if (_state.isRunning) return;
    _setState(AutoRedialState.initial);
  }

  Future<void> _placeCall(int session, int attempt) async {
    _activeCallId = null;
    final record = CallAttempt(
      attemptNumber: attempt,
      startedAt: DateTime.now(),
      finalState: CallState.idle,
      displayResult: CallAttempt.initiated,
    );
    _setState(
      _state.copyWith(
        status: AutoRedialStatus.calling,
        callState: CallState.idle,
        currentAttempt: attempt,
        secondsUntilRetry: () => null,
        statusMessage: 'Calling...',
        attempts: [..._state.attempts, record],
      ),
    );
    _log('attempt $attempt');

    final result = await _callService.startCall(
      _state.targetNumber,
      ringTimeoutSeconds: _policy.ringTimeoutSeconds,
    );
    if (!_isCurrent(session)) return;

    if (result.success) {
      _activeCallId = result.callId;
      _log('call initiated (id ${result.callId})');
      return;
    }

    _log('call initiation failed: ${result.code?.code}');
    _finishAttempt(CallState.failed, CallAttempt.initiationFailed);
    switch (result.code) {
      // The device can no longer place calls: retrying cannot help.
      case CallErrorCode.callPermissionDenied:
      case CallErrorCode.noCellularCapability:
      case CallErrorCode.notDefaultPhoneApp:
        _fail(result.code!, result.message);
      default:
        _scheduleRetryOrComplete(session, 'Call could not be started.');
    }
  }

  void _onCallEvent(int session, CallEvent event) {
    if (!_isCurrent(session) ||
        _state.status != AutoRedialStatus.calling ||
        event.callId != _activeCallId) {
      _log('ignored stale event ${event.state.name} (call ${event.callId})');
      return;
    }
    _log('call state = ${event.state.name}');

    switch (event.state) {
      case CallState.dialing:
        _setState(
          _state.copyWith(
            callState: CallState.dialing,
            statusMessage: 'Ringing...',
          ),
        );
      case CallState.active:
        _activeCallId = null;
        _finishAttempt(CallState.active, CallAttempt.connected);
        _endSession(
          AutoRedialStatus.connected,
          'Call connected.\nAuto-redial stopped.',
        );
      case CallState.failed:
        _activeCallId = null;
        _finishAttempt(CallState.failed, CallAttempt.failed);
        _scheduleRetryOrComplete(session, 'Call failed.');
      case CallState.disconnected:
        _activeCallId = null;
        final (result, message) = _describeUnanswered(event.reason);
        _finishAttempt(CallState.disconnected, result);
        _scheduleRetryOrComplete(session, message);
      case CallState.idle:
      case CallState.unknown:
        break;
    }
  }

  /// Attempt-history text and status message for an unanswered call.
  (String, String) _describeUnanswered(CallEndReason? reason) {
    switch (reason) {
      case CallEndReason.busy:
        return (CallAttempt.busy, 'Number is busy.');
      case CallEndReason.noAnswer:
        final seconds = _policy.ringTimeoutSeconds;
        return (CallAttempt.noAnswer(seconds), 'No answer – call cut.');
      case CallEndReason.endedByYou:
        return (CallAttempt.endedByYou, 'Call ended by you.');
      case CallEndReason.endedByRemote:
        return (CallAttempt.endedByRemote, 'Call declined or ended.');
      case CallEndReason.error:
        return (CallAttempt.failed, 'Call failed.');
      case CallEndReason.other:
      case null:
        return (CallAttempt.ended, 'Call ended.');
    }
  }

  void _scheduleRetryOrComplete(int session, String message) {
    if (_state.currentAttempt >= _policy.maxAttempts) {
      _log('maximum attempts reached');
      _endSession(
        AutoRedialStatus.completed,
        '$message\nMaximum attempts reached.',
      );
      return;
    }

    var remaining = _policy.intervalSeconds;
    _log('scheduling retry in $remaining s');
    _setState(
      _state.copyWith(
        status: AutoRedialStatus.waitingForRetry,
        secondsUntilRetry: () => remaining,
        statusMessage: message,
      ),
    );
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isCurrent(session)) {
        timer.cancel();
        return;
      }
      remaining--;
      if (remaining > 0) {
        _setState(_state.copyWith(secondsUntilRetry: () => remaining));
        return;
      }
      timer.cancel();
      _retryTimer = null;
      _placeCall(session, _state.currentAttempt + 1);
    });
  }

  void _finishAttempt(CallState finalState, String result) {
    final attempts = [..._state.attempts];
    if (attempts.isNotEmpty) {
      attempts[attempts.length - 1] = attempts.last.finish(finalState, result);
    }
    _setState(_state.copyWith(callState: finalState, attempts: attempts));
  }

  CallErrorCode _fail(CallErrorCode code, String message) {
    _log('error ${code.code}');
    _endSession(
      AutoRedialStatus.error,
      message,
      errorCode: code,
      errorMessage: message,
    );
    return code;
  }

  void _endSession(
    AutoRedialStatus status,
    String message, {
    CallErrorCode? errorCode,
    String? errorMessage,
  }) {
    _sessionId++; // Invalidates every pending callback of the old session.
    _releaseResources();
    _setState(
      _state.copyWith(
        status: status,
        statusMessage: message,
        secondsUntilRetry: () => null,
        errorCode: () => errorCode,
        errorMessage: () => errorMessage,
      ),
    );
  }

  void _releaseResources() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _eventSubscription?.cancel();
    _eventSubscription = null;
    _activeCallId = null;
    unawaited(_callService.stopMonitoring());
  }

  bool _isCurrent(int session) => session == _sessionId && _state.isRunning;

  void _setState(AutoRedialState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  void _log(String message) {
    if (kDebugMode) debugPrint('AutoRedial: $message');
  }

  @override
  void dispose() {
    _sessionId++;
    _releaseResources();
    _disposed = true;
    super.dispose();
  }
}
