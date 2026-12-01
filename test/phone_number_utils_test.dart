import 'package:auto_redial/core/utils/phone_number_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizePhoneNumber', () {
    test('normalizes supported Pakistani formats', () {
      expect(normalizePhoneNumber('03001234567'), '+923001234567');
      expect(normalizePhoneNumber('923001234567'), '+923001234567');
      expect(normalizePhoneNumber('+923001234567'), '+923001234567');
      expect(normalizePhoneNumber('00923001234567'), '+923001234567');
    });

    test('strips whitespace and formatting characters', () {
      expect(normalizePhoneNumber('  0300-123 4567 '), '+923001234567');
      expect(normalizePhoneNumber('+92 (300) 123-4567'), '+923001234567');
    });

    test('accepts other E.164 numbers unchanged', () {
      expect(normalizePhoneNumber('+441234567890'), '+441234567890');
      expect(normalizePhoneNumber('+924212345678'), '+924212345678');
    });

    test('rejects invalid input', () {
      expect(normalizePhoneNumber(''), isNull);
      expect(normalizePhoneNumber('   '), isNull);
      expect(normalizePhoneNumber('abc'), isNull);
      expect(normalizePhoneNumber('123'), isNull);
      expect(normalizePhoneNumber('1122'), isNull);
      expect(normalizePhoneNumber('0300123456'), isNull); // too short
      expect(normalizePhoneNumber('030012345678'), isNull); // too long
      expect(normalizePhoneNumber('+9230012345678'), isNull);
      expect(normalizePhoneNumber('3001234567'), isNull); // ambiguous
      expect(normalizePhoneNumber('+0123456789'), isNull);
      expect(normalizePhoneNumber('03001234567#'), isNull);
    });
  });

  test('redactPhoneNumber hides the middle digits', () {
    expect(redactPhoneNumber('+923001234567'), '+92300******7');
    expect(redactPhoneNumber('123'), '***');
  });
}
