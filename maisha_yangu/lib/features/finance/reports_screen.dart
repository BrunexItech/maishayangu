import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';
import 'data/finance_repository.dart';
import 'domain/finance_calculations.dart';
import 'domain/finance_reports.dart';

/// §5.10/§12.3: every report states its date range and a note on its
/// source data, the user picks the range, and a period still in progress
/// is marked incomplete rather than presented as final.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, 1);
  late DateTime _end = DateTime.now();
  bool _isExporting = false;

  Future<void> _pickRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );
    if (picked != null) {
      setState(() {
        _start = picked.start;
        _end = picked.end;
      });
    }
  }

  Future<void> _export(List<FinanceTransaction> transactions, Map<String, String> categoryNames) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isExporting = true);
    try {
      final csv = buildTransactionsCsv(transactions
          .map((t) => (
                occurredAt: t.occurredAt,
                direction: t.direction,
                amountMinor: t.amountMinor,
                counterparty: t.counterparty,
                categoryName: t.categoryId != null ? categoryNames[t.categoryId] : null,
              ))
          .toList());

      final saved = await FilePicker.saveFile(
        fileName: 'maisha-yangu-finance-report.csv',
        bytes: utf8.encode(csv),
        mimeType: 'text/csv',
      );
      if (saved == null) return; // user cancelled the save dialog — not an error

      // §12.3: logged only now that the file is actually written.
      await ref.read(financeRepositoryProvider).logReportExport(
            reportType: 'finance_transactions',
            format: 'csv',
            dataCategories: const ['finance_transactions'],
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.reportsExportSaved)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.reportsExportFailed)));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final transactionsAsync = ref.watch(transactionsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final endOfRange = DateTime(_end.year, _end.month, _end.day, 23, 59, 59);
    final today = DateTime.now();
    final isIncomplete = !DateTime(_end.year, _end.month, _end.day).isBefore(DateTime(today.year, today.month, today.day));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reportsTitle),
        actions: [IconButton(icon: const Icon(Icons.date_range_outlined), tooltip: l10n.reportsDateRangePick, onPressed: () => _pickRange(context))],
      ),
      body: transactionsAsync.when(
        data: (transactions) {
          final inRange = transactions
              .where((t) => !t.occurredAt.isBefore(_start) && !t.occurredAt.isAfter(endOfRange))
              .toList();
          final categoryNames = categoriesAsync.maybeWhen(
            data: (categories) => {for (final c in categories) c.id: c.name},
            orElse: () => <String, String>{},
          );

          if (inRange.isEmpty) {
            return EmptyState(icon: Icons.bar_chart_outlined, message: l10n.reportsNoDataYet);
          }

          final totals = sumIncomeExpense(inRange
              .map((t) => TransactionLike(direction: _parseDirection(t.direction), amountMinor: t.amountMinor))
              .toList());

          final breakdown = expenseBreakdownByCategory(
            inRange
                .map((t) => (direction: _parseDirection(t.direction), amountMinor: t.amountMinor, categoryId: t.categoryId))
                .toList(),
          );

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(l10n.reportsThisMonth, style: Theme.of(context).textTheme.titleMedium),
              Text(
                l10n.reportsDateRange('${_start.day}/${_start.month}/${_start.year}', '${_end.day}/${_end.month}/${_end.year}'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (isIncomplete) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.reportsIncompletePeriod, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.error)),
              ],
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
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: _isExporting ? null : () => _export(inRange, categoryNames),
                icon: _isExporting
                    ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.download_outlined),
                label: Text(l10n.reportsExportCsv),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.reportsCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(transactionsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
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
