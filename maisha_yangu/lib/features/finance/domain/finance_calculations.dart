/// Pure finance calculations — spec §5. Mirrors
/// backend/src/modules/finance/domain.ts so client and server never drift
/// apart on the formulas (§14.2 layer 3: pure, fully unit-tested domain
/// logic). All money amounts are integer minor units (cents), never doubles.
library;

enum TransactionDirection { income, expense, transfer, fee }

class TransactionLike {
  const TransactionLike({required this.direction, required this.amountMinor});

  final TransactionDirection direction;
  final int amountMinor;
}

/// §5.4: transfers between a user's own accounts MUST NOT count as income or
/// expense.
bool isCountedTowardCashFlow(TransactionDirection direction) {
  return direction == TransactionDirection.income ||
      direction == TransactionDirection.expense ||
      direction == TransactionDirection.fee;
}

class IncomeExpenseTotals {
  const IncomeExpenseTotals({required this.incomeMinor, required this.expenseMinor});

  final int incomeMinor;
  final int expenseMinor;
}

IncomeExpenseTotals sumIncomeExpense(List<TransactionLike> transactions) {
  var incomeMinor = 0;
  var expenseMinor = 0;
  for (final t in transactions) {
    if (t.direction == TransactionDirection.income) incomeMinor += t.amountMinor;
    if (t.direction == TransactionDirection.expense || t.direction == TransactionDirection.fee) {
      expenseMinor += t.amountMinor;
    }
  }
  return IncomeExpenseTotals(incomeMinor: incomeMinor, expenseMinor: expenseMinor);
}

/// §5.5: projected = spent_so_far ÷ days_elapsed × days_in_period. Callers
/// only display this once daysElapsed >= 3, per spec.
int projectedSpend({required int spentSoFarMinor, required int daysElapsed, required int daysInPeriod}) {
  if (daysElapsed <= 0) return 0;
  return ((spentSoFarMinor / daysElapsed) * daysInPeriod).round();
}

class SafeToSpendResult {
  const SafeToSpendResult({
    required this.totalMinor,
    required this.perDayMinor,
    required this.isShort,
    required this.shortByMinor,
  });

  final int totalMinor;
  final int perDayMinor;
  final bool isShort;
  final int shortByMinor;
}

/// §5.6: SafeToSpend = Σ(included account balances) − bills due before d
/// − planned savings before d − reserve. Every component the formula uses is
/// returned so the UI can show its own working, never just a final number.
SafeToSpendResult calculateSafeToSpend({
  required List<int> includedAccountBalancesMinor,
  required int billsDueBeforeEndMinor,
  required int plannedSavingsBeforeEndMinor,
  required int reserveMinor,
  required int daysRemainingUntilEnd,
}) {
  final balanceTotal = includedAccountBalancesMinor.fold<int>(0, (a, b) => a + b);
  final totalMinor = balanceTotal - billsDueBeforeEndMinor - plannedSavingsBeforeEndMinor - reserveMinor;
  final perDayMinor = daysRemainingUntilEnd > 0 ? (totalMinor / daysRemainingUntilEnd).floor() : totalMinor;

  return SafeToSpendResult(
    totalMinor: totalMinor,
    perDayMinor: perDayMinor,
    isShort: totalMinor < 0,
    shortByMinor: totalMinor < 0 ? totalMinor.abs() : 0,
  );
}

/// §6.2: the M-Pesa transaction code is the de-duplication key across
/// manual, paste and statement capture.
bool isDuplicateMpesaCode(Set<String> existingCodes, String? candidateCode) {
  if (candidateCode == null) return false;
  return existingCodes.contains(candidateCode);
}
