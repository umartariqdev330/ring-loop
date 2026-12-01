import 'package:flutter/material.dart';

import '../app_info.dart';
import '../controllers/auto_redial_controller.dart';
import '../controllers/history_controller.dart';
import '../controllers/settings_controller.dart';
import '../utils/format_utils.dart';
import '../utils/phone_number_utils.dart';
import '../widgets/brand_mark.dart';
import '../widgets/card_title.dart';
import '../widgets/phone_app_card.dart';
import '../widgets/retry_settings_card.dart';
import 'activity_screen.dart';
import 'setup_flows.dart';

const appVersion = '1.1.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.redial,
    required this.settings,
    required this.history,
    required this.numberController,
  });

  final AutoRedialController redial;
  final SettingsController settings;
  final HistoryController history;

  /// The Dialer's number field, used when "Remember number" is turned on.
  final TextEditingController numberController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([redial, settings, history]),
      builder: (context, _) {
        final editable = !redial.state.isRunning;
        final policy = settings.policy;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (!editable) const _RunningBanner(),
              const _SectionLabel('Calling'),
              RetrySettingsCard(
                policy: policy,
                enabled: editable,
                onChanged: settings.updatePolicy,
              ),
              const SizedBox(height: 16),
              PhoneAppCard(
                isDefaultDialer: settings.isDefaultDialer,
                ringTimeoutText: formatSeconds(policy.ringTimeoutSeconds),
                enabled: editable,
                onChanged: (on) =>
                    changeDefaultPhoneApp(context, settings, turnOn: on),
              ),
              const _SectionLabel('Privacy & data'),
              Card(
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
                    SwitchListTile(
                      secondary: const Icon(Icons.insights_rounded),
                      title: const Text('Save activity'),
                      subtitle: const Text(
                        'Keep session history and stats on this phone',
                      ),
                      value: settings.saveHistory,
                      onChanged: settings.setSaveHistory,
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_sweep_outlined),
                      title: const Text('Clear activity'),
                      subtitle: Text(
                        '${history.sessions.length} saved sessions',
                      ),
                      enabled: history.sessions.isNotEmpty,
                      onTap: () => confirmClearHistory(context, history),
                    ),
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
              const SizedBox(height: 12),
              const _PrivacyNote(),
              const _SectionLabel('Help'),
              const _HelpCard(),
              const _SectionLabel('About'),
              Card(
                child: Column(
                  children: [
                    const ListTile(
                      leading: BrandMark(size: 40),
                      title: Text(appName),
                      subtitle: Text('Version $appVersion'),
                    ),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _RunningBanner extends StatelessWidget {
  const _RunningBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.tertiaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.lock_clock_rounded,
          color: colors.onTertiaryContainer,
        ),
        title: Text(
          'Session running',
          style: TextStyle(color: colors.onTertiaryContainer),
        ),
        subtitle: Text(
          'Calling settings unlock when it ends or you press STOP.',
          style: TextStyle(color: colors.onTertiaryContainer),
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Everything stays on this phone. No account, no cloud, no '
            'analytics. Numbers and activity are never uploaded.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: CardTitle(
              icon: Icons.help_outline_rounded,
              title: 'How it works',
            ),
          ),
          _HelpItem(
            title: 'What happens when I press Start?',
            body:
                'The app calls the number with your normal SIM. If nobody '
                'answers, it waits for the time you chose and calls again, '
                'until someone answers or the attempt limit is reached.',
          ),
          _HelpItem(
            title: 'Why must it be the default Phone app?',
            body:
                'Android tells only the default Phone app whether a call was '
                'really answered. That lets $appName stop as soon as someone '
                'picks up, and cut calls nobody answers after the time you '
                'set. You can switch back to your old Phone app any time.',
          ),
          _HelpItem(
            title: 'Why doesn\'t it always say "Busy"?',
            body:
                'Many networks play a busy or "cannot be reached" message '
                'without telling the phone why. The app shows "Busy" only when '
                'the network reports it; otherwise it shows "No answer".',
          ),
          _HelpItem(
            title: 'Does it work in the background?',
            body:
                'Yes, while the app is running. If Android closes the app (for '
                'example to save battery), the session simply stops. It never '
                'restarts by itself.',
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
      tilePadding: const EdgeInsets.symmetric(horizontal: 20),
      childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      expandedAlignment: Alignment.centerLeft,
      title: Text(title, style: theme.textTheme.bodyLarge),
      children: [
        Text(
          body,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
