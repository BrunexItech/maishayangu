import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';

/// §5.8 repayment planner. Explicitly labelled "not financial advice" —
/// that label travels with the schedule everywhere it's shown, never
/// dropped on the way to the screen.
class DebtPayoffScreen extends ConsumerStatefulWidget {
  const DebtPayoffScreen({super.key});

  @override
  ConsumerState<DebtPayoffScreen> createState() => _DebtPayoffScreenState();
}

class _DebtPayoffScreenState extends ConsumerState<DebtPayoffScreen> {
  final _extraController = TextEditingController();
  String _method = 'avalanche';
  List<dynamic>? _schedule;
  bool _isLoading = false;

  @override
  void dispose() {
    _extraController.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    setState(() => _isLoading = true);
    try {
      final result = await ref.read(financeRepositoryProvider).getDebtPayoffPlan(
            method: _method,
            extraMonthlyMinor: parseAmountMinor(_extraController.text) ?? 0,
          );
      setState(() => _schedule = result['schedule'] as List<dynamic>);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final debtsAsync = ref.watch(debtsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.debtPayoffTitle)),
      body: debtsAsync.when(
        data: (debts) {
          if (debts.isEmpty) {
            return EmptyState(icon: Icons.calculate_outlined, message: l10n.debtPayoffNoDebts);
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _method,
                decoration: InputDecoration(labelText: l10n.debtPayoffMethod),
                items: [
                  DropdownMenuItem(value: 'avalanche', child: Text(l10n.debtPayoffAvalanche)),
                  DropdownMenuItem(value: 'snowball', child: Text(l10n.debtPayoffSnowball)),
                ],
                onChanged: (value) => setState(() => _method = value!),
              ),
              const SizedBox(height: AppSpacing.md),
              AmountInput(controller: _extraController, label: l10n.debtPayoffExtraMonthly),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: _isLoading ? null : _calculate,
                child: _isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.debtPayoffCalculate),
              ),
              if (_schedule != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(l10n.debtPayoffNotAdvice, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: AppSpacing.sm),
                ..._groupByMonth(_schedule!).entries.map((entry) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.financeAccent,
                                  child: Icon(Icons.event_note, size: 18, color: Theme.of(context).colorScheme.primary),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  l10n.debtPayoffMonthLabel(entry.key.toString()),
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            ...entry.value.map((step) => Padding(
                                  padding: const EdgeInsets.only(left: 44, top: 2),
                                  child: Text(
                                    'Payment: ${formatMinorAsKsh(step['paymentMinor'] as int)} — '
                                    'remaining: ${formatMinorAsKsh(step['remainingBalanceMinor'] as int)}',
                                  ),
                                )),
                          ],
                        ),
                      ),
                    )),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.financeCouldNotLoadDebts,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(debtsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }

  Map<int, List<Map<String, dynamic>>> _groupByMonth(List<dynamic> schedule) {
    final grouped = <int, List<Map<String, dynamic>>>{};
    for (final step in schedule.cast<Map<String, dynamic>>()) {
      final month = step['monthIndex'] as int;
      grouped.putIfAbsent(month, () => []).add(step);
    }
    return grouped;
  }
}
