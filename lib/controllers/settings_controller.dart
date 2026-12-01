import 'package:flutter/foundation.dart';

import '../models/retry_policy.dart';
import '../services/call_service.dart';
import '../services/settings_service.dart';

/// User preferences shared by all tabs, plus the "default Phone app" status.
class SettingsController extends ChangeNotifier {
  SettingsController(this._settings, this._calls);

  final SettingsService _settings;
  final CallService _calls;

  bool loaded = false;
  RetryPolicy policy = RetryPolicy.defaults;
  bool rememberNumber = false;
  String? lastNumber;
  bool saveHistory = true;
  bool onboardingDone = false;
  bool isDefaultDialer = false;

  Future<void> load() async {
    final settings = await _settings.load();
    policy = settings.policy;
    rememberNumber = settings.rememberNumber;
    lastNumber = settings.lastNumber;
    saveHistory = settings.saveHistory;
    onboardingDone = settings.onboardingDone;
    isDefaultDialer = await _calls.isDefaultDialer();
    loaded = true;
    notifyListeners();
  }

  void updatePolicy(RetryPolicy value) {
    policy = value;
    notifyListeners();
    _settings.savePolicy(value);
  }

  void setRememberNumber(bool value, {String? currentNumber}) {
    rememberNumber = value;
    lastNumber = value ? currentNumber : null;
    notifyListeners();
    _settings.saveNumberPreference(remember: value, number: currentNumber);
  }

  /// Called when a session starts; stores the number only if remembering.
  void onSessionStarted(String number) {
    if (!rememberNumber) return;
    lastNumber = number;
    _settings.saveNumberPreference(remember: true, number: number);
  }

  void setSaveHistory(bool value) {
    saveHistory = value;
    notifyListeners();
    _settings.setSaveHistory(value);
  }

  Future<void> setOnboardingDone(bool value) async {
    onboardingDone = value;
    notifyListeners();
    await _settings.setOnboardingDone(value);
  }

  Future<void> refreshDefaultDialer() async {
    final value = await _calls.isDefaultDialer();
    if (value == isDefaultDialer) return;
    isDefaultDialer = value;
    notifyListeners();
  }

  Future<bool> requestDefaultDialer() async {
    isDefaultDialer = await _calls.requestDefaultDialer();
    notifyListeners();
    return isDefaultDialer;
  }

  Future<void> openDefaultAppsSettings() => _calls.openDefaultAppsSettings();
}
