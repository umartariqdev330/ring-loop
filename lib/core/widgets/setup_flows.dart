import 'package:flutter/material.dart';

import '../../features/session/controllers/auto_redial_controller.dart';
import '../../features/settings/controllers/settings_controller.dart';
import '../constants/app_info.dart';
import '../services/call_service.dart';

/// Explains, requests and (if permanently denied) routes to Settings.
/// Returns true when the required phone permissions are granted.
Future<bool> ensurePhonePermissions(
  BuildContext context,
  AutoRedialController controller,
) async {
  var status = await controller.checkPermissions();
  if (status == PhonePermissionStatus.granted) return true;
  if (!context.mounted || !await _showRationale(context)) return false;

  status = await controller.requestPermissions();
  if (!context.mounted) return false;
  switch (status) {
    case PhonePermissionStatus.granted:
      return true;
    case PhonePermissionStatus.permanentlyDenied:
      await _showSettingsDialog(
        context,
        icon: Icons.block_rounded,
        title: 'Permission disabled',
        message:
            'Phone permission is disabled.\n\nPlease enable the Phone '
            'permissions from Android Settings to make outgoing calls.',
        action: 'Open settings',
        onAction: controller.openAppSettings,
      );
    case PhonePermissionStatus.denied:
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Phone permissions were not granted. No call was placed.',
          ),
        ),
      );
  }
  return false;
}

/// Turns the default Phone app role on (Android dialog) or explains how to
/// turn it off (Android only lets the user hand the role to another app).
Future<void> changeDefaultPhoneApp(
  BuildContext context,
  SettingsController settings, {
  required bool turnOn,
}) async {
  if (turnOn) {
    final isDefault = await settings.requestDefaultDialer();
    if (isDefault || !context.mounted) return;
    await _showSettingsDialog(
      context,
      icon: Icons.phone_android_rounded,
      title: 'Turn on in Settings',
      message:
          'Android did not switch the Phone app. Open Default apps → Phone '
          'app and choose $appName.',
      action: 'Open Default apps',
      onAction: settings.openDefaultAppsSettings,
    );
  } else {
    await _showSettingsDialog(
      context,
      icon: Icons.phone_android_rounded,
      title: 'Turn off Default Phone app',
      message:
          'Android does not let an app switch itself off. In the next screen '
          'open "Phone app" and choose your previous Phone app (for example '
          '"Phone"). Auto-redial is paused until you turn this back on.',
      action: 'Open Default apps',
      onAction: settings.openDefaultAppsSettings,
    );
  }
}

Future<bool> _showRationale(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.lock_open_rounded),
      title: const Text('Phone permissions needed'),
      content: const Text(
        '$appName needs:\n\n'
        '• Phone – to place calls and see when a call starts and ends.\n'
        '• Contacts and notifications (optional) – names and alerts on the '
        'call screen.\n\n'
        'Nothing leaves your device.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<void> _showSettingsDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String action,
  required Future<void> Function() onAction,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(icon),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () {
            Navigator.pop(context);
            onAction();
          },
          child: Text(action),
        ),
      ],
    ),
  );
}
