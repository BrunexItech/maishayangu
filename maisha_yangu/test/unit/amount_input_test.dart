import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/app/shared_widgets/amount_input.dart';

void main() {
  group('parseAmountMinor (§5: amounts are integer minor units, never a double)', () {
    test('parses a whole-shilling amount to minor units', () {
      expect(parseAmountMinor('500'), 50000);
    });

    test('parses a decimal amount correctly', () {
      expect(parseAmountMinor('500.50'), 50050);
    });

    test('tolerates thousands separators', () {
      expect(parseAmountMinor('1,250'), 125000);
    });

    test('rejects zero, negative and non-numeric input', () {
      expect(parseAmountMinor('0'), isNull);
      expect(parseAmountMinor('-50'), isNull);
      expect(parseAmountMinor('abc'), isNull);
      expect(parseAmountMinor(''), isNull);
    });
  });

  group('formatMinorAsKsh', () {
    test('formats a whole-shilling amount without decimals', () {
      expect(formatMinorAsKsh(125000), 'KSh 1250');
    });

    test('formats a fractional amount with two decimals', () {
      expect(formatMinorAsKsh(50050), 'KSh 500.50');
    });
  });
}
