import 'call_attempt.dart';
import 'call_error.dart';
import 'call_state.dart';

enum AutoRedialStatus {
  idle,
  starting,
  calling,
  connected,
  waitingForRetry,
  stopped,
  completed,
  error,
}

/// Single immutable snapshot of the auto-redial session shown by the UI.
class AutoRedialState {
  const AutoRedialState({
    required this.status,
    required this.callState,
    required this.targetNumber,
    required this.currentAttempt,
    required this.maxAttempts,
    required this.statusMessage,
    this.targetLabel,
    this.secondsUntilRetry,
    this.errorCode,
    this.errorMessage,
    this.attempts = const [],
  });

  static const AutoRedialState initial = AutoRedialState(
    status: AutoRedialStatus.idle,
    callState: CallState.idle,
    targetNumber: '',
    currentAttempt: 0,
    maxAttempts: 0,
    statusMessage: 'Enter a number and start auto-redial.',
  );

  final AutoRedialStatus status;
  final CallState callState;
  final String targetNumber;
  final String? targetLabel;
  final int currentAttempt;
  final int maxAttempts;
  final int? secondsUntilRetry;
  final String statusMessage;
  final CallErrorCode? errorCode;
  final String? errorMessage;
  final List<CallAttempt> attempts;

  bool get isRunning =>
      status == AutoRedialStatus.starting ||
      status == AutoRedialStatus.calling ||
      status == AutoRedialStatus.waitingForRetry;

  bool get isFinished =>
      status == AutoRedialStatus.connected ||
      status == AutoRedialStatus.completed ||
      status == AutoRedialStatus.stopped ||
      status == AutoRedialStatus.error;

  AutoRedialState copyWith({
    AutoRedialStatus? status,
    CallState? callState,
    String? targetNumber,
    String? Function()? targetLabel,
    int? currentAttempt,
    int? maxAttempts,
    int? Function()? secondsUntilRetry,
    String? statusMessage,
    CallErrorCode? Function()? errorCode,
    String? Function()? errorMessage,
    List<CallAttempt>? attempts,
  }) {
    return AutoRedialState(
      status: status ?? this.status,
      callState: callState ?? this.callState,
      targetNumber: targetNumber ?? this.targetNumber,
      targetLabel: targetLabel != null ? targetLabel() : this.targetLabel,
      currentAttempt: currentAttempt ?? this.currentAttempt,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      secondsUntilRetry: secondsUntilRetry != null
          ? secondsUntilRetry()
          : this.secondsUntilRetry,
      statusMessage: statusMessage ?? this.statusMessage,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      attempts: attempts ?? this.attempts,
    );
  }
}
