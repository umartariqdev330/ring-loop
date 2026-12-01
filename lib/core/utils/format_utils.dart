import 'package:flutter/material.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "45 s", "1 min", "2 min 30 s".
String formatSeconds(int seconds) {
  if (seconds < 0) return '0 s';
  if (seconds < 60) return '$seconds s';
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return rest == 0 ? '$minutes min' : '$minutes min $rest s';
}

/// Compact badge version: "20s", "1m", "2m 30s".
String formatSecondsCompact(int seconds) {
  if (seconds < 0) return '0s';
  if (seconds < 60) return '${seconds}s';
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return rest == 0 ? '${minutes}m' : '${minutes}m ${rest}s';
}

/// "Today, 11:40 AM", "Yesterday, 9:05 PM", "12 Oct, 8:00 AM".
String formatDateTime(BuildContext context, DateTime time, {DateTime? now}) {
  final today = DateUtils.dateOnly(now ?? DateTime.now());
  final day = DateUtils.dateOnly(time);
  final clock = TimeOfDay.fromDateTime(time).format(context);
  final difference = today.difference(day).inDays;
  if (difference == 0) return 'Today, $clock';
  if (difference == 1) return 'Yesterday, $clock';
  return '${time.day} ${_months[time.month - 1]}, $clock';
}
