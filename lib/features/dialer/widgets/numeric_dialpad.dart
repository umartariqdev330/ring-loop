import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';

/// Tactile Studio numeric keypad with long-press '+' on 0 and backspace.
class NumericDialpad extends StatelessWidget {
  const NumericDialpad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    this.enabled = true,
    this.hapticsEnabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final bool enabled;
  final bool hapticsEnabled;

  static const _keys = [
    ('1', ''),
    ('2', 'ABC'),
    ('3', 'DEF'),
    ('4', 'GHI'),
    ('5', 'JKL'),
    ('6', 'MNO'),
    ('7', 'PQRS'),
    ('8', 'TUV'),
    ('9', 'WXYZ'),
    ('*', ''),
    ('0', '+'),
    ('#', ''),
  ];

  void _tap(String digit) {
    if (!enabled) return;
    if (hapticsEnabled) HapticFeedback.lightImpact();
    onDigit(digit);
  }

  @override
  Widget build(BuildContext context) {
    final studio = context.studio;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < 4; row++)
          Padding(
            padding: EdgeInsets.only(bottom: row < 3 ? 8 : 0),
            child: Row(
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _DialKey(
                      digit: _keys[row * 3 + col].$1,
                      letters: _keys[row * 3 + col].$2,
                      enabled: enabled,
                      onTap: () => _tap(_keys[row * 3 + col].$1),
                      onLongPress: _keys[row * 3 + col].$1 == '0'
                          ? () => _tap('+')
                          : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: enabled ? onClear : null,
              icon: const Icon(Icons.clear_all_rounded, size: 18),
              label: const Text('Clear'),
              style: TextButton.styleFrom(foregroundColor: studio.textMuted),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: enabled
                  ? () {
                      if (hapticsEnabled) HapticFeedback.selectionClick();
                      onBackspace();
                    }
                  : null,
              onLongPress: enabled ? onClear : null,
              icon: const Icon(Icons.backspace_outlined, size: 18),
              label: Text(
                'Delete',
                style: theme.textTheme.labelLarge,
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DialKey extends StatelessWidget {
  const _DialKey({
    required this.digit,
    required this.letters,
    required this.enabled,
    required this.onTap,
    this.onLongPress,
  });

  final String digit;
  final String letters;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final studio = context.studio;
    final theme = Theme.of(context);

    return Material(
      color: studio.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: studio.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        onLongPress: enabled ? onLongPress : null,
        child: SizedBox(
          height: 54,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                digit,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: enabled ? studio.textPrimary : studio.textMuted,
                  height: 1.05,
                ),
              ),
              if (letters.isNotEmpty)
                Text(
                  letters,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    letterSpacing: 1.1,
                    color: studio.textMuted,
                    height: 1.1,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
