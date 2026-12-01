/// Immutable retry settings. Limits are deliberately conservative to prevent
/// rapid or unbounded repeated dialing. There is no "unlimited" option.
class RetryPolicy {
  const RetryPolicy({
    required this.intervalSeconds,
    required this.maxAttempts,
    this.ringTimeoutSeconds = defaultRingTimeoutSeconds,
  });

  static const int minIntervalSeconds = 5;
  static const int maxIntervalSeconds = 300;
  static const int defaultIntervalSeconds = 20;

  static const int minAttempts = 1;
  static const int maxAttemptsLimit = 100;
  static const int defaultMaxAttempts = 20;

  /// Phone-app mode only: an unanswered call is cut after this long.
  static const int minRingTimeoutSeconds = 5;
  static const int maxRingTimeoutSeconds = 120;
  static const int defaultRingTimeoutSeconds = 30;

  static const RetryPolicy defaults = RetryPolicy(
    intervalSeconds: defaultIntervalSeconds,
    maxAttempts: defaultMaxAttempts,
  );

  final int intervalSeconds;
  final int maxAttempts;
  final int ringTimeoutSeconds;

  bool get isValid =>
      validateInterval(intervalSeconds) == null &&
      validateMaxAttempts(maxAttempts) == null &&
      validateRingTimeout(ringTimeoutSeconds) == null;

  RetryPolicy copyWith({
    int? intervalSeconds,
    int? maxAttempts,
    int? ringTimeoutSeconds,
  }) {
    return RetryPolicy(
      intervalSeconds: intervalSeconds ?? this.intervalSeconds,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      ringTimeoutSeconds: ringTimeoutSeconds ?? this.ringTimeoutSeconds,
    );
  }

  /// Returns an error message, or null if [seconds] is allowed.
  static String? validateInterval(int? seconds) {
    if (seconds == null) return 'Enter a number of seconds';
    if (seconds < minIntervalSeconds || seconds > maxIntervalSeconds) {
      return 'Must be $minIntervalSeconds–$maxIntervalSeconds seconds';
    }
    return null;
  }

  /// Returns an error message, or null if [attempts] is allowed.
  static String? validateMaxAttempts(int? attempts) {
    if (attempts == null) return 'Enter a number of attempts';
    if (attempts < minAttempts || attempts > maxAttemptsLimit) {
      return 'Must be $minAttempts–$maxAttemptsLimit attempts';
    }
    return null;
  }

  /// Returns an error message, or null if [seconds] is allowed.
  static String? validateRingTimeout(int? seconds) {
    if (seconds == null) return 'Enter a number of seconds';
    if (seconds < minRingTimeoutSeconds || seconds > maxRingTimeoutSeconds) {
      return 'Must be $minRingTimeoutSeconds–$maxRingTimeoutSeconds seconds';
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RetryPolicy &&
        other.intervalSeconds == intervalSeconds &&
        other.maxAttempts == maxAttempts &&
        other.ringTimeoutSeconds == ringTimeoutSeconds;
  }

  @override
  int get hashCode =>
      Object.hash(intervalSeconds, maxAttempts, ringTimeoutSeconds);
}
