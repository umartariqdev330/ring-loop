/// Call states reported by Android's Telecom service. RingLoop receives
/// them because it is the default Phone app: [dialing] covers ringing and
/// any network announcement, and only [active] means someone really answered.
enum CallState {
  /// No call is in progress.
  idle,

  /// The call is ringing / not answered yet.
  dialing,

  /// The other side answered.
  active,

  /// The call ended without being answered. See [CallEndReason].
  disconnected,

  /// The call was requested but never started ringing.
  failed,

  /// Unrecognised value from the native layer.
  unknown;

  static CallState fromName(String? name) {
    return CallState.values.firstWhere(
      (s) => s.name == name,
      orElse: () => CallState.unknown,
    );
  }
}

/// Why an unanswered call ended, from Telecom's disconnect cause.
enum CallEndReason {
  /// The network reported the number as busy.
  busy,

  /// The app cut the call because it was not answered in time.
  noAnswer,
  endedByYou,
  endedByRemote,
  error,
  other;

  static CallEndReason? fromName(String? name) {
    if (name == null) return null;
    return CallEndReason.values.firstWhere(
      (r) => r.name == name,
      orElse: () => CallEndReason.other,
    );
  }
}

/// A single event from the native call monitor.
class CallEvent {
  const CallEvent({required this.callId, required this.state, this.reason});

  /// Identifies the native call this event belongs to (see `startCall`).
  final int callId;
  final CallState state;

  /// Only set when [state] is [CallState.disconnected].
  final CallEndReason? reason;

  factory CallEvent.fromMap(Map<dynamic, dynamic> map) {
    return CallEvent(
      callId: (map['callId'] as int?) ?? -1,
      state: CallState.fromName(map['state'] as String?),
      reason: CallEndReason.fromName(map['reason'] as String?),
    );
  }
}
