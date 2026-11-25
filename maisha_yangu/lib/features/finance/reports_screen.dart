import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';
import 'domain/finance_calculations.dart';
import 'domain/finance_reports.dart';

/// §5.10: every report states its date range and a note on its source
/// data — no decorative numbers (§1 convention).
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final transactionsAsync = ref.watch(transactionsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportsTitle)),
      body: transactionsAsync.when(
        data: (transactions) {
          final thisMonth = transactions.where((t) => !t.occurredAt.isBefore(startOfMonth)).toList();
          if (thisMonth.isEmpty) {
            return EmptyState(icon: Icons.bar_chart_outlined, message: l10n.reportsNoDataYet);
          }

          final totals = sumIncomeExpense(thisMonth
              .map((t) => TransactionLike(direction: _parseDirection(t.direction), amountMinor: t.amountMinor))
              .toList());

          final breakdown = expenseBreakdownByCategory(
            thisMonth
                .map((t) => (direction: _parseDirection(t.direction), amountMinor: t.amountMinor, categoryId: t.categoryId))
                .toList(),
          );

          final categoryNames = categoriesAsync.maybeWhen(
            data: (categories) => {for (final c in categories) c.id: c.name},
            orElse: () => <String, String>{},
          );

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(l10n.reportsThisMonth, style: Theme.of(context).textTheme.titleMedium),
              Text(
                l10n.reportsDateRange('${startOfMonth.day}/${startOfMonth.month}', '${now.day}/${now.month}'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StatTile(label: l10n.reportsTotalIncome, value: formatMinorAsKsh(totals.incomeMinor)),
                  _StatTile(label: l10n.reportsTotalExpense, value: formatMinorAsKsh(totals.expenseMinor)),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.reportsByCategory, style: Theme.of(context).textTheme.titleMedium),
              ...breakdown.map((entry) => ListTile(
                    title: Text(entry.categoryId != null ? (categoryNames[entry.categoryId] ?? entry.categoryId!) : '—'),
                    trailing: Text(formatMinorAsKsh(entry.totalMinor)),
                  )),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.reportsSourceNote, style: Theme.of(context).textTheme.labelSmall),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load report.')),
      ),
    );
  }

  TransactionDirection _parseDirection(String direction) {
    return TransactionDirection.values.firstWhere((d) => d.name == direction, orElse: () => TransactionDirection.expense);
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}
