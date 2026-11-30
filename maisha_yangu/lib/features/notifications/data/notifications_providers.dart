import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(apiClientProvider)),
);

/// Runs server-side detection then returns the resulting inbox — every
/// screen that reads this sees up-to-date alerts without a separate "sync"
/// step, since refresh() is idempotent (dedup_key-backed).
final notificationsListProvider = FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  final repo = ref.watch(notificationsRepositoryProvider);
  await repo.refresh();
  return repo.list();
});

final unreadNotificationCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(notificationsRepositoryProvider);
  await repo.refresh();
  return repo.unreadCount();
});

final notificationPreferencesProvider = FutureProvider.autoDispose<List<NotificationPreference>>(
  (ref) => ref.watch(notificationsRepositoryProvider).listPreferences(),
);

void invalidateAllNotificationsData(WidgetRef ref) {
  ref.invalidate(notificationsListProvider);
  ref.invalidate(unreadNotificationCountProvider);
}
