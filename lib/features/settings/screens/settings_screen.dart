import 'package:flutter/material.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/setup_flows.dart';
import '../../../core/widgets/studio_card.dart';
import '../../activity/controllers/history_controller.dart';
import '../../activity/screens/activity_screen.dart';
import '../../session/controllers/auto_redial_controller.dart';
import '../../targets/controllers/targets_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/phone_app_card.dart';
import '../widgets/retry_settings_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.redial,
    required this.settings,
    required this.history,
    required this.targets,
    required this.numberController,
  });

  final AutoRedialController redial;
  final SettingsController settings;
  final HistoryController history;
  final TargetsController targets;
  final TextEditingController numberController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([redial, settings, history, targets]),
      builder: (context, _) {
        final editable = !redial.state.isRunning;
        final policy = settings.policy;
        final studio = context.studio;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              if (!editable) const _RunningBanner(),
              const SizedBox(height: 4),
              const StudioSectionHeader(title: 'Calling'),
              const SizedBox(height: 10),
              RetrySettingsCard(
                policy: policy,
                enabled: editable,
                onChanged: settings.updatePolicy,
              ),
              const SizedBox(height: 12),
              PhoneAppCard(
                isDefaultDialer: settings.isDefaultDialer,
                ringTimeoutText: formatSeconds(policy.ringTimeoutSeconds),
                enabled: editable,
                onChanged: (on) =>
                    changeDefaultPhoneApp(context, settings, turnOn: on),
              ),
              const SizedBox(height: 22),
              const StudioSectionHeader(title: 'Appearance & Feel'),
              const SizedBox(height: 10),
              StudioCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theme',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(Icons.brightness_auto_rounded, size: 18),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode_rounded, size: 18),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode_rounded, size: 18),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selection) =>
                            settings.setThemeMode(selection.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.vibration_rounded),
                      title: const Text('Dialpad haptics'),
                      subtitle: const Text('Subtle vibration on key taps'),
                      value: settings.hapticsEnabled,
                      onChanged: settings.setHapticsEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const StudioSectionHeader(title: 'Privacy & Data'),
              const SizedBox(height: 10),
              StudioCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.pin_outlined),
                      title: const Text('Remember last number'),
                      subtitle: const Text(
                        'Fill it in next time you open the app',
                      ),
                      value: settings.rememberNumber,
                      onChanged: (value) => settings.setRememberNumber(
                        value,
                        currentNumber: normalizePhoneNumber(
                          numberController.text,
                        ),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: const Icon(Icons.insights_rounded),
                      title: const Text('Save activity'),
                      subtitle: const Text(
                        'Keep session history and stats on this phone',
                      ),
                      value: settings.saveHistory,
                      onChanged: settings.setSaveHistory,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.delete_sweep_outlined),
                      title: const Text('Clear activity'),
                      subtitle: Text(
                        '${history.sessions.length} saved sessions',
                      ),
                      enabled: history.sessions.isNotEmpty,
                      onTap: () => confirmClearHistory(context, history),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.bookmarks_outlined),
                      title: const Text('Clear saved targets'),
                      subtitle: Text(
                        '${targets.targets.length} speed-dial targets',
                      ),
                      enabled: targets.targets.isNotEmpty,
                      onTap: () async {
                        await targets.clear();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Saved targets cleared.'),
                            ),
                          );
                        }
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings_outlined),
                      title: const Text('App permissions'),
                      subtitle: const Text('Phone, Contacts, Notifications'),
                      trailing: const Icon(Icons.open_in_new_rounded),
                      onTap: redial.openAppSettings,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: studio.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Everything stays on this phone. No account, no cloud, no analytics.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: studio.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const StudioSectionHeader(title: 'Help & About'),
              const SizedBox(height: 10),
              const _HelpCard(),
              const SizedBox(height: 12),
              StudioCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    const ListTile(
                      leading: BrandMark(size: 40),
                      title: Text(appName),
                      subtitle: Text('Version $appVersion · Studio'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.slideshow_rounded),
                      title: const Text('Show introduction again'),
                      onTap: () => settings.setOnboardingDone(false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RunningBanner extends StatelessWidget {
  const _RunningBanner();

  @override
  Widget build(BuildContext context) {
    final studio = context.studio;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: StudioCard(
        color: studio.warning.withValues(alpha: 0.1),
        borderColor: studio.warning.withValues(alpha: 0.35),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.lock_clock_rounded, color: studio.warning),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Session running — calling settings unlock when it ends or you press STOP.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context) {
    return const StudioCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _HelpItem(
            title: 'What happens when I press Start?',
            body:
                'The app calls the number with your normal SIM. If nobody '
                'answers, it waits for the time you chose and calls again, '
                'until someone answers or the attempt limit is reached.',
          ),
          Divider(),
          _HelpItem(
            title: 'Why must it be the default Phone app?',
            body:
                'Android tells only the default Phone app whether a call was '
                'really answered. That lets $appName stop as soon as someone '
                'picks up, and cut unanswered calls automatically.',
          ),
          Divider(),
          _HelpItem(
            title: 'Why doesn\'t it always say "Busy"?',
            body:
                'Many networks play a busy or "cannot be reached" message '
                'without telling the phone why. The app shows "Busy" only when '
                'the network reports it; otherwise it shows "No answer".',
          ),
        ],
      ),
    );
  }
}

class _HelpItem extends StatelessWidget {
  const _HelpItem({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 18),
      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      expandedAlignment: Alignment.centerLeft,
      title: Text(title, style: theme.textTheme.bodyLarge),
      children: [
        Text(
          body,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.studio.textMuted,
          ),
        ),
      ],
    );
  }
}
