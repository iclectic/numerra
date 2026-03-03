import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database.dart';
import '../repository/ledger_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return LedgerRepository(db);
});
