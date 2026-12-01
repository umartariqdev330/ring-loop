import 'package:flutter/foundation.dart';

import '../../../core/models/session_record.dart';
import '../../../core/services/history_service.dart';

/// Totals shown on the Activity dashboard.
class HistoryStats {
  const HistoryStats({
    required this.sessions,
    required this.connected,
    required this.completed,
    required this.stoppedOrError,
    required this.callsPlaced,
    required this.averageCallsToConnect,
  });

  final int sessions;
  final int connected;
  final int completed;
  final int stoppedOrError;
  final int callsPlaced;

  /// Null until at least one session connected.
  final double? averageCallsToConnect;

  /// 0–100, or null when there are no sessions.
  int? get successRate =>
      sessions == 0 ? null : (connected * 100 / sessions).round();

  factory HistoryStats.of(List<SessionRecord> sessions) {
    final connected = sessions
        .where((s) => s.outcome == SessionOutcome.connected)
        .toList();
    final completed = sessions
        .where((s) => s.outcome == SessionOutcome.completed)
        .length;
    final stoppedOrError = sessions.length - connected.length - completed;
    final calls = sessions.fold<int>(0, (sum, s) => sum + s.callsPlaced);
    final callsToConnect = connected.fold<int>(
      0,
      (sum, s) => sum + s.callsPlaced,
    );
    return HistoryStats(
      sessions: sessions.length,
      connected: connected.length,
      completed: completed,
      stoppedOrError: stoppedOrError,
      callsPlaced: calls,
      averageCallsToConnect: connected.isEmpty
          ? null
          : callsToConnect / connected.length,
    );
  }
}

/// Finished sessions, newest first.
class HistoryController extends ChangeNotifier {
  HistoryController(this._service);

  final HistoryService _service;
  List<SessionRecord> _sessions = [];

  List<SessionRecord> get sessions => List.unmodifiable(_sessions);

  HistoryStats get stats => HistoryStats.of(_sessions);

  /// Up to [limit] distinct numbers, most recent first.
  List<String> recentNumbers({int limit = 5}) {
    final seen = <String>{};
    for (final session in _sessions) {
      if (seen.length == limit) break;
      seen.add(session.number);
    }
    return seen.toList();
  }

  /// Filters sessions by [query] (matching number or label) and [outcome].
  List<SessionRecord> filtered({String query = '', SessionOutcome? outcome}) {
    final q = query.trim().toLowerCase();
    return _sessions.where((s) {
      if (outcome != null && s.outcome != outcome) return false;
      if (q.isEmpty) return true;
      final labelMatch = s.targetLabel?.toLowerCase().contains(q) ?? false;
      final numberMatch = s.number.toLowerCase().contains(q);
      return labelMatch || numberMatch;
    }).toList();
  }

  Future<void> load() async {
    _sessions = await _service.load();
    notifyListeners();
  }

  Future<void> add(SessionRecord record) async {
    _sessions = [
      record,
      ..._sessions,
    ].take(HistoryService.maxSessions).toList();
    notifyListeners();
    await _service.save(_sessions);
  }

  Future<void> clear() async {
    _sessions = [];
    notifyListeners();
    await _service.clear();
  }
}
