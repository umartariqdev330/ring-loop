import 'package:flutter/material.dart';

import '../models/session_record.dart';
import '../utils/format_utils.dart';
import '../utils/phone_number_utils.dart';
import '../widgets/attempt_history.dart';
import '../widgets/session_tile.dart';

/// Everything about one finished session.
class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({
    super.key,
    required this.session,
    required this.onCallAgain,
  });

  final SessionRecord session;

  /// Puts the number back in the Dialer.
  final ValueChanged<String> onCallAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (icon, color) = outcomeStyle(session.outcome, colors);

    return Scaffold(
      appBar: AppBar(title: const Text('Session details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: color.withValues(alpha: 0.15),
                    foregroundColor: color,
                    child: Icon(icon, size: 36),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    formatPhoneNumber(session.number),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    session.outcome.label,
                    style: theme.textTheme.titleMedium?.copyWith(color: color),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    session.summary,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const Divider(height: 32),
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
                        value:
                            '${session.callsPlaced} / ${session.maxAttempts}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AttemptHistory(attempts: session.attempts, title: 'Attempts'),
          const SizedBox(height: 24),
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
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
