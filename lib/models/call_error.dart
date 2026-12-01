/// Application-level error codes. Native errors are mapped to these so the
/// UI never shows raw platform exceptions.
enum CallErrorCode {
  callPermissionDenied('CALL_PERMISSION_DENIED'),
  phoneNumberInvalid('PHONE_NUMBER_INVALID'),
  noCellularCapability('NO_CELLULAR_CAPABILITY'),
  callInitiationFailed('CALL_INITIATION_FAILED'),
  callStateUnavailable('CALL_STATE_UNAVAILABLE'),
  notDefaultPhoneApp('NOT_DEFAULT_PHONE_APP'),
  platformNotSupported('PLATFORM_NOT_SUPPORTED'),
  sessionAlreadyRunning('SESSION_ALREADY_RUNNING'),
  sessionNotRunning('SESSION_NOT_RUNNING'),
  unknownError('UNKNOWN_ERROR');

  const CallErrorCode(this.code);

  final String code;

  static CallErrorCode fromCode(String? code) {
    return CallErrorCode.values.firstWhere(
      (e) => e.code == code,
      orElse: () => CallErrorCode.unknownError,
    );
  }
}

/// Structured result of a native call request.
class CallResult {
  const CallResult.success(this.callId)
    : code = null,
      message = 'Call initiated';

  const CallResult.failure(CallErrorCode this.code, this.message)
    : callId = null;

  /// Native id of the placed call; events carry the same id.
  final int? callId;
  final CallErrorCode? code;
  final String message;

  bool get success => code == null;

  factory CallResult.fromMap(Map<dynamic, dynamic> map) {
    if (map['success'] == true) {
      return CallResult.success(map['callId'] as int);
    }
    return CallResult.failure(
      CallErrorCode.fromCode(map['code'] as String?),
      (map['message'] as String?) ?? 'Call could not be started',
    );
  }
}
