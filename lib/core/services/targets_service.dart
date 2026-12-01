import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_target.dart';

/// Persists saved speed-dial targets strictly on-device.
class TargetsService {
  static const _key = 'saved_targets_v1';
  static const int maxTargets = 50;

  Future<List<SavedTarget>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => SavedTarget.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> save(List<SavedTarget> targets) async {
    final prefs = await SharedPreferences.getInstance();
    final kept = targets.take(maxTargets).map((t) => t.toJson()).toList();
    await prefs.setString(_key, jsonEncode(kept));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
