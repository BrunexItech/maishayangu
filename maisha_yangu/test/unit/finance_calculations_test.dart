import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/finance/domain/finance_calculations.dart';

void main() {
  group('transfers never count as income or expense (§5.4)', () {
    test('excludes transfer direction from cash flow', () {
      expect(isCountedTowardCashFlow(TransactionDirection.transfer), isFalse);
      expect(isCountedTowardCashFlow(TransactionDirection.income), isTrue);
      expect(isCountedTowardCashFlow(TransactionDirection.expense), isTrue);
      expect(isCountedTowardCashFlow(TransactionDirection.fee), isTrue);
    });

    test('sumIncomeExpense ignores transfers but counts fees as expense', () {
      final totals = sumIncomeExpense(const [
        TransactionLike(direction: TransactionDirection.income, amountMinor: 10000),
        TransactionLike(direction: TransactionDirection.expense, amountMinor: 3000),
        TransactionLike(direction: TransactionDirection.transfer, amountMinor: 5000),
        TransactionLike(direction: TransactionDirection.fee, amountMinor: 50),
      ]);
      expect(totals.incomeMinor, 10000);
      expect(totals.expenseMinor, 3050);
    });
  });

  group('projected overspend (§5.5)', () {
    test('matches spent_so_far / days_elapsed * days_in_period', () {
      expect(
        projectedSpend(spentSoFarMinor: 9000, daysElapsed: 3, daysInPeriod: 30),
        90000,
      );
    });

    test('returns 0 instead of dividing by zero when no days have elapsed', () {
      expect(projectedSpend(spentSoFarMinor: 1000, daysElapsed: 0, daysInPeriod: 30), 0);
    });
  });

  group('safe-to-spend (§5.6)', () {
    test('is reproducible from its stated components', () {
      final result = calculateSafeToSpend(
        includedAccountBalancesMinor: const [50000, 20000],
        billsDueBeforeEndMinor: 15000,
        plannedSavingsBeforeEndMinor: 5000,
        reserveMinor: 2000,
        daysRemainingUntilEnd: 10,
      );
      expect(result.totalMinor, 48000);
      expect(result.perDayMinor, 4800);
      expect(result.isShort, isFalse);
    });

    test('flags a shortfall with the exact amount', () {
      final result = calculateSafeToSpend(
        includedAccountBalancesMinor: const [10000],
        billsDueBeforeEndMinor: 15000,
        plannedSavingsBeforeEndMinor: 0,
        reserveMinor: 0,
        daysRemainingUntilEnd: 5,
      );
      expect(result.totalMinor, -5000);
      expect(result.isShort, isTrue);
      expect(result.shortByMinor, 5000);
    });
  });

  group('M-Pesa de-duplication key (§6.2)', () {
    test('flags an already-imported transaction code', () {
      final existing = {'TKA1B2C3D4'};
      expect(isDuplicateMpesaCode(existing, 'TKA1B2C3D4'), isTrue);
      expect(isDuplicateMpesaCode(existing, 'TKZ9Y8X7W6'), isFalse);
      expect(isDuplicateMpesaCode(existing, null), isFalse);
    });
  });
}
