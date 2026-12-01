import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/models/calling_preset.dart';
import '../../../core/models/saved_target.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/setup_flows.dart';
import '../../../core/widgets/studio_card.dart';
import '../../activity/controllers/history_controller.dart';
import '../../session/controllers/auto_redial_controller.dart';
import '../../session/screens/live_session_screen.dart';
import '../../settings/controllers/settings_controller.dart';
import '../../targets/controllers/targets_controller.dart';
import '../../targets/widgets/target_editor_sheet.dart';
import '../widgets/numeric_dialpad.dart';
import '../widgets/preset_strip.dart';

/// Primary Dialer Hub: speed-dial targets, numeric dialpad, presets & launch.
class DialerScreen extends StatefulWidget {
  const DialerScreen({
    super.key,
    required this.redial,
    required this.settings,
    required this.history,
    required this.targets,
    required this.numberController,
    required this.onOpenSettings,
  });

  final AutoRedialController redial;
  final SettingsController settings;
  final HistoryController history;
  final TargetsController targets;
  final TextEditingController numberController;
  final VoidCallback onOpenSettings;

  @override
  State<DialerScreen> createState() => _DialerScreenState();
}

class _DialerScreenState extends State<DialerScreen> {
  bool _preparing = false;
  bool _showDialpad = true;

  AutoRedialController get _redial => widget.redial;
  SettingsController get _settings => widget.settings;

  bool get _canStart =>
      !_preparing &&
      !_redial.state.isRunning &&
      normalizePhoneNumber(widget.numberController.text) != null &&
      _settings.policy.isValid;

  void _openLiveSession() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LiveSessionScreen(
          redial: _redial,
          policy: _settings.policy,
          onRedialAgain: () {
            final state = _redial.state;
            if (state.targetNumber.isNotEmpty) {
              _redial.start(
                state.targetNumber,
                _settings.policy,
                targetLabel: state.targetLabel,
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _start() async {
    final number = normalizePhoneNumber(widget.numberController.text);
    if (number == null) return;
    setState(() => _preparing = true);
    try {
      if (!await ensurePhonePermissions(context, _redial)) return;
      final matchedTarget = widget.targets.findByNumber(number);
      _settings.onSessionStarted(number);
      final error = await _redial.start(
        number,
        _settings.policy,
        targetLabel: matchedTarget?.name,
      );
      if (mounted && error == null) {
        _openLiveSession();
      }
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _pasteNumber() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text?.trim();
    if (raw == null || raw.isEmpty) return;
    widget.numberController.text = raw;
    widget.numberController.selection = TextSelection.collapsed(
      offset: raw.length,
    );
    setState(() {});
  }

  void _appendDigit(String digit) {
    final current = widget.numberController.text;
    final next = '$current$digit';
    widget.numberController.text = next;
    widget.numberController.selection = TextSelection.collapsed(
      offset: next.length,
    );
    setState(() {});
  }

  void _backspace() {
    final current = widget.numberController.text;
    if (current.isEmpty) return;
    final next = current.substring(0, current.length - 1);
    widget.numberController.text = next;
    widget.numberController.selection = TextSelection.collapsed(
      offset: next.length,
    );
    setState(() {});
  }

  void _selectTarget(SavedTarget target) {
    widget.numberController.text = target.number;
    widget.numberController.selection = TextSelection.collapsed(
      offset: target.number.length,
    );
    final preset = CallingPreset.byId(target.presetId);
    if (preset != null) {
      _settings.updatePolicy(preset.policy);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _redial,
        _settings,
        widget.history,
        widget.targets,
      ]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final studio = context.studio;
        final state = _redial.state;
        final running = state.isRunning;
        final policy = _settings.policy;
        final setupNeeded = !_settings.isDefaultDialer && !running;
        final rawText = widget.numberController.text;
        final normalized = normalizePhoneNumber(rawText);
        final matchedTarget = normalized == null
            ? null
            : widget.targets.findByNumber(normalized);
        final recentNumbers = widget.history.recentNumbers(limit: 6);
        final savedTargets = widget.targets.targets;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                _TopBar(
                  isDefaultDialer: _settings.isDefaultDialer,
                  onStatusTap: widget.onOpenSettings,
                ),
                const SizedBox(height: 16),
                if (running) ...[
                  _LiveSessionBanner(
                    targetLabel: state.targetLabel,
                    targetNumber: state.targetNumber,
                    statusMessage: state.statusMessage,
                    onTap: _openLiveSession,
                  ),
                  const SizedBox(height: 14),
                ] else if (setupNeeded) ...[
                  _SetupBanner(
                    onSetup: () => changeDefaultPhoneApp(
                      context,
                      _settings,
                      turnOn: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                _NumberConsoleCard(
                  controller: widget.numberController,
                  enabled: !running && !_preparing,
                  matchedTarget: matchedTarget,
                  showDialpad: _showDialpad,
                  onToggleDialpad: () =>
                      setState(() => _showDialpad = !_showDialpad),
                  onPaste: _pasteNumber,
                  onSaveTarget: normalized == null
                      ? null
                      : () => showTargetEditorSheet(
                          context,
                          targets: widget.targets,
                          existing: matchedTarget,
                          initialNumber: normalized,
                        ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                _QuickTargetsStrip(
                  savedTargets: savedTargets,
                  recentNumbers: recentNumbers,
                  selectedNumber: normalized,
                  enabled: !running && !_preparing,
                  onSelectTarget: _selectTarget,
                  onSelectRecent: (number) {
                    widget.numberController.text = number;
                    setState(() {});
                  },
                  onAddTarget: () => showTargetEditorSheet(
                    context,
                    targets: widget.targets,
                    initialNumber: normalized,
                  ),
                ),
                if (_showDialpad) ...[
                  const SizedBox(height: 12),
                  StudioCard(
                    padding: const EdgeInsets.all(14),
                    child: NumericDialpad(
                      enabled: !running && !_preparing,
                      hapticsEnabled: _settings.hapticsEnabled,
                      onDigit: _appendDigit,
                      onBackspace: _backspace,
                      onClear: () {
                        widget.numberController.clear();
                        setState(() {});
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                PresetStrip(
                  policy: policy,
                  enabled: !running && !_preparing,
                  onChanged: _settings.updatePolicy,
                ),
                const SizedBox(height: 10),
                Text(
                  'On-device only · Stops automatically when answered',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: studio.textMuted,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: running
                  ? FilledButton.icon(
                      key: const ValueKey('live'),
                      onPressed: _openLiveSession,
                      icon: const Icon(Icons.podcasts_rounded),
                      label: const Text('OPEN LIVE SESSION'),
                    )
                  : _settings.isDefaultDialer
                  ? FilledButton.icon(
                      key: const ValueKey('start'),
                      onPressed: _canStart ? _start : null,
                      icon: _preparing
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.phone_forwarded_rounded),
                      label: Text(
                        _preparing ? 'PREPARING…' : 'START AUTO-REDIAL',
                      ),
                    )
                  : FilledButton.icon(
                      key: const ValueKey('setup'),
                      onPressed: () => changeDefaultPhoneApp(
                        context,
                        _settings,
                        turnOn: true,
                      ),
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('SET AS PHONE APP'),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.isDefaultDialer, required this.onStatusTap});

  final bool isDefaultDialer;
  final VoidCallback onStatusTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final statusColor = isDefaultDialer ? studio.success : studio.danger;

    return Row(
      children: [
        const BrandMark(size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                'Smart Cellular Redialer',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: studio.textMuted,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onStatusTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isDefaultDialer ? 'Ready' : 'Setup needed',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SetupBanner extends StatelessWidget {
  const _SetupBanner({required this.onSetup});

  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    final studio = context.studio;
    final theme = Theme.of(context);
    return StudioCard(
      color: studio.danger.withValues(alpha: 0.08),
      borderColor: studio.danger.withValues(alpha: 0.25),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(Icons.phone_android_rounded, color: studio.danger),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Set $appName as your default Phone app to detect answers & auto-cut rings.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: studio.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onSetup,
            child: const Text('Fix'),
          ),
        ],
      ),
    );
  }
}

class _LiveSessionBanner extends StatelessWidget {
  const _LiveSessionBanner({
    required this.targetLabel,
    required this.targetNumber,
    required this.statusMessage,
    required this.onTap,
  });

  final String? targetLabel;
  final String targetNumber;
  final String statusMessage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final theme = Theme.of(context);
    return StudioCard(
      onTap: onTap,
      color: primary.withValues(alpha: 0.1),
      borderColor: primary.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(Icons.podcasts_rounded, color: primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  targetLabel ?? formatPhoneNumber(targetNumber),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  statusMessage.replaceAll('\n', ' '),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: primary),
        ],
      ),
    );
  }
}

class _NumberConsoleCard extends StatelessWidget {
  const _NumberConsoleCard({
    required this.controller,
    required this.enabled,
    required this.matchedTarget,
    required this.showDialpad,
    required this.onToggleDialpad,
    required this.onPaste,
    required this.onSaveTarget,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool enabled;
  final SavedTarget? matchedTarget;
  final bool showDialpad;
  final VoidCallback onToggleDialpad;
  final VoidCallback onPaste;
  final VoidCallback? onSaveTarget;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    final text = controller.text;
    final showError =
        text.trim().isNotEmpty && normalizePhoneNumber(text) == null;

    return StudioCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: StudioSectionHeader(
                  title: matchedTarget != null
                      ? matchedTarget!.name
                      : 'Target number',
                  icon: matchedTarget != null
                      ? Icons.bookmark_rounded
                      : Icons.dialpad_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Paste number',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.content_paste_rounded, size: 19),
                onPressed: enabled ? onPaste : null,
              ),
              IconButton(
                tooltip: matchedTarget != null
                    ? 'Edit saved target'
                    : 'Save to speed dial',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  matchedTarget != null
                      ? Icons.bookmark_added_rounded
                      : Icons.bookmark_add_outlined,
                  size: 20,
                  color: matchedTarget != null
                      ? theme.colorScheme.primary
                      : null,
                ),
                onPressed: enabled ? onSaveTarget : null,
              ),
              IconButton(
                tooltip: showDialpad ? 'Hide dialpad' : 'Show dialpad',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  showDialpad
                      ? Icons.keyboard_hide_rounded
                      : Icons.dialpad_rounded,
                  size: 20,
                ),
                onPressed: onToggleDialpad,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            onChanged: onChanged,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
            decoration: InputDecoration(
              hintText: '0300 1234567',
              hintStyle: theme.textTheme.headlineSmall?.copyWith(
                color: studio.textMuted.withValues(alpha: 0.5),
                fontWeight: FontWeight.w600,
              ),
              errorText: showError ? 'Enter a valid E.164 or 03XX number' : null,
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
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTargetsStrip extends StatelessWidget {
  const _QuickTargetsStrip({
    required this.savedTargets,
    required this.recentNumbers,
    required this.selectedNumber,
    required this.enabled,
    required this.onSelectTarget,
    required this.onSelectRecent,
    required this.onAddTarget,
  });

  final List<SavedTarget> savedTargets;
  final List<String> recentNumbers;
  final String? selectedNumber;
  final bool enabled;
  final ValueChanged<SavedTarget> onSelectTarget;
  final ValueChanged<String> onSelectRecent;
  final VoidCallback onAddTarget;

  @override
  Widget build(BuildContext context) {
    final savedSet = savedTargets.map((t) => t.number).toSet();
    final unpinnedRecents =
        recentNumbers.where((n) => !savedSet.contains(n)).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ActionChip(
            avatar: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Save target'),
            onPressed: enabled ? onAddTarget : null,
          ),
          for (final target in savedTargets) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              avatar: CircleAvatar(
                radius: 11,
                child: Text(
                  target.initials,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              label: Text(target.name),
              selected: target.number == selectedNumber,
              onSelected: enabled ? (_) => onSelectTarget(target) : null,
            ),
          ],
          for (final number in unpinnedRecents) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              avatar: const Icon(Icons.history_rounded, size: 16),
              label: Text(formatPhoneNumber(number)),
              selected: number == selectedNumber,
              onSelected: enabled ? (_) => onSelectRecent(number) : null,
            ),
          ],
        ],
      ),
    );
  }
}
