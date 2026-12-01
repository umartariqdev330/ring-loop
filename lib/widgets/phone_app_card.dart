import 'package:flutter/material.dart';

import '../app_info.dart';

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
    final colors = theme.colorScheme;

    return Card(
      color: isDefaultDialer ? colors.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isDefaultDialer
                      ? Icons.verified_rounded
                      : Icons.phone_android_rounded,
                  color: isDefaultDialer
                      ? colors.onPrimaryContainer
                      : colors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Default Phone app',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isDefaultDialer ? colors.onPrimaryContainer : null,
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
                  ? 'ON · Calls not answered within $ringTimeoutText '
                        '(ringing, busy or "cannot be reached" messages) are '
                        'cut and redialed. Stops as soon as someone answers. '
                        'All your calls use the $appName call screen.'
                  : 'OFF · Auto-redial is paused. Android only tells the '
                        'default Phone app whether a call was answered, so turn '
                        'this ON to start auto-redial.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDefaultDialer
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
