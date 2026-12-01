import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/studio_card.dart';

/// ON/OFF switch for "RingLoop is the default Phone app", which is needed
/// to cut unanswered calls automatically.
class PhoneAppCard extends StatelessWidget {
  const PhoneAppCard({
    super.key,
    required this.isDefaultDialer,
    required this.ringTimeoutText,
    required this.enabled,
    required this.onChanged,
  });

  final bool isDefaultDialer;
  final String ringTimeoutText;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final accent = isDefaultDialer ? studio.success : theme.colorScheme.primary;

    return StudioCard(
      color: isDefaultDialer
          ? studio.success.withValues(alpha: 0.08)
          : studio.surface,
      borderColor: isDefaultDialer
          ? studio.success.withValues(alpha: 0.3)
          : studio.border,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDefaultDialer
                    ? Icons.verified_rounded
                    : Icons.phone_android_rounded,
                color: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Default Phone app',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch(
                value: isDefaultDialer,
                onChanged: enabled ? onChanged : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isDefaultDialer
                ? 'Active · Calls unanswered within $ringTimeoutText are cut and redialed. Stops the instant someone answers.'
                : 'Paused · Android only tells the default Phone app whether a call was answered. Turn this ON to enable auto-redial.',
            style: theme.textTheme.bodyMedium?.copyWith(color: studio.textMuted),
          ),
        ],
      ),
    );
  }
}
