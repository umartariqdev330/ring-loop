import 'package:flutter/material.dart';

import '../../../core/models/auto_redial_state.dart';
import '../../../core/models/call_state.dart';
import '../../../core/theme/app_theme.dart';

/// Centerpiece animated indicator for the Live Session screen.
class OrbitalCountdown extends StatelessWidget {
  const OrbitalCountdown({
    super.key,
    required this.state,
    required this.retryIntervalSeconds,
  });

  final AutoRedialState state;
  final int retryIntervalSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final color = _accentColor(context);
    final seconds = state.secondsUntilRetry;

    return SizedBox(
      width: 196,
      height: 196,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer subtle track ring
          Container(
            width: 196,
            height: 196,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.06),
              border: Border.all(
                color: color.withValues(alpha: 0.16),
                width: 1.5,
              ),
            ),
          ),
          if (seconds != null) ...[
            SizedBox(
              width: 174,
              height: 174,
              child: CircularProgressIndicator(
                value: retryIntervalSeconds > 0
                    ? seconds / retryIntervalSeconds
                    : null,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: 0.14),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$seconds',
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: studio.textPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'SEC TO NEXT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: studio.textMuted,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ] else if (state.status == AutoRedialStatus.calling ||
              state.status == AutoRedialStatus.starting) ...[
            _PulseRing(color: color),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  state.callState == CallState.dialing
                      ? Icons.ring_volume_rounded
                      : Icons.phone_in_talk_rounded,
                  size: 46,
                  color: color,
                ),
                const SizedBox(height: 8),
                Text(
                  state.callState == CallState.dialing
                      ? 'RINGING'
                      : 'DIALING',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
              ),
              child: Icon(_outcomeIcon, size: 58, color: color),
            ),
          ],
        ],
      ),
    );
  }

  Color _accentColor(BuildContext context) {
    final studio = context.studio;
    final primary = Theme.of(context).colorScheme.primary;
    switch (state.status) {
      case AutoRedialStatus.connected:
        return studio.success;
      case AutoRedialStatus.error:
        return studio.danger;
      case AutoRedialStatus.waitingForRetry:
        return studio.warning;
      case AutoRedialStatus.calling:
      case AutoRedialStatus.starting:
        return primary;
      case AutoRedialStatus.stopped:
      case AutoRedialStatus.completed:
      case AutoRedialStatus.idle:
        return studio.textMuted;
    }
  }

  IconData get _outcomeIcon {
    switch (state.status) {
      case AutoRedialStatus.connected:
        return Icons.check_rounded;
      case AutoRedialStatus.completed:
        return Icons.flag_rounded;
      case AutoRedialStatus.stopped:
        return Icons.stop_rounded;
      case AutoRedialStatus.error:
        return Icons.error_outline_rounded;
      default:
        return Icons.phone_rounded;
    }
  }
}

class _PulseRing extends StatefulWidget {
  const _PulseRing({required this.color});

  final Color color;

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final size = 128 + (56 * t);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.color.withValues(alpha: (1 - t) * 0.45),
              width: 3,
            ),
          ),
        );
      },
    );
  }
}
