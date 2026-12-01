/// Normalizes user input to an E.164 number, or returns null if invalid.
///
/// Supported:
/// * Pakistani mobile, national:      03001234567   -> +923001234567
/// * Pakistani mobile, no plus:       923001234567  -> +923001234567
/// * International with 00 prefix:    00923001234567 -> +923001234567
/// * Any E.164 number:                +923001234567, +441234567890
///
/// Anything else (including short codes) is rejected rather than guessed.
String? normalizePhoneNumber(String input) {
  // Drop common formatting characters only.
  final cleaned = input.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  if (cleaned.isEmpty) return null;
  if (!RegExp(r'^\+?\d+$').hasMatch(cleaned)) return null;

  if (RegExp(r'^03\d{9}$').hasMatch(cleaned)) {
    return '+92${cleaned.substring(1)}';
  }
  if (RegExp(r'^923\d{9}$').hasMatch(cleaned)) {
    return '+$cleaned';
  }

  final international = cleaned.startsWith('00')
      ? '+${cleaned.substring(2)}'
      : cleaned;
  if (!international.startsWith('+')) return null;

  if (international.startsWith('+92')) {
    // Mobile: +92 3XX XXXXXXX. Landline: 8–10 digit national number.
    final valid = RegExp(
      r'^\+92(3\d{9}|[2-9]\d{7,9})$',
    ).hasMatch(international);
    return valid ? international : null;
  }
  // Generic E.164: up to 15 digits, no leading zero in the country code.
  return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(international)
      ? international
      : null;
}

/// Readable form for display, e.g. +923001234567 -> +92 300 1234567.
/// Other numbers are shown unchanged.
String formatPhoneNumber(String number) {
  final match = RegExp(r'^\+92(3\d{2})(\d{7})$').firstMatch(number);
  if (match == null) return number;
  return '+92 ${match[1]} ${match[2]}';
}

/// Redacts a number for logs, e.g. +923001234567 -> +92300******7.
String redactPhoneNumber(String number) {
  if (number.length <= 7) return '***';
  final hidden = number.length - 7;
  return '${number.substring(0, 6)}${'*' * hidden}${number.substring(number.length - 1)}';
}
