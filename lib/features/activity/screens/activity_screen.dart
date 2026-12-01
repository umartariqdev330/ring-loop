import 'package:flutter/material.dart';

import '../../../core/models/session_record.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/studio_card.dart';
import '../../settings/controllers/settings_controller.dart';
import '../../targets/controllers/targets_controller.dart';
import '../controllers/history_controller.dart';
import '../widgets/session_tile.dart';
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

/// Activity Hub: metrics overview, outcome breakdown bar, search & filters.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    required this.history,
    required this.settings,
    required this.targets,
    required this.onCallAgain,
  });

  final HistoryController history;
  final SettingsController settings;
  final TargetsController targets;
  final ValueChanged<String> onCallAgain;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _search = TextEditingController();
  SessionOutcome? _outcomeFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.history, widget.settings]),
      builder: (context, _) {
        final allSessions = widget.history.sessions;
        final stats = widget.history.stats;
        final filtered = widget.history.filtered(
          query: _search.text,
          outcome: _outcomeFilter,
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Activity'),
            actions: [
              if (allSessions.isNotEmpty)
                IconButton(
                  tooltip: 'Clear activity',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: () => confirmClearHistory(context, widget.history),
                ),
            ],
          ),
          body: allSessions.isEmpty
              ? _EmptyState(historyEnabled: widget.settings.saveHistory)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    _StudioMetricsPanel(stats: stats),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search by name or number…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('All'),
                            selected: _outcomeFilter == null,
                            onSelected: (_) =>
                                setState(() => _outcomeFilter = null),
                          ),
                          for (final outcome in SessionOutcome.values) ...[
                            const SizedBox(width: 8),
                            FilterChip(
                              label: Text(outcome.label),
                              selected: _outcomeFilter == outcome,
                              onSelected: (_) => setState(
                                () => _outcomeFilter = _outcomeFilter == outcome
                                    ? null
                                    : outcome,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    StudioSectionHeader(
                      title: 'Sessions',
                      icon: Icons.history_rounded,
                      trailing: Text(
                        '${filtered.length}',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: context.studio.textMuted),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          'No matching sessions found.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.studio.textMuted),
                        ),
                      )
                    else
                      for (final session in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SessionTile(
                            session: session,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SessionDetailScreen(
                                  session: session,
                                  targets: widget.targets,
                                  onCallAgain: widget.onCallAgain,
                                ),
                              ),
                            ),
                          ),
                        ),
                    if (!widget.settings.saveHistory) const _HistoryOffNote(),
                  ],
                ),
        );
      },
    );
  }
}

class _StudioMetricsPanel extends StatelessWidget {
  const _StudioMetricsPanel({required this.stats});

  final HistoryStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final average = stats.averageCallsToConnect;

    return StudioCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${stats.successRate ?? 0}%',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: studio.success,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Connection success rate',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: studio.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    average == null ? '—' : average.toStringAsFixed(1),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Avg calls / answer',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: studio.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  if (stats.connected > 0)
                    Expanded(
                      flex: stats.connected,
                      child: Container(color: studio.success),
                    ),
                  if (stats.completed > 0)
                    Expanded(
                      flex: stats.completed,
                      child: Container(color: studio.warning),
                    ),
                  if (stats.stoppedOrError > 0)
                    Expanded(
                      flex: stats.stoppedOrError,
                      child: Container(color: studio.border),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _MiniMetric(label: 'Connected', value: '${stats.connected}'),
              _MiniMetric(label: 'Sessions', value: '${stats.sessions}'),
              _MiniMetric(label: 'Calls placed', value: '${stats.callsPlaced}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: studio.textMuted),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.historyEnabled});

  final bool historyEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: studio.surfaceAlt,
                border: Border.all(color: studio.border),
              ),
              child: Icon(
                historyEnabled
                    ? Icons.insights_rounded
                    : Icons.history_toggle_off_rounded,
                size: 46,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              historyEnabled ? 'No sessions yet' : 'Activity is turned off',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              historyEnabled
                  ? 'Your auto-redial sessions and connection metrics will appear here.'
                  : 'Turn on "Save activity" in Settings to keep a history of your sessions on this phone.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: studio.textMuted,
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
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Saving activity is off, so new sessions are not added.',
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.studio.textMuted),
      ),
    );
  }
}
