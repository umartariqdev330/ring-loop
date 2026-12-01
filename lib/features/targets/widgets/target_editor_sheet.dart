import 'package:flutter/material.dart';

import '../../../core/models/calling_preset.dart';
import '../../../core/models/saved_target.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../controllers/targets_controller.dart';

/// Modal bottom sheet to create or edit a Speed-Dial target.
Future<void> showTargetEditorSheet(
  BuildContext context, {
  required TargetsController targets,
  SavedTarget? existing,
  String? initialNumber,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.studio.surface,
    builder: (context) => _TargetEditorSheet(
      targets: targets,
      existing: existing,
      initialNumber: initialNumber,
    ),
  );
}

class _TargetEditorSheet extends StatefulWidget {
  const _TargetEditorSheet({
    required this.targets,
    this.existing,
    this.initialNumber,
  });

  final TargetsController targets;
  final SavedTarget? existing;
  final String? initialNumber;

  @override
  State<_TargetEditorSheet> createState() => _TargetEditorSheetState();
}

class _TargetEditorSheetState extends State<_TargetEditorSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _number = TextEditingController(
    text: widget.existing?.number ?? widget.initialNumber ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.existing?.note ?? '',
  );
  late String? _presetId = widget.existing?.presetId;
  late bool _pinned = widget.existing?.pinned ?? false;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      normalizePhoneNumber(_number.text) != null;

  Future<void> _save() async {
    if (!_valid) return;
    await widget.targets.addOrUpdate(
      id: widget.existing?.id,
      name: _name.text,
      number: _number.text,
      note: _note.text,
      presetId: _presetId,
      pinned: _pinned,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final numberError =
        _number.text.trim().isNotEmpty &&
        normalizePhoneNumber(_number.text) == null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing == null
                        ? 'Save Speed-Dial Target'
                        : 'Edit Target',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.existing != null)
                  IconButton(
                    tooltip: 'Delete target',
                    icon: Icon(Icons.delete_outline_rounded, color: studio.danger),
                    onPressed: () async {
                      await widget.targets.remove(widget.existing!.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Label / Name',
                hintText: 'e.g. City Clinic, Support Desk',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _number,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Phone number',
                hintText: '0300 1234567 or +44...',
                prefixIcon: const Icon(Icons.phone_outlined),
                errorText: numberError ? 'Enter a valid phone number' : null,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Extension, hours, or reminder',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Preferred calling rhythm',
              style: theme.textTheme.labelLarge?.copyWith(
                color: studio.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Use current'),
                  selected: _presetId == null,
                  onSelected: (_) => setState(() => _presetId = null),
                ),
                for (final preset in CallingPreset.builtIn)
                  ChoiceChip(
                    avatar: Icon(preset.icon, size: 16),
                    label: Text(preset.name),
                    selected: _presetId == preset.id,
                    onSelected: (_) => setState(() => _presetId = preset.id),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pin to top'),
              subtitle: const Text('Keep at the front of your quick dial list'),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _valid ? _save : null,
              child: Text(widget.existing == null ? 'SAVE TARGET' : 'UPDATE'),
            ),
          ],
        ),
      ),
    );
  }
}
