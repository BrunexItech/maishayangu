import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_providers.dart';
import '../sync/sync_service.dart';
import 'app_database.dart';

/// One database instance for the app's lifetime — never recreated per
/// screen, or the local cache would be dropped and recreated on every
/// rebuild.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(ref.watch(appDatabaseProvider), ref.watch(apiClientProvider)),
);
