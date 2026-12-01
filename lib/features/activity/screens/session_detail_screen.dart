import 'package:flutter/material.dart';

import '../../../core/models/session_record.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/studio_card.dart';
import '../../session/widgets/attempt_timeline.dart';
import '../../targets/controllers/targets_controller.dart';
import '../../targets/widgets/target_editor_sheet.dart';
import '../widgets/session_tile.dart';

/// Detailed breakdown of one finished session.
class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({
    super.key,
    required this.session,
    required this.targets,
    required this.onCallAgain,
  });

  final SessionRecord session;
  final TargetsController targets;

  /// Puts the number back in the Dialer.
  final ValueChanged<String> onCallAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final (icon, color) = outcomeStyle(session.outcome, context);
    final saved = targets.findByNumber(session.number);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session details'),
        actions: [
          IconButton(
            tooltip: saved == null ? 'Save to Speed Dial' : 'Edit Target',
            icon: Icon(
              saved == null
                  ? Icons.bookmark_add_outlined
                  : Icons.bookmark_added_rounded,
            ),
            onPressed: () => showTargetEditorSheet(
              context,
              targets: targets,
              existing: saved,
              initialNumber: session.number,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          StudioCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.14),
                  ),
                  child: Icon(icon, size: 34, color: color),
                ),
                const SizedBox(height: 14),
                if (session.targetLabel != null) ...[
                  Text(
                    session.targetLabel!,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  formatPhoneNumber(session.number),
                  style: session.targetLabel != null
                      ? theme.textTheme.titleMedium?.copyWith(
                          color: studio.textMuted,
                        )
                      : theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    session.outcome.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  session.summary,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: studio.textMuted,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Divider(),
                ),
                Row(
                  children: [
                    _Fact(
                      label: 'Started',
                      value: formatDateTime(context, session.startedAt),
                    ),
                    _Fact(
                      label: 'Duration',
                      value: formatSeconds(session.duration.inSeconds),
                    ),
                    _Fact(
                      label: 'Calls',
                      value: '${session.callsPlaced} / ${session.maxAttempts}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AttemptTimeline(attempts: session.attempts, title: 'Attempts'),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              onCallAgain(session.number);
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.replay_rounded),
            label: const Text('REDIAL THIS NUMBER'),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: studio.textMuted),
          ),
        ],
      ),
    );
  }
}
