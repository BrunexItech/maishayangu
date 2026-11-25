import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_providers.dart';
import 'offline_transaction_service.dart';

final offlineTransactionServiceProvider = Provider<OfflineTransactionService>(
  (ref) => OfflineTransactionService(ref.watch(appDatabaseProvider), ref.watch(syncServiceProvider)),
);
