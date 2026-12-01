import 'package:auto_redial/core/models/retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RetryPolicy policy(int interval, int attempts) =>
      RetryPolicy(intervalSeconds: interval, maxAttempts: attempts);

  test('defaults are 20 seconds and 20 attempts', () {
    expect(RetryPolicy.defaults.intervalSeconds, 20);
    expect(RetryPolicy.defaults.maxAttempts, 20);
    expect(RetryPolicy.defaults.isValid, isTrue);
  });

  test('accepts boundary values', () {
    expect(policy(5, 1).isValid, isTrue);
    expect(policy(300, 100).isValid, isTrue);
  });

  test('rejects interval outside 5–300 seconds', () {
    expect(policy(4, 5).isValid, isFalse);
    expect(policy(301, 5).isValid, isFalse);
    expect(RetryPolicy.validateInterval(null), isNotNull);
  });

  test('rejects attempts outside 1–100', () {
    expect(policy(20, 0).isValid, isFalse);
    expect(policy(20, 101).isValid, isFalse);
    expect(policy(20, -1).isValid, isFalse);
    expect(RetryPolicy.validateMaxAttempts(null), isNotNull);
  });

  test('ring timeout must be 5–120 seconds', () {
    RetryPolicy withRing(int seconds) => RetryPolicy(
      intervalSeconds: 20,
      maxAttempts: 5,
      ringTimeoutSeconds: seconds,
    );
    expect(RetryPolicy.defaults.ringTimeoutSeconds, 30);
    expect(withRing(5).isValid, isTrue);
    expect(withRing(120).isValid, isTrue);
    expect(withRing(4).isValid, isFalse);
    expect(withRing(121).isValid, isFalse);
  });
}
