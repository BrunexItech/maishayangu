import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/utilities/phone.dart';

void main() {
  group('Kenyan phone normalization (§1: accept 07xx and 01xx, store E.164)', () {
    test('accepts 07xx local format', () {
      expect(normalizeKenyanPhone('0712345678'), '+254712345678');
    });

    test('accepts 01xx local format', () {
      expect(normalizeKenyanPhone('0112345678'), '+254112345678');
    });

    test('accepts already-E.164 input', () {
      expect(normalizeKenyanPhone('+254712345678'), '+254712345678');
    });

    test('accepts 254-prefixed input without the plus', () {
      expect(normalizeKenyanPhone('254712345678'), '+254712345678');
    });

    test('tolerates spaces and dashes', () {
      expect(normalizeKenyanPhone('0712 345 678'), '+254712345678');
      expect(normalizeKenyanPhone('0712-345-678'), '+254712345678');
    });

    test('rejects an invalid number instead of throwing', () {
      expect(normalizeKenyanPhone('12345'), isNull);
      expect(normalizeKenyanPhone('not a phone'), isNull);
      expect(normalizeKenyanPhone(''), isNull);
    });
  });
}
