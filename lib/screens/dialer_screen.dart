import 'package:flutter/material.dart';

import '../app_info.dart';
import '../controllers/auto_redial_controller.dart';
import '../controllers/history_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/auto_redial_state.dart';
import '../utils/format_utils.dart';
import '../utils/phone_number_utils.dart';
import '../widgets/attempt_history.dart';
import '../widgets/brand_mark.dart';
import '../widgets/card_title.dart';
import '../widgets/phone_number_card.dart';
import '../widgets/status_card.dart';
import 'setup_flows.dart';

/// Main tab: pick a number, see live status, start or stop a session.
class DialerScreen extends StatefulWidget {
  const DialerScreen({
    super.key,
    required this.redial,
    required this.settings,
    required this.history,
    required this.numberController,
    required this.onOpenSettings,
  });

  final AutoRedialController redial;
  final SettingsController settings;
  final HistoryController history;
  final TextEditingController numberController;
  final VoidCallback onOpenSettings;

  @override
  State<DialerScreen> createState() => _DialerScreenState();
}

class _DialerScreenState extends State<DialerScreen> {
  bool _preparing = false;

  AutoRedialController get _redial => widget.redial;
  SettingsController get _settings => widget.settings;

  bool get _canStart =>
      !_preparing &&
      !_redial.state.isRunning &&
      normalizePhoneNumber(widget.numberController.text) != null &&
      _settings.policy.isValid;

  Future<void> _start() async {
    final number = normalizePhoneNumber(widget.numberController.text);
    if (number == null) return;
    setState(() => _preparing = true);
    try {
      if (!await ensurePhonePermissions(context, _redial)) return;
      _settings.onSessionStarted(number);
      await _redial.start(number, _settings.policy);
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_redial, _settings, widget.history]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final state = _redial.state;
        final running = state.isRunning;
        final policy = _settings.policy;
        final setupNeeded = !_settings.isDefaultDialer && !running;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _Header(
                  isDefaultDialer: _settings.isDefaultDialer,
                  onModeTap: widget.onOpenSettings,
                ),
                const SizedBox(height: 20),
                if (setupNeeded) ...[
                  const _SetupNeededCard(),
                  const SizedBox(height: 16),
                ],
                // "Ready" would contradict the setup card, so show the status
                // once RingLoop is the Phone app or a session has run.
                if (!setupNeeded || state.status != AutoRedialStatus.idle) ...[
                  StatusCard(
                    state: state,
                    retryIntervalSeconds: policy.intervalSeconds,
                  ),
                  const SizedBox(height: 16),
                ],
                if (state.attempts.isNotEmpty) ...[
                  AttemptHistory(attempts: state.attempts),
                  const SizedBox(height: 16),
                ],
                PhoneNumberCard(
                  controller: widget.numberController,
                  enabled: !running && !_preparing,
                  onChanged: (_) => setState(() {}),
                  recentNumbers: widget.history.recentNumbers(),
                ),
                const SizedBox(height: 16),
                _PlanCard(
                  intervalText: formatSeconds(policy.intervalSeconds),
                  attempts: policy.maxAttempts,
                  cutText: formatSeconds(policy.ringTimeoutSeconds),
                  onEdit: running ? null : widget.onOpenSettings,
                ),
                const SizedBox(height: 12),
                Text(
                  '"Busy" is shown only when the network reports it.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: running
                    ? _stopButton(theme)
                    : _settings.isDefaultDialer
                    ? _startButton()
                    : _setPhoneAppButton(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _startButton() {
    return FilledButton.icon(
      key: const ValueKey('start'),
      onPressed: _canStart ? _start : null,
      icon: _preparing
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.phone_forwarded_rounded),
      label: Text(_preparing ? 'PREPARING…' : 'START AUTO-REDIAL'),
    );
  }

  Widget _setPhoneAppButton() {
    return FilledButton.icon(
      key: const ValueKey('setup'),
      onPressed: () => changeDefaultPhoneApp(context, _settings, turnOn: true),
      icon: const Icon(Icons.verified_rounded),
      label: const Text('SET AS PHONE APP'),
    );
  }

  Widget _stopButton(ThemeData theme) {
    return FilledButton.icon(
      key: const ValueKey('stop'),
      style: FilledButton.styleFrom(
        backgroundColor: theme.colorScheme.error,
        foregroundColor: theme.colorScheme.onError,
      ),
      onPressed: _redial.stop,
      icon: const Icon(Icons.stop_rounded),
      label: const Text('STOP'),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isDefaultDialer, required this.onModeTap});

  final bool isDefaultDialer;
  final VoidCallback onModeTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        const BrandMark(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Keeps calling until someone answers',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ActionChip(
          avatar: Icon(
            isDefaultDialer ? Icons.bolt_rounded : Icons.warning_amber_rounded,
            size: 18,
            color: isDefaultDialer
                ? colors.onPrimaryContainer
                : colors.onErrorContainer,
          ),
          label: Text(isDefaultDialer ? 'Ready' : 'Setup needed'),
          labelStyle: TextStyle(
            color: isDefaultDialer
                ? colors.onPrimaryContainer
                : colors.onErrorContainer,
          ),
          backgroundColor: isDefaultDialer
              ? colors.primaryContainer
              : colors.errorContainer,
          tooltip: isDefaultDialer
              ? '$appName is your Phone app'
              : '$appName must be your default Phone app',
          onPressed: onModeTap,
        ),
      ],
    );
  }
}

/// Summary of the current retry settings with a shortcut to edit them.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.intervalText,
    required this.attempts,
    required this.cutText,
    required this.onEdit,
  });

  final String intervalText;
  final int attempts;

  final String cutText;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 20),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: CardTitle(
                    icon: Icons.event_repeat_rounded,
                    title: 'Calling plan',
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Edit'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  _PlanItem(label: 'Wait', value: intervalText),
                  _PlanItem(label: 'Up to', value: '$attempts calls'),
                  _PlanItem(label: 'Cut after', value: cutText),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanItem extends StatelessWidget {
  const _PlanItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown until RingLoop is the default Phone app, which auto-redial needs.
class _SetupNeededCard extends StatelessWidget {
  const _SetupNeededCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.phone_android_rounded, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$appName needs to be your default Phone app. That is how '
                'Android lets it see when a call is answered and cut calls '
                'nobody picks up.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
