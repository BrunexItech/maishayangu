import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/notifications_providers.dart';
import 'data/notifications_repository.dart';

/// §12.4 central inbox for alerts the app detects on the user's own data
/// (budget thresholds, bills due, habit streaks at risk, overdue tasks) —
/// distinct from each module's own local reminder scheduling, which still
/// fires its own device notifications independently of this list.
class NotificationInboxScreen extends ConsumerWidget {
  const NotificationInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notificationsAsync = ref.watch(notificationsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_outlined),
            tooltip: l10n.notificationsSettings,
            onPressed: () => context.push('/notifications/settings'),
          ),
          notificationsAsync.maybeWhen(
            data: (items) => items.any((n) => n.isUnread)
                ? TextButton(
                    onPressed: () async {
                      await ref.read(notificationsRepositoryProvider).markAllRead();
                      invalidateAllNotificationsData(ref);
                    },
                    child: Text(l10n.notificationsMarkAllRead, style: const TextStyle(color: Colors.white)),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => invalidateAllNotificationsData(ref),
          child: notificationsAsync.when(
            data: (items) {
              if (items.isEmpty) {
                return ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Center(child: Text(l10n.notificationsEmpty, textAlign: TextAlign.center)),
                    ),
                  ],
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: items.length,
                itemBuilder: (context, index) => _NotificationTile(notification: items[index]),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l10n.plannerCouldNotLoad)),
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});
  final AppNotification notification;

  Color _severityColor() {
    switch (notification.severity) {
      case 'critical':
        return AppColors.statusNegative;
      case 'warning':
        return AppColors.statusWarning;
      default:
        return AppColors.statusPositive;
    }
  }

  IconData _categoryIcon() {
    switch (notification.category) {
      case 'finance':
        return Icons.account_balance_wallet_outlined;
      case 'habits':
        return Icons.local_fire_department_outlined;
      case 'planner':
        return Icons.task_alt_outlined;
      case 'goals':
        return Icons.flag_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        color: AppColors.statusNegative.withValues(alpha: 0.15),
        child: const Icon(Icons.delete_outline, color: AppColors.statusNegative),
      ),
      onDismissed: (_) async {
        await ref.read(notificationsRepositoryProvider).dismiss(notification.id);
        invalidateAllNotificationsData(ref);
      },
      child: Card(
        color: notification.isUnread ? _severityColor().withValues(alpha: 0.06) : null,
        child: ListTile(
          leading: Icon(_categoryIcon(), color: _severityColor()),
          title: Text(notification.title, style: TextStyle(fontWeight: notification.isUnread ? FontWeight.bold : FontWeight.normal)),
          subtitle: Text(notification.body),
          trailing: notification.isUnread ? Container(width: 10, height: 10, decoration: BoxDecoration(color: _severityColor(), shape: BoxShape.circle)) : null,
          onTap: () async {
            if (notification.isUnread) {
              await ref.read(notificationsRepositoryProvider).markRead(notification.id);
              invalidateAllNotificationsData(ref);
            }
            if (notification.route != null && context.mounted) {
              context.push(notification.route!);
            }
          },
        ),
      ),
    );
  }
}
