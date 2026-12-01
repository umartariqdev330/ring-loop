import 'package:flutter/material.dart';

import '../controllers/history_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/session_tile.dart';
import '../widgets/stat_tile.dart';
import 'session_detail_screen.dart';

/// Asks for confirmation, then deletes all saved sessions.
Future<void> confirmClearHistory(
  BuildContext context,
  HistoryController history,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.delete_sweep_rounded),
      title: const Text('Clear activity?'),
      content: const Text(
        'This removes all saved sessions from this phone. It cannot be '
        'undone. Your phone\'s own call log is not affected.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Clear'),
        ),
      ],
    ),
  );
  if (confirmed == true) await history.clear();
}

/// Dashboard of past sessions: totals plus the full list.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({
    super.key,
    required this.history,
    required this.settings,
    required this.onCallAgain,
  });

  final HistoryController history;
  final SettingsController settings;
  final ValueChanged<String> onCallAgain;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([history, settings]),
      builder: (context, _) {
        final sessions = history.sessions;
        final stats = history.stats;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Activity'),
            actions: [
              if (sessions.isNotEmpty)
                IconButton(
                  tooltip: 'Clear activity',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: () => confirmClearHistory(context, history),
                ),
            ],
          ),
          body: sessions.isEmpty
              ? _EmptyState(historyEnabled: settings.saveHistory)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    _StatsGrid(stats: stats),
                    const SizedBox(height: 24),
                    Text(
                      'Recent sessions',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    for (final session in sessions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SessionTile(
                          session: session,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SessionDetailScreen(
                                session: session,
                                onCallAgain: onCallAgain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!settings.saveHistory) const _HistoryOffNote(),
                  ],
                ),
        );
      },
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final HistoryStats stats;

  @override
  Widget build(BuildContext context) {
    final average = stats.averageCallsToConnect;
    final tiles = [
      StatTile(
        icon: Icons.verified_rounded,
        label: 'Success rate',
        value: '${stats.successRate ?? 0}%',
        highlight: true,
      ),
      StatTile(
        icon: Icons.call_rounded,
        label: 'Connected',
        value: '${stats.connected}',
      ),
      StatTile(
        icon: Icons.layers_rounded,
        label: 'Sessions',
        value: '${stats.sessions}',
      ),
      StatTile(
        icon: Icons.phone_forwarded_rounded,
        label: 'Calls placed',
        value: '${stats.callsPlaced}',
      ),
    ];

    return Column(
      children: [
        for (var row = 0; row < tiles.length; row += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(child: tiles[row]),
                const SizedBox(width: 12),
                Expanded(child: tiles[row + 1]),
              ],
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.insights_rounded),
            title: const Text('Average calls until answered'),
            trailing: Text(
              average == null ? '—' : average.toStringAsFixed(1),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.historyEnabled});

  final bool historyEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primaryContainer,
              ),
              child: Icon(
                historyEnabled
                    ? Icons.insights_rounded
                    : Icons.history_toggle_off_rounded,
                size: 56,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              historyEnabled ? 'No sessions yet' : 'Activity is turned off',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              historyEnabled
                  ? 'Your auto-redial sessions and stats will appear here.'
                  : 'Turn on "Save activity" in Settings to keep a history '
                        'of your sessions on this phone.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryOffNote extends StatelessWidget {
  const _HistoryOffNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Saving activity is off, so new sessions are not added.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
