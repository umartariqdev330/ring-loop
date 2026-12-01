import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/retry_policy.dart';

/// Saved user preferences. Stored locally on the device only.
class AppSettings {
  const AppSettings({
    required this.policy,
    required this.rememberNumber,
    this.lastNumber,
    required this.saveHistory,
    required this.onboardingDone,
    required this.themeMode,
    required this.hapticsEnabled,
  });

  final RetryPolicy policy;
  final bool rememberNumber;
  final String? lastNumber;
  final bool saveHistory;
  final bool onboardingDone;
  final ThemeMode themeMode;
  final bool hapticsEnabled;
}

class SettingsService {
  static const _intervalKey = 'retry_interval_seconds';
  static const _attemptsKey = 'max_attempts';
  static const _ringTimeoutKey = 'ring_timeout_seconds';
  static const _rememberKey = 'remember_number';
  static const _lastNumberKey = 'last_number';
  static const _saveHistoryKey = 'save_history';
  static const _onboardingKey = 'onboarding_done';
  static const _themeModeKey = 'theme_mode';
  static const _hapticsKey = 'haptics_enabled';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final interval =
        prefs.getInt(_intervalKey) ?? RetryPolicy.defaultIntervalSeconds;
    final attempts =
        prefs.getInt(_attemptsKey) ?? RetryPolicy.defaultMaxAttempts;
    final ringTimeout =
        prefs.getInt(_ringTimeoutKey) ?? RetryPolicy.defaultRingTimeoutSeconds;
    var policy = RetryPolicy(
      intervalSeconds: interval,
      maxAttempts: attempts,
      ringTimeoutSeconds: ringTimeout,
    );
    if (!policy.isValid) policy = RetryPolicy.defaults;

    final remember = prefs.getBool(_rememberKey) ?? false;
    final themeRaw = prefs.getString(_themeModeKey);
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == themeRaw,
      orElse: () => ThemeMode.system,
    );

    return AppSettings(
      policy: policy,
      rememberNumber: remember,
      lastNumber: remember ? prefs.getString(_lastNumberKey) : null,
      saveHistory: prefs.getBool(_saveHistoryKey) ?? true,
      onboardingDone: prefs.getBool(_onboardingKey) ?? false,
      themeMode: themeMode,
      hapticsEnabled: prefs.getBool(_hapticsKey) ?? true,
    );
  }

  Future<void> savePolicy(RetryPolicy policy) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_intervalKey, policy.intervalSeconds);
    await prefs.setInt(_attemptsKey, policy.maxAttempts);
    await prefs.setInt(_ringTimeoutKey, policy.ringTimeoutSeconds);
  }

  /// Saves [number] only when remembering is enabled; otherwise removes it.
  Future<void> saveNumberPreference({
    required bool remember,
    String? number,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, remember);
    if (remember && number != null) {
      await prefs.setString(_lastNumberKey, number);
    } else if (!remember) {
      await prefs.remove(_lastNumberKey);
    }
  }

  Future<void> setSaveHistory(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_saveHistoryKey, value);
  }

  Future<void> setOnboardingDone(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, value);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }

  Future<void> setHapticsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticsKey, value);
  }
}
