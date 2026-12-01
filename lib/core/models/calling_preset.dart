import 'package:flutter/material.dart';

import 'retry_policy.dart';

/// Curated, bounded redialing rhythms selectable in one tap.
class CallingPreset {
  const CallingPreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.policy,
  });

  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final RetryPolicy policy;

  static const CallingPreset fast = CallingPreset(
    id: 'fast',
    name: 'Fast Retry',
    subtitle: 'Short waits for busy hotlines & drops',
    icon: Icons.bolt_rounded,
    policy: RetryPolicy(
      intervalSeconds: 10,
      maxAttempts: 25,
      ringTimeoutSeconds: 20,
    ),
  );

  static const CallingPreset balanced = CallingPreset(
    id: 'balanced',
    name: 'Balanced',
    subtitle: 'Steady default cadence for everyday use',
    icon: Icons.autorenew_rounded,
    policy: RetryPolicy.defaults,
  );

  static const CallingPreset patient = CallingPreset(
    id: 'patient',
    name: 'Patient',
    subtitle: 'Longer pauses for clinics & offices',
    icon: Icons.spa_rounded,
    policy: RetryPolicy(
      intervalSeconds: 45,
      maxAttempts: 12,
      ringTimeoutSeconds: 35,
    ),
  );

  static const List<CallingPreset> builtIn = [fast, balanced, patient];

  /// Returns the built-in preset matching [policy], or null if custom.
  static CallingPreset? matchPolicy(RetryPolicy policy) {
    for (final preset in builtIn) {
      if (preset.policy == policy) return preset;
    }
    return null;
  }

  /// Looks up a built-in preset by [id], or returns null.
  static CallingPreset? byId(String? id) {
    if (id == null) return null;
    for (final preset in builtIn) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}
