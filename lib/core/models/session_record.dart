import 'auto_redial_state.dart';
import 'call_attempt.dart';

/// How a finished auto-redial session ended.
enum SessionOutcome {
  connected,
  completed,
  stopped,
  error;

  static SessionOutcome? fromStatus(AutoRedialStatus status) {
    switch (status) {
      case AutoRedialStatus.connected:
        return SessionOutcome.connected;
      case AutoRedialStatus.completed:
        return SessionOutcome.completed;
      case AutoRedialStatus.stopped:
        return SessionOutcome.stopped;
      case AutoRedialStatus.error:
        return SessionOutcome.error;
      case AutoRedialStatus.idle:
      case AutoRedialStatus.starting:
      case AutoRedialStatus.calling:
      case AutoRedialStatus.waitingForRetry:
        return null;
    }
  }

  String get label {
    switch (this) {
      case SessionOutcome.connected:
        return 'Connected';
      case SessionOutcome.completed:
        return 'No answer';
      case SessionOutcome.stopped:
        return 'Stopped';
      case SessionOutcome.error:
        return 'Problem';
    }
  }
}

/// A finished session, kept in the on-device history.
class SessionRecord {
  const SessionRecord({
    required this.number,
    this.targetLabel,
    required this.startedAt,
    required this.endedAt,
    required this.outcome,
    required this.summary,
    required this.maxAttempts,
    required this.attempts,
  });

  final String number;
  final String? targetLabel;
  final DateTime startedAt;
  final DateTime endedAt;
  final SessionOutcome outcome;

  /// The final status message, e.g. "Call connected. Auto-redial stopped."
  final String summary;
  final int maxAttempts;
  final List<CallAttempt> attempts;

  int get callsPlaced => attempts.length;

  Duration get duration => endedAt.difference(startedAt);

  /// Builds a record from the controller state at the end of a session.
  /// Returns null if the session is still running or placed no calls.
  static SessionRecord? fromFinishedState(
    AutoRedialState state, {
    required DateTime startedAt,
    DateTime? endedAt,
  }) {
    final outcome = SessionOutcome.fromStatus(state.status);
    if (outcome == null || state.attempts.isEmpty) return null;
    return SessionRecord(
      number: state.targetNumber,
      targetLabel: state.targetLabel,
      startedAt: startedAt,
      endedAt: endedAt ?? DateTime.now(),
      outcome: outcome,
      summary: state.statusMessage.replaceAll('\n', ' '),
      maxAttempts: state.maxAttempts,
      attempts: state.attempts,
    );
  }

  Map<String, Object?> toJson() => {
    'number': number,
    if (targetLabel != null) 'label': targetLabel,
    'start': startedAt.millisecondsSinceEpoch,
    'end': endedAt.millisecondsSinceEpoch,
    'outcome': outcome.name,
    'summary': summary,
    'max': maxAttempts,
    'attempts': attempts.map((a) => a.toJson()).toList(),
  };

  factory SessionRecord.fromJson(Map<String, dynamic> json) {
    return SessionRecord(
      number: json['number'] as String,
      targetLabel: json['label'] as String?,
      startedAt: DateTime.fromMillisecondsSinceEpoch(json['start'] as int),
      endedAt: DateTime.fromMillisecondsSinceEpoch(json['end'] as int),
      outcome: SessionOutcome.values.firstWhere(
        (o) => o.name == json['outcome'],
        orElse: () => SessionOutcome.stopped,
      ),
      summary: json['summary'] as String? ?? '',
      maxAttempts: json['max'] as int? ?? 0,
      attempts: (json['attempts'] as List<dynamic>)
          .map((a) => CallAttempt.fromJson(a as Map<String, dynamic>))
          .toList(),
    );
  }
}
