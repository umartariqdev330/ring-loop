import 'package:flutter/material.dart';

import '../../../core/models/call_attempt.dart';
import '../../../core/models/call_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/studio_card.dart';

/// Vertical attempt timeline for live and historical sessions, newest first.
class AttemptTimeline extends StatelessWidget {
  const AttemptTimeline({
    super.key,
    required this.attempts,
    this.title = 'Attempt log',
  });

  final List<CallAttempt> attempts;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) return const SizedBox.shrink();
    final ordered = attempts.reversed.toList();

    return StudioCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudioSectionHeader(
            title: title,
            icon: Icons.timeline_rounded,
            trailing: Text(
              '${attempts.length} ${attempts.length == 1 ? 'call' : 'calls'}',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: context.studio.textMuted),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < ordered.length; i++)
            _TimelineRow(
              attempt: ordered[i],
              isFirst: i == 0,
              isLast: i == ordered.length - 1,
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.attempt,
    required this.isFirst,
    required this.isLast,
  });

  final CallAttempt attempt;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final (icon, color) = _style(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.14),
                  ),
                  child: Icon(icon, size: 15, color: color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: studio.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attempt.displayResult,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isFirst
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: studio.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _timeRange(context),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: studio.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: studio.surfaceAlt,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#${attempt.attemptNumber}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: studio.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color) _style(BuildContext context) {
    final studio = context.studio;
    final colors = Theme.of(context).colorScheme;
    if (attempt.endedAt == null) {
      return (Icons.phone_forwarded_rounded, colors.primary);
    }
    if (attempt.displayResult == CallAttempt.busy) {
      return (Icons.do_not_disturb_on_rounded, studio.warning);
    }
    switch (attempt.finalState) {
      case CallState.active:
        return (Icons.check_rounded, studio.success);
      case CallState.failed:
        return (Icons.error_outline_rounded, studio.danger);
      default:
        return (Icons.call_missed_outgoing_rounded, studio.textMuted);
    }
  }

  String _timeRange(BuildContext context) {
    final start = TimeOfDay.fromDateTime(attempt.startedAt).format(context);
    final end = attempt.endedAt;
    if (end == null) return 'Started $start';
    return '$start – ${TimeOfDay.fromDateTime(end).format(context)}';
  }
}
