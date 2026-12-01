import 'package:flutter/material.dart';

import '../models/auto_redial_state.dart';
import '../models/call_state.dart';

/// Large status panel at the top of the screen.
class StatusCard extends StatelessWidget {
  const StatusCard({
    super.key,
    required this.state,
    required this.retryIntervalSeconds,
  });

  final AutoRedialState state;

  /// Full retry interval, used to draw the countdown ring.
  final int retryIntervalSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (background, foreground) = _palette(colors);
    final details = <String>[
      if (state.status == AutoRedialStatus.calling &&
          state.callState == CallState.dialing)
        'Not answered yet. It will be cut automatically if nobody answers.',
      if (state.secondsUntilRetry != null)
        'Next call in ${state.secondsUntilRetry} s',
    ];

    return Semantics(
      liveRegion: true,
      label: [
        'Status',
        state.statusMessage,
        ...details,
        if (state.currentAttempt > 0)
          'Attempt ${state.currentAttempt} of ${state.maxAttempts}',
      ].join('. '),
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [background, Color.lerp(background, colors.surface, 0.35)!],
          ),
        ),
        child: Row(
          children: [
            _Indicator(
              state: state,
              retryIntervalSeconds: retryIntervalSeconds,
              color: foreground,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.statusMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                  for (final line in details)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        line,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: foreground.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  if (state.currentAttempt > 0) ...[
                    const SizedBox(height: 12),
                    _AttemptChip(
                      current: state.currentAttempt,
                      max: state.maxAttempts,
                      color: foreground,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _title {
    switch (state.status) {
      case AutoRedialStatus.idle:
        return 'Ready';
      case AutoRedialStatus.starting:
        return 'Starting';
      case AutoRedialStatus.calling:
        return state.callState == CallState.dialing ? 'Ringing' : 'Calling';
      case AutoRedialStatus.waitingForRetry:
        return 'Waiting';
      case AutoRedialStatus.connected:
        return 'Connected';
      case AutoRedialStatus.stopped:
        return 'Stopped';
      case AutoRedialStatus.completed:
        return 'Finished';
      case AutoRedialStatus.error:
        return 'Problem';
    }
  }

  (Color, Color) _palette(ColorScheme colors) {
    switch (state.status) {
      case AutoRedialStatus.connected:
        return (colors.primaryContainer, colors.onPrimaryContainer);
      case AutoRedialStatus.error:
        return (colors.errorContainer, colors.onErrorContainer);
      case AutoRedialStatus.calling:
      case AutoRedialStatus.starting:
      case AutoRedialStatus.waitingForRetry:
        return (colors.tertiaryContainer, colors.onTertiaryContainer);
      case AutoRedialStatus.idle:
      case AutoRedialStatus.stopped:
      case AutoRedialStatus.completed:
        return (colors.secondaryContainer, colors.onSecondaryContainer);
    }
  }
}

/// Countdown ring, pulsing phone, or a result icon.
class _Indicator extends StatelessWidget {
  const _Indicator({
    required this.state,
    required this.retryIntervalSeconds,
    required this.color,
  });

  final AutoRedialState state;
  final int retryIntervalSeconds;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final seconds = state.secondsUntilRetry;
    final Widget child;
    if (seconds != null) {
      child = Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: retryIntervalSeconds > 0
                  ? seconds / retryIntervalSeconds
                  : null,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
          Text(
            '$seconds',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    } else if (state.status == AutoRedialStatus.calling ||
        state.status == AutoRedialStatus.starting) {
      child = _PulsingIcon(icon: Icons.phone_in_talk_rounded, color: color);
    } else {
      child = Icon(_resultIcon, size: 44, color: color);
    }

    return Container(
      width: 84,
      height: 84,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.08),
      ),
      child: Center(child: child),
    );
  }

  IconData get _resultIcon {
    switch (state.status) {
      case AutoRedialStatus.connected:
        return Icons.check_circle_rounded;
      case AutoRedialStatus.stopped:
        return Icons.stop_circle_rounded;
      case AutoRedialStatus.completed:
        return Icons.flag_rounded;
      case AutoRedialStatus.error:
        return Icons.error_rounded;
      default:
        return Icons.phone_rounded;
    }
  }
}

class _PulsingIcon extends StatefulWidget {
  const _PulsingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(
        begin: 0.85,
        end: 1.1,
      ).animate(CurvedAnimation(parent: _animation, curve: Curves.easeInOut)),
      child: Icon(widget.icon, size: 42, color: widget.color),
    );
  }
}

class _AttemptChip extends StatelessWidget {
  const _AttemptChip({
    required this.current,
    required this.max,
    required this.color,
  });

  final int current;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: color.withValues(alpha: 0.12),
      ),
      child: Text(
        'Attempt $current / $max',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
      ),
    );
  }
}
