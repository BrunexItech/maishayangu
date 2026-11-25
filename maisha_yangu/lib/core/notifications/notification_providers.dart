import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'notification_scheduler.dart';

/// One scheduler instance for the app's lifetime.
final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) => NotificationScheduler());
