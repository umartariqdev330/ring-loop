import 'package:flutter/material.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/services/call_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/setup_flows.dart';
import '../../../core/widgets/studio_card.dart';
import '../../session/controllers/auto_redial_controller.dart';
import '../../settings/controllers/settings_controller.dart';

/// Clean Minimal Studio 3-screen introduction & setup flow.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.redial,
    required this.settings,
    required this.onFinished,
  });

  final AutoRedialController redial;
  final SettingsController settings;
  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 3;
  final _pages = PageController();
  int _page = 0;
  bool _permissionsGranted = false;

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_refreshPermissions);
    _refreshPermissions();
  }

  @override
  void dispose() {
    widget.settings.removeListener(_refreshPermissions);
    _pages.dispose();
    super.dispose();
  }

  Future<void> _refreshPermissions() async {
    final status = await widget.redial.checkPermissions();
    if (mounted) {
      setState(
        () => _permissionsGranted = status == PhonePermissionStatus.granted,
      );
    }
  }

  void _next() {
    if (_page == _pageCount - 1) {
      widget.onFinished();
    } else {
      _pages.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _grantPermissions() async {
    final granted = await ensurePhonePermissions(context, widget.redial);
    if (mounted) setState(() => _permissionsGranted = granted);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _page == _pageCount - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              child: Row(
                children: [
                  const BrandMark(size: 36),
                  const SizedBox(width: 10),
                  Text(
                    appName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (!last)
                    TextButton(
                      onPressed: () => _pages.jumpToPage(_pageCount - 1),
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  const _IntroPage(
                    icon: Icons.autorenew_rounded,
                    title: 'Get through, automatically',
                    body:
                        '$appName keeps calling a busy line over your own SIM until someone answers, so you never have to redial by hand.',
                  ),
                  const _IntroPage(
                    icon: Icons.tune_rounded,
                    title: 'Bounded & under your control',
                    body:
                        'Pick a calling rhythm or customize waits, attempt limits, and auto-cut timing. Stops instantly when answered.',
                  ),
                  ListenableBuilder(
                    listenable: widget.settings,
                    builder: (context, _) => _SetupPage(
                      permissionsGranted: _permissionsGranted,
                      isDefaultDialer: widget.settings.isDefaultDialer,
                      onGrantPermissions: _grantPermissions,
                      onMakeDefault: () => changeDefaultPhoneApp(
                        context,
                        widget.settings,
                        turnOn: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  _PageDots(count: _pageCount, current: _page),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _next,
                    child: Text(last ? 'GET STARTED' : 'NEXT'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: studio.surface,
              border: Border.all(color: studio.border, width: 1.5),
            ),
            child: Center(
              child: Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: StudioColors.brandGradient,
                ),
                child: Icon(icon, size: 46, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 36),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: studio.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SetupPage extends StatelessWidget {
  const _SetupPage({
    required this.permissionsGranted,
    required this.isDefaultDialer,
    required this.onGrantPermissions,
    required this.onMakeDefault,
  });

  final bool permissionsGranted;
  final bool isDefaultDialer;
  final VoidCallback onGrantPermissions;
  final VoidCallback onMakeDefault;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      children: [
        Text(
          'Set up your phone',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Two quick steps. You can change both later in Settings.',
          style: theme.textTheme.bodyLarge?.copyWith(color: studio.textMuted),
        ),
        const SizedBox(height: 20),
        _SetupStep(
          icon: Icons.verified_rounded,
          title: 'Make default Phone app',
          badge: 'Required',
          body:
              'Android tells only the default Phone app whether a call was answered. All your calls use the $appName call screen; you can switch back anytime.',
          done: isDefaultDialer,
          action: 'Turn on',
          onAction: onMakeDefault,
        ),
        const SizedBox(height: 12),
        _SetupStep(
          icon: Icons.lock_open_rounded,
          title: 'Allow phone permissions',
          body:
              'Needed to place calls. Usually granted automatically with the step above. Nothing leaves your device.',
          done: permissionsGranted,
          action: 'Allow',
          onAction: onGrantPermissions,
        ),
      ],
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.icon,
    required this.title,
    required this.body,
    required this.done,
    required this.action,
    required this.onAction,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool done;
  final String action;
  final VoidCallback onAction;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studio = context.studio;
    return StudioCard(
      color: done ? studio.success.withValues(alpha: 0.08) : studio.surface,
      borderColor: done ? studio.success.withValues(alpha: 0.3) : studio.border,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: done ? studio.success : theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (badge != null && !done)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: studio.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: studio.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(color: studio.textMuted),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: done
                ? Chip(
                    avatar: Icon(
                      Icons.check_rounded,
                      color: studio.success,
                      size: 18,
                    ),
                    label: const Text('Done'),
                  )
                : FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    onPressed: onAction,
                    child: Text(action),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final studio = context.studio;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? primary : studio.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
