import 'package:flutter/material.dart';

import '../models/call_attempt.dart';
import '../models/call_state.dart';
import 'card_title.dart';

/// Attempts of the current session, newest first.
class AttemptHistory extends StatelessWidget {
  const AttemptHistory({
    super.key,
    required this.attempts,
    this.title = 'This session',
  });

  final List<CallAttempt> attempts;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardTitle(icon: Icons.history_rounded, title: title),
            const SizedBox(height: 8),
            for (final attempt in attempts.reversed) _AttemptTile(attempt),
          ],
        ),
      ),
    );
  }
}

class _AttemptTile extends StatelessWidget {
  const _AttemptTile(this.attempt);

  final CallAttempt attempt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color) = _style(theme.colorScheme);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        foregroundColor: color,
        child: Icon(icon, size: 20),
      ),
      title: Text(attempt.displayResult),
      subtitle: Text(_timeRange(context)),
      trailing: Text(
        '#${attempt.attemptNumber}',
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  (IconData, Color) _style(ColorScheme colors) {
    if (attempt.endedAt == null) {
      return (Icons.phone_forwarded_rounded, colors.tertiary);
    }
    if (attempt.displayResult == CallAttempt.busy) {
      return (Icons.do_not_disturb_on_rounded, colors.tertiary);
    }
    switch (attempt.finalState) {
      case CallState.active:
        return (Icons.call_rounded, colors.primary);
      case CallState.failed:
        return (Icons.error_outline_rounded, colors.error);
      default:
        return (Icons.call_missed_outgoing_rounded, colors.onSurfaceVariant);
    }
  }

  String _timeRange(BuildContext context) {
    final start = TimeOfDay.fromDateTime(attempt.startedAt).format(context);
    final end = attempt.endedAt;
    if (end == null) return 'Started $start';
    return '$start – ${TimeOfDay.fromDateTime(end).format(context)}';
  }
}
