import 'call_state.dart';

/// One dial attempt in the current session (kept in memory and saved on end).
class CallAttempt {
  const CallAttempt({
    required this.attemptNumber,
    required this.startedAt,
    this.endedAt,
    required this.finalState,
    required this.displayResult,
  });

  static const String initiated = 'Call initiated';
  static const String connected = 'Call connected';
  static const String ended = 'Call ended';
  static const String failed = 'Call failed';
  static const String initiationFailed = 'Call initiation failed';
  static const String cancelled = 'Stopped by user';
  static const String busy = 'Busy (reported by network)';
  static const String endedByYou = 'Ended by you';
  static const String endedByRemote = 'Declined / ended by other side';

  static String noAnswer(int seconds) => 'No answer – cut after $seconds s';

  final int attemptNumber;
  final DateTime startedAt;
  final DateTime? endedAt;
  final CallState finalState;
  final String displayResult;

  CallAttempt finish(CallState state, String result) {
    return CallAttempt(
      attemptNumber: attemptNumber,
      startedAt: startedAt,
      endedAt: DateTime.now(),
      finalState: state,
      displayResult: result,
    );
  }

  Map<String, Object?> toJson() => {
    'n': attemptNumber,
    'start': startedAt.millisecondsSinceEpoch,
    'end': endedAt?.millisecondsSinceEpoch,
    'state': finalState.name,
    'result': displayResult,
  };

  factory CallAttempt.fromJson(Map<String, dynamic> json) {
    final end = json['end'] as int?;
    return CallAttempt(
      attemptNumber: json['n'] as int,
      startedAt: DateTime.fromMillisecondsSinceEpoch(json['start'] as int),
      endedAt: end == null ? null : DateTime.fromMillisecondsSinceEpoch(end),
      finalState: CallState.fromName(json['state'] as String?),
      displayResult: json['result'] as String,
    );
  }
}
