import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/session_record.dart';

/// Stores finished sessions on this device only (never uploaded).
class HistoryService {
  static const _key = 'session_history_v1';

  /// Older sessions beyond this are dropped.
  static const maxSessions = 200;

  Future<List<SessionRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => SessionRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return []; // Corrupt or outdated data: start fresh rather than crash.
    }
  }

  Future<void> save(List<SessionRecord> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final kept = sessions.take(maxSessions).map((s) => s.toJson()).toList();
    await prefs.setString(_key, jsonEncode(kept));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
