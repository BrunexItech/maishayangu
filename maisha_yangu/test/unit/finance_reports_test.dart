import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/finance/domain/finance_calculations.dart';
import 'package:maisha_yangu/features/finance/domain/finance_reports.dart';

void main() {
  group('expenseBreakdownByCategory (§5.10: numbers must match source records)', () {
    test('groups expenses by category and sorts descending', () {
      final result = expenseBreakdownByCategory([
        (direction: TransactionDirection.expense, amountMinor: 5000, categoryId: 'food'),
        (direction: TransactionDirection.expense, amountMinor: 3000, categoryId: 'transport'),
        (direction: TransactionDirection.expense, amountMinor: 2000, categoryId: 'food'),
      ]);

      expect(result, hasLength(2));
      expect(result.first.categoryId, 'food');
      expect(result.first.totalMinor, 7000);
      expect(result.last.categoryId, 'transport');
      expect(result.last.totalMinor, 3000);
    });

    test('excludes transfers and income, per §5.4', () {
      final result = expenseBreakdownByCategory([
        (direction: TransactionDirection.income, amountMinor: 100000, categoryId: 'salary'),
        (direction: TransactionDirection.transfer, amountMinor: 20000, categoryId: null),
        (direction: TransactionDirection.expense, amountMinor: 1500, categoryId: 'food'),
      ]);
      expect(result, hasLength(1));
      expect(result.single.totalMinor, 1500);
    });

    test('counts fees as expense, consistent with sumIncomeExpense', () {
      final result = expenseBreakdownByCategory([
        (direction: TransactionDirection.fee, amountMinor: 50, categoryId: null),
      ]);
      expect(result.single.totalMinor, 50);
    });

    test('groups uncategorised transactions under a null key rather than dropping them', () {
      final result = expenseBreakdownByCategory([
        (direction: TransactionDirection.expense, amountMinor: 1000, categoryId: null),
      ]);
      expect(result.single.categoryId, isNull);
      expect(result.single.totalMinor, 1000);
    });
  });
}
