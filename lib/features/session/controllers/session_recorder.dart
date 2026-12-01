import '../../../core/models/session_record.dart';
import '../../activity/controllers/history_controller.dart';
import 'auto_redial_controller.dart';

/// Saves each finished auto-redial session to the history, when enabled.
class SessionRecorder {
  SessionRecorder({
    required AutoRedialController redial,
    required HistoryController history,
    required bool Function() isEnabled,
  }) : _redial = redial,
       _history = history,
       _isEnabled = isEnabled {
    _redial.addListener(_onStateChanged);
  }

  final AutoRedialController _redial;
  final HistoryController _history;
  final bool Function() _isEnabled;

  bool _wasRunning = false;
  DateTime? _startedAt;

  void _onStateChanged() {
    final state = _redial.state;
    if (state.isRunning && !_wasRunning) {
      _startedAt = DateTime.now();
    } else if (!state.isRunning && _wasRunning && _isEnabled()) {
      final record = SessionRecord.fromFinishedState(
        state,
        startedAt: _startedAt ?? DateTime.now(),
      );
      if (record != null) _history.add(record);
    }
    _wasRunning = state.isRunning;
  }

  void dispose() => _redial.removeListener(_onStateChanged);
}
