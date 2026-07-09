// lib/data/local/daos/wallet_dao.dart

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../tables/wallet_table.dart';

part 'wallet_dao.g.dart';

@DriftAccessor(tables: [Wallets])
class WalletDao extends DatabaseAccessor<AppDatabase> with _$WalletDaoMixin {
  WalletDao(super.db);

  Stream<List<Wallet>> watchAllWallets() {
    return (select(wallets)
          ..where((w) => w.isDeleted.equals(false))
          ..orderBy([(w) => OrderingTerm.asc(w.createdAt)]))
        .watch();
  }

  Future<List<Wallet>> getAllWallets() {
    return select(wallets).get();
  }

  Future<int> createWallet(WalletsCompanion wallet) {
    return into(wallets).insert(wallet);
  }

  Future<void> updateWallet(int id, WalletsCompanion wallet) {
    return (update(wallets)..where((w) => w.id.equals(id))).write(wallet);
  }

  Future<void> deleteWallet(int id) {
    return (update(wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<double> getTotalBalance() async {
    final sum = wallets.balance.sum();
    final query = selectOnly(wallets)
      ..addColumns([sum])
      ..where(wallets.isDeleted.equals(false));
    final row = await query.getSingle();
    return row.read(sum) ?? 0.0;
  }
}
