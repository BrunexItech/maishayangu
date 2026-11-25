import 'package:csv/csv.dart';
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

/// §12.3: "charts and totals match the source records" — this writes out
/// exactly the rows the report screen already renders, nothing recomputed
/// or summarised differently for the file.
String buildTransactionsCsv(
  List<({DateTime occurredAt, String direction, int amountMinor, String? counterparty, String? categoryName})> transactions,
) {
  final rows = <List<dynamic>>[
    ['Date', 'Type', 'Category', 'Counterparty', 'Amount (KES)'],
    for (final t in transactions)
      [
        '${t.occurredAt.year.toString().padLeft(4, '0')}-${t.occurredAt.month.toString().padLeft(2, '0')}-${t.occurredAt.day.toString().padLeft(2, '0')}',
        t.direction,
        t.categoryName ?? '',
        t.counterparty ?? '',
        (t.amountMinor / 100).toStringAsFixed(2),
      ],
  ];
  return Csv().encode(rows);
}
