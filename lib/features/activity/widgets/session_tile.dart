import 'package:flutter/material.dart';

import '../../../core/models/session_record.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/studio_card.dart';

/// Icon and colour for each session outcome, shared by list and detail views.
(IconData, Color) outcomeStyle(SessionOutcome outcome, BuildContext context) {
  final studio = context.studio;
  switch (outcome) {
    case SessionOutcome.connected:
      return (Icons.check_circle_rounded, studio.success);
    case SessionOutcome.completed:
      return (Icons.phone_missed_rounded, studio.warning);
    case SessionOutcome.stopped:
      return (Icons.stop_circle_outlined, studio.textMuted);
    case SessionOutcome.error:
      return (Icons.error_outline_rounded, studio.danger);
  }
}

/// A finished session row in the Activity Hub.
class SessionTile extends StatelessWidget {
  const SessionTile({super.key, required this.session, required this.onTap});

  final SessionRecord session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final (icon, color) = outcomeStyle(session.outcome, context);
    final calls = session.callsPlaced == 1
        ? '1 call'
        : '${session.callsPlaced} calls';

    return StudioCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      radius: 18,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.targetLabel ?? formatPhoneNumber(session.number),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  session.targetLabel != null
                      ? '${formatPhoneNumber(session.number)} · $calls'
                      : '${formatDateTime(context, session.startedAt)} · $calls',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: studio.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              session.outcome.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: studio.textMuted, size: 20),
        ],
      ),
    );
  }
}
