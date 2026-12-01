import 'package:flutter/material.dart';

import '../utils/phone_number_utils.dart';
import 'card_title.dart';

/// Target number input with quick picks from recent sessions.
class PhoneNumberCard extends StatelessWidget {
  const PhoneNumberCard({
    super.key,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.recentNumbers = const [],
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  /// Normalized numbers from earlier sessions, most recent first.
  final List<String> recentNumbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = controller.text;
    final showError =
        text.trim().isNotEmpty && normalizePhoneNumber(text) == null;
    final current = normalizePhoneNumber(text);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CardTitle(icon: Icons.person_rounded, title: 'Who to call'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              onChanged: onChanged,
              style: theme.textTheme.titleLarge,
              decoration: InputDecoration(
                labelText: 'Phone number',
                hintText: '0300 1234567',
                prefixIcon: const Icon(Icons.dialpad_rounded),
                suffixIcon: text.isEmpty || !enabled
                    ? null
                    : IconButton(
                        tooltip: 'Clear number',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                      ),
                helperText: 'e.g. 03001234567 or +923001234567',
                errorText: showError ? 'Enter a valid phone number' : null,
              ),
            ),
            if (recentNumbers.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Recent',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final number in recentNumbers)
                    ChoiceChip(
                      avatar: const Icon(Icons.history_rounded, size: 18),
                      label: Text(formatPhoneNumber(number)),
                      selected: number == current,
                      onSelected: enabled
                          ? (_) {
                              controller.text = number;
                              onChanged(number);
                            }
                          : null,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
