import 'package:flutter/material.dart';

import '../models/session_record.dart';
import '../utils/format_utils.dart';
import '../utils/phone_number_utils.dart';

/// Icon and colour for each session outcome, shared by list and detail views.
(IconData, Color) outcomeStyle(SessionOutcome outcome, ColorScheme colors) {
  switch (outcome) {
    case SessionOutcome.connected:
      return (Icons.call_rounded, colors.primary);
    case SessionOutcome.completed:
      return (Icons.phone_missed_rounded, colors.tertiary);
    case SessionOutcome.stopped:
      return (Icons.stop_circle_outlined, colors.onSurfaceVariant);
    case SessionOutcome.error:
      return (Icons.error_outline_rounded, colors.error);
  }
}

/// A finished session in the Activity list.
class SessionTile extends StatelessWidget {
  const SessionTile({super.key, required this.session, required this.onTap});

  final SessionRecord session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color) = outcomeStyle(session.outcome, theme.colorScheme);
    final calls = session.callsPlaced == 1
        ? '1 call'
        : '${session.callsPlaced} calls';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          foregroundColor: color,
          child: Icon(icon),
        ),
        title: Text(
          formatPhoneNumber(session.number),
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          '${formatDateTime(context, session.startedAt)} · $calls',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              session.outcome.label,
              style: theme.textTheme.labelLarge?.copyWith(color: color),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
