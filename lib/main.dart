import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_info.dart';
import 'controllers/auto_redial_controller.dart';
import 'controllers/history_controller.dart';
import 'controllers/session_recorder.dart';
import 'controllers/settings_controller.dart';
import 'screens/root_screen.dart';
import 'services/android_call_service.dart';
import 'services/call_service.dart';
import 'services/history_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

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

  // Created once for the app's lifetime so widget rebuilds never start a
  // second session or reset the current one.
  late final CallService _calls = widget.callService ?? AndroidCallService();
  late final AutoRedialController _redial = AutoRedialController(_calls);
  late final SettingsController _settings = SettingsController(
    SettingsService(),
    _calls,
  );
  late final HistoryController _history = HistoryController(HistoryService());
  SessionRecorder? _recorder;

  @override
  void initState() {
    super.initState();
    if (!_isAndroid) return;
    // Listen before any session can run so every session is recorded.
    _recorder = SessionRecorder(
      redial: _redial,
      history: _history,
      isEnabled: () => _settings.saveHistory,
    );
    _settings.load();
    _history.load();
  }

  @override
  void dispose() {
    _recorder?.dispose();
    if (_isAndroid) {
      _redial.dispose();
      _settings.dispose();
      _history.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: _isAndroid
          ? RootScreen(redial: _redial, settings: _settings, history: _history)
          : const _UnsupportedPlatformScreen(),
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
