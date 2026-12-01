import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/constants/app_info.dart';
import 'core/services/android_call_service.dart';
import 'core/services/call_service.dart';
import 'core/services/history_service.dart';
import 'core/services/settings_service.dart';
import 'core/services/targets_service.dart';
import 'core/theme/app_theme.dart';
import 'features/activity/controllers/history_controller.dart';
import 'features/session/controllers/auto_redial_controller.dart';
import 'features/session/controllers/session_recorder.dart';
import 'features/settings/controllers/settings_controller.dart';
import 'features/shell/root_screen.dart';
import 'features/targets/controllers/targets_controller.dart';

void main() {
  runApp(const AutoRedialApp());
}

class AutoRedialApp extends StatefulWidget {
  const AutoRedialApp({super.key, this.callService});

  /// Overridable for tests; defaults to the real Android implementation.
  final CallService? callService;

  @override
  State<AutoRedialApp> createState() => _AutoRedialAppState();
}

class _AutoRedialAppState extends State<AutoRedialApp> {
  final bool _isAndroid = defaultTargetPlatform == TargetPlatform.android;

  late final CallService _calls = widget.callService ?? AndroidCallService();
  late final AutoRedialController _redial = AutoRedialController(_calls);
  late final SettingsController _settings = SettingsController(
    SettingsService(),
    _calls,
  );
  late final HistoryController _history = HistoryController(HistoryService());
  late final TargetsController _targets = TargetsController(TargetsService());
  SessionRecorder? _recorder;

  @override
  void initState() {
    super.initState();
    if (!_isAndroid) return;
    _recorder = SessionRecorder(
      redial: _redial,
      history: _history,
      isEnabled: () => _settings.saveHistory,
    );
    _settings.load();
    _history.load();
    _targets.load();
  }

  @override
  void dispose() {
    _recorder?.dispose();
    if (_isAndroid) {
      _redial.dispose();
      _settings.dispose();
      _history.dispose();
      _targets.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        return MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: _settings.themeMode,
          home: _isAndroid
              ? RootScreen(
                  redial: _redial,
                  settings: _settings,
                  history: _history,
                  targets: _targets,
                )
              : const _UnsupportedPlatformScreen(),
        );
      },
    );
  }
}

class _UnsupportedPlatformScreen extends StatelessWidget {
  const _UnsupportedPlatformScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'This application currently supports Android devices only.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
