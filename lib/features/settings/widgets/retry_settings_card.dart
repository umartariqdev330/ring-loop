import 'package:flutter/material.dart';

import '../../../core/models/retry_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/studio_card.dart';

/// Retry interval, attempt limit and auto-cut time, each as a slider.
class RetrySettingsCard extends StatelessWidget {
  const RetrySettingsCard({
    super.key,
    required this.policy,
    required this.enabled,
    required this.onChanged,
  });

  final RetryPolicy policy;
  final bool enabled;
  final ValueChanged<RetryPolicy> onChanged;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StudioSectionHeader(
            title: 'Retry settings',
            icon: Icons.tune_rounded,
          ),
          _SliderSetting(
            icon: Icons.timer_outlined,
            label: 'Wait between calls',
            value: policy.intervalSeconds,
            min: RetryPolicy.minIntervalSeconds,
            max: RetryPolicy.maxIntervalSeconds,
            step: 5,
            format: formatSeconds,
            enabled: enabled,
            onChanged: (v) => onChanged(policy.copyWith(intervalSeconds: v)),
          ),
          _SliderSetting(
            icon: Icons.repeat_rounded,
            label: 'Maximum attempts',
            value: policy.maxAttempts,
            min: RetryPolicy.minAttempts,
            max: RetryPolicy.maxAttemptsLimit,
            step: 1,
            format: (v) => v == 1 ? '1 call' : '$v calls',
            enabled: enabled,
            onChanged: (v) => onChanged(policy.copyWith(maxAttempts: v)),
          ),
          _SliderSetting(
            icon: Icons.call_end_rounded,
            label: 'Cut unanswered call after',
            value: policy.ringTimeoutSeconds,
            min: RetryPolicy.minRingTimeoutSeconds,
            max: RetryPolicy.maxRingTimeoutSeconds,
            step: 5,
            format: formatSeconds,
            enabled: enabled,
            onChanged: (v) => onChanged(policy.copyWith(ringTimeoutSeconds: v)),
          ),
        ],
      ),
    );
  }
}

class _SliderSetting extends StatelessWidget {
  const _SliderSetting({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.format,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final String Function(int) format;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final current = value.clamp(min, max);

    void set(int next) => onChanged(next.clamp(min, max));

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: studio.textMuted),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: studio.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: studio.border),
                ),
                child: Text(
                  format(current),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Decrease $label',
                onPressed: enabled && current > min
                    ? () => set(current - step)
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Slider(
                  value: current.toDouble(),
                  min: min.toDouble(),
                  max: max.toDouble(),
                  divisions: (max - min) ~/ step,
                  label: format(current),
                  semanticFormatterCallback: (v) => format(v.round()),
                  onChanged: enabled ? (v) => set(_snap(v)) : null,
                ),
              ),
              IconButton(
                tooltip: 'Increase $label',
                onPressed: enabled && current < max
                    ? () => set(current + step)
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _snap(double v) => min + ((v - min) / step).round() * step;
}
