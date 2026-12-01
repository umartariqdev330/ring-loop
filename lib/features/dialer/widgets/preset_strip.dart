import 'package:flutter/material.dart';

import '../../../core/models/calling_preset.dart';
import '../../../core/models/retry_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/studio_card.dart';

/// One-tap calling rhythm selector + inline customizer sheet.
class PresetStrip extends StatelessWidget {
  const PresetStrip({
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
    final theme = Theme.of(context);
    final studio = context.studio;
    final activePreset = CallingPreset.matchPolicy(policy);

    return StudioCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudioSectionHeader(
            title: 'Calling rhythm',
            icon: Icons.tune_rounded,
            trailing: GestureDetector(
              onTap: enabled ? () => _openCustomizer(context) : null,
              child: Text(
                '${formatSecondsCompact(policy.intervalSeconds)} · ${policy.maxAttempts}x · ${formatSecondsCompact(policy.ringTimeoutSeconds)} cut',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final preset in CallingPreset.builtIn) ...[
                  _PresetChip(
                    icon: preset.icon,
                    label: preset.name,
                    selected: activePreset?.id == preset.id,
                    enabled: enabled,
                    onTap: () => onChanged(preset.policy),
                  ),
                  const SizedBox(width: 8),
                ],
                _PresetChip(
                  icon: Icons.tune_rounded,
                  label: 'Custom',
                  selected: activePreset == null,
                  enabled: enabled,
                  onTap: () => _openCustomizer(context),
                ),
              ],
            ),
          ),
          if (activePreset != null) ...[
            const SizedBox(height: 10),
            Text(
              activePreset.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(color: studio.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openCustomizer(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.studio.surface,
      builder: (context) => _CustomPolicySheet(
        initial: policy,
        onApply: onChanged,
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final primary = theme.colorScheme.primary;

    return Material(
      color: selected ? primary.withValues(alpha: 0.12) : studio.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? primary : studio.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? primary : studio.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: selected ? primary : studio.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomPolicySheet extends StatefulWidget {
  const _CustomPolicySheet({required this.initial, required this.onApply});

  final RetryPolicy initial;
  final ValueChanged<RetryPolicy> onApply;

  @override
  State<_CustomPolicySheet> createState() => _CustomPolicySheetState();
}

class _CustomPolicySheetState extends State<_CustomPolicySheet> {
  late RetryPolicy _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Custom Calling Plan',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _SliderRow(
            label: 'Wait between calls',
            value: _draft.intervalSeconds,
            min: RetryPolicy.minIntervalSeconds,
            max: RetryPolicy.maxIntervalSeconds,
            step: 5,
            format: formatSeconds,
            onChanged: (v) =>
                setState(() => _draft = _draft.copyWith(intervalSeconds: v)),
          ),
          _SliderRow(
            label: 'Maximum attempts',
            value: _draft.maxAttempts,
            min: RetryPolicy.minAttempts,
            max: RetryPolicy.maxAttemptsLimit,
            step: 1,
            format: (v) => v == 1 ? '1 call' : '$v calls',
            onChanged: (v) =>
                setState(() => _draft = _draft.copyWith(maxAttempts: v)),
          ),
          _SliderRow(
            label: 'Cut unanswered call after',
            value: _draft.ringTimeoutSeconds,
            min: RetryPolicy.minRingTimeoutSeconds,
            max: RetryPolicy.maxRingTimeoutSeconds,
            step: 5,
            format: formatSeconds,
            onChanged: (v) =>
                setState(() => _draft = _draft.copyWith(ringTimeoutSeconds: v)),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              widget.onApply(_draft);
              Navigator.of(context).pop();
            },
            child: const Text('APPLY PLAN'),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.format,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final String Function(int) format;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final current = value.clamp(min, max);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
          Slider(
            value: current.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: (max - min) ~/ step,
            onChanged: (v) {
              final snapped = min + ((v - min) / step).round() * step;
              onChanged(snapped.clamp(min, max));
            },
          ),
        ],
      ),
    );
  }
}
