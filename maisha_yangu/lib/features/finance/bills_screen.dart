import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../core/notifications/notification_providers.dart';
import 'data/finance_providers.dart';
import 'data/finance_repository.dart';

const _defaultReminderOffsetMinutes = 1440; // 24h before, matches the backend default

/// §5.9: rent, KPLC, water, school fees, SHA contributions, subscriptions,
/// loan repayments and chama dates. Recurrence generation is Phase 2 scope
/// (recurring_rules exists in the schema but isn't wired up yet) — this
/// covers one-off and manually re-added bills for now.
class BillsScreen extends ConsumerWidget {
  const BillsScreen({super.key});

  Future<void> _addBill(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    var dueDate = DateTime.now().add(const Duration(days: 7));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.financeNewBill),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.financeBillTitle)),
              AmountInput(controller: amountController, label: l10n.financeAmountOptional),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.financeDueDate),
                subtitle: Text('${dueDate.day}/${dueDate.month}/${dueDate.year}'),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: dueDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                  );
                  if (picked != null) setState(() => dueDate = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );
    if (confirmed != true || titleController.text.trim().isEmpty) return;
    final title = titleController.text.trim();

    final bill = await ref.read(financeRepositoryProvider).createBill(
          title: title,
          amountMinor: parseAmountMinor(amountController.text),
          dueDate: dueDate,
        );
    ref.invalidate(billsProvider);

    if (context.mounted) {
      await _maybeScheduleReminder(context, ref, bill: bill, title: title, dueDate: dueDate);
    }
  }

  /// §4.1 just-in-time permissions: explained right before the first time a
  /// reminder is actually needed, not as a blanket request at app launch.
  Future<void> _maybeScheduleReminder(
    BuildContext context,
    WidgetRef ref, {
    required Bill bill,
    required String title,
    required DateTime dueDate,
  }) async {
    final l10n = AppLocalizations.of(context);
    final wantsReminder = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.notificationsPermissionTitle),
        content: Text(l10n.notificationsPermissionBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.notificationsPermissionSkip)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.notificationsPermissionAllow)),
        ],
      ),
    );
    if (wantsReminder != true) return;

    final scheduler = ref.read(notificationSchedulerProvider);
    final granted = await scheduler.requestPermission();
    if (!granted) return;

    await scheduler.scheduleBillReminder(
      billId: bill.id,
      title: title,
      body: l10n.financeBillDueOn('${dueDate.day}/${dueDate.month}/${dueDate.year}'),
      dueAt: dueDate,
      offsetMinutes: _defaultReminderOffsetMinutes,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final billsAsync = ref.watch(billsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.financeBillsTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addBill(context, ref),
        child: const Icon(Icons.add),
      ),
      body: billsAsync.when(
        data: (bills) {
          if (bills.isEmpty) {
            return EmptyState(icon: Icons.receipt_outlined, message: l10n.financeNoBillsYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: bills.length,
            itemBuilder: (context, index) => _BillTile(bill: bills[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.financeCouldNotLoadBills,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(billsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _BillTile extends ConsumerWidget {
  const _BillTile({required this.bill});
  final Bill bill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isPaid = bill.status == 'paid';
    final statusColor = isPaid ? AppColors.statusPositive : AppColors.statusWarning;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.12),
          child: Icon(isPaid ? Icons.check_circle_outline : Icons.receipt_long_outlined, color: statusColor),
        ),
        title: Text(bill.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          '${l10n.financeBillDueOn('${bill.dueDate.day}/${bill.dueDate.month}/${bill.dueDate.year}')} · '
          '${isPaid ? l10n.financeBillPaid : l10n.financeBillUnpaid}',
          style: TextStyle(color: statusColor),
        ),
        trailing: bill.amountMinor != null
            ? Text(formatMinorAsKsh(bill.amountMinor!), style: const TextStyle(fontWeight: FontWeight.bold))
            : null,
        onLongPress: isPaid
            ? null
            : () async {
                await ref.read(financeRepositoryProvider).markBillPaid(bill.id);
                await ref.read(notificationSchedulerProvider).cancelBillReminder(bill.id);
                ref.invalidate(billsProvider);
              },
      ),
    );
  }
}
