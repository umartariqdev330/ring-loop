import 'package:flutter/material.dart';

import '../../../core/models/auto_redial_state.dart';
import '../../../core/models/call_state.dart';
import '../../../core/models/retry_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/studio_card.dart';
import '../controllers/auto_redial_controller.dart';
import '../widgets/attempt_timeline.dart';
import '../widgets/orbital_countdown.dart';

/// Full-screen Live Session monitor and Session Summary view.
class LiveSessionScreen extends StatelessWidget {
  const LiveSessionScreen({
    super.key,
    required this.redial,
    required this.policy,
    required this.onRedialAgain,
  });

  final AutoRedialController redial;
  final RetryPolicy policy;
  final VoidCallback onRedialAgain;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: redial,
      builder: (context, _) {
        final state = redial.state;
        final theme = Theme.of(context);
        final studio = context.studio;
        final isRunning = state.isRunning;
        final isWaiting = state.status == AutoRedialStatus.waitingForRetry;

        return PopScope(
          canPop: !isRunning,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && isRunning) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Press Stop Session to end auto-redial.'),
                ),
              );
            }
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !isRunning,
              title: Text(isRunning ? 'Live Session' : 'Session Summary'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: _StatusPill(state: state),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                StudioCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    children: [
                      if (state.targetLabel != null) ...[
                        Text(
                          state.targetLabel!,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        formatPhoneNumber(state.targetNumber),
                        style: state.targetLabel != null
                            ? theme.textTheme.titleMedium?.copyWith(
                                color: studio.textMuted,
                              )
                            : theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      OrbitalCountdown(
                        state: state,
                        retryIntervalSeconds: policy.intervalSeconds,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        state.statusMessage.replaceAll('\n', ' '),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (state.status == AutoRedialStatus.calling &&
                          state.callState == CallState.dialing) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Auto-cuts after ${formatSeconds(policy.ringTimeoutSeconds)} if unanswered',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: studio.textMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                      _ProgressStrip(
                        current: state.currentAttempt,
                        max: state.maxAttempts,
                        intervalSeconds: policy.intervalSeconds,
                      ),
                    ],
                  ),
                ),
                if (state.attempts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  AttemptTimeline(
                    attempts: state.attempts,
                    title: 'This session',
                  ),
                ],
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: isRunning
                    ? Row(
                        children: [
                          if (isWaiting) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: redial.callNow,
                                icon: const Icon(Icons.phone_forwarded_rounded),
                                label: const Text('Call Now'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(56),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: redial.stop,
                              style: FilledButton.styleFrom(
                                backgroundColor: studio.danger,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.stop_rounded),
                              label: const Text('STOP SESSION'),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(56),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text('Done'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: onRedialAgain,
                              icon: const Icon(Icons.replay_rounded),
                              label: const Text('REDIAL AGAIN'),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.state});

  final AutoRedialState state;

  @override
  Widget build(BuildContext context) {
    final studio = context.studio;
    final primary = Theme.of(context).colorScheme.primary;
    final (label, color) = switch (state.status) {
      AutoRedialStatus.idle => ('READY', studio.textMuted),
      AutoRedialStatus.starting => ('STARTING', primary),
      AutoRedialStatus.calling => (
        state.callState == CallState.dialing ? 'RINGING' : 'CALLING',
        primary,
      ),
      AutoRedialStatus.waitingForRetry => ('WAITING', studio.warning),
      AutoRedialStatus.connected => ('CONNECTED', studio.success),
      AutoRedialStatus.completed => ('FINISHED', studio.textMuted),
      AutoRedialStatus.stopped => ('STOPPED', studio.textMuted),
      AutoRedialStatus.error => ('PROBLEM', studio.danger),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({
    required this.current,
    required this.max,
    required this.intervalSeconds,
  });

  final int current;
  final int max;
  final int intervalSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final ratio = max > 0 ? (current / max).clamp(0.0, 1.0) : 0.0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Attempt $current of $max',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Wait ${formatSecondsCompact(intervalSeconds)}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: studio.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: studio.surfaceAlt,
          ),
        ),
      ],
    );
  }
}
