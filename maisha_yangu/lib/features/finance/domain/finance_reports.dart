import 'finance_calculations.dart';

/// §5.10 reports — pure aggregation, so "the numbers match the source
/// records" (spec acceptance criterion) is just arithmetic over the same
/// list the transactions screen renders, never a separate computation that
/// could drift from it.
class CategoryBreakdownEntry {
  const CategoryBreakdownEntry({required this.categoryId, required this.totalMinor});
  final String? categoryId; // null = uncategorised
  final int totalMinor;
}

/// Groups expense+fee transactions by category, descending by amount —
/// transfers are excluded by [isCountedTowardCashFlow] just like every
/// other cash-flow calculation in this codebase (§5.4).
List<CategoryBreakdownEntry> expenseBreakdownByCategory(
  List<({TransactionDirection direction, int amountMinor, String? categoryId})> transactions,
) {
  final totals = <String?, int>{};
  for (final t in transactions) {
    if (t.direction != TransactionDirection.expense && t.direction != TransactionDirection.fee) continue;
    totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amountMinor;
  }

  final entries = totals.entries.map((e) => CategoryBreakdownEntry(categoryId: e.key, totalMinor: e.value)).toList();
  entries.sort((a, b) => b.totalMinor.compareTo(a.totalMinor));
  return entries;
}
