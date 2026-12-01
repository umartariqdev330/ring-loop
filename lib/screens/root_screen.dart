import 'package:flutter/material.dart';

import '../controllers/auto_redial_controller.dart';
import '../controllers/history_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/brand_mark.dart';
import 'activity_screen.dart';
import 'dialer_screen.dart';
import 'onboarding_screen.dart';
import 'settings_screen.dart';

/// Loading → first-run onboarding → tabbed app (Dialer, Activity, Settings).
class RootScreen extends StatefulWidget {
  const RootScreen({
    super.key,
    required this.redial,
    required this.settings,
    required this.history,
  });

  final AutoRedialController redial;
  final SettingsController settings;
  final HistoryController history;

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  final _numberController = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  int _tab = 0;
  bool _numberRestored = false;

  @override
  void initState() {
    super.initState();
    // Never leave a session running when the engine goes away; re-check the
    // Phone app role on resume (the user may have changed it in Settings).
    _lifecycle = AppLifecycleListener(
      onDetach: widget.redial.stop,
      onResume: widget.settings.refreshDefaultDialer,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _numberController.dispose();
    super.dispose();
  }

  void _callAgain(String number) {
    if (widget.redial.state.isRunning) return;
    _numberController.text = number;
    setState(() => _tab = 0);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.settings, widget.redial]),
      builder: (context, _) {
        final settings = widget.settings;
        if (!settings.loaded) return const _LoadingScreen();

        if (!_numberRestored) {
          _numberRestored = true;
          _numberController.text = settings.lastNumber ?? '';
        }

        if (!settings.onboardingDone) {
          return OnboardingScreen(
            redial: widget.redial,
            settings: settings,
            onFinished: () => settings.setOnboardingDone(true),
          );
        }

        final running = widget.redial.state.isRunning;
        return Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              DialerScreen(
                redial: widget.redial,
                settings: settings,
                history: widget.history,
                numberController: _numberController,
                onOpenSettings: () => setState(() => _tab = 2),
              ),
              ActivityScreen(
                history: widget.history,
                settings: settings,
                onCallAgain: _callAgain,
              ),
              SettingsScreen(
                redial: widget.redial,
                settings: settings,
                history: widget.history,
                numberController: _numberController,
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (tab) => setState(() => _tab = tab),
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: running && _tab != 0,
                  smallSize: 10,
                  child: const Icon(Icons.dialpad_outlined),
                ),
                selectedIcon: const Icon(Icons.dialpad_rounded),
                label: 'Dialer',
              ),
              const NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights_rounded),
                label: 'Activity',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: BrandMark(size: 72)));
  }
}
