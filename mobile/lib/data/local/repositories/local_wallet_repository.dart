// lib/data/local/repositories/local_wallet_repository.dart

import '../../../core/database/app_database.dart';
import '../daos/wallet_dao.dart';

class LocalWalletRepository {
  final WalletDao _dao;

  LocalWalletRepository(this._dao);

  Stream<List<Wallet>> watchAll() => _dao.watchAllWallets();

  Future<List<Wallet>> getAll() => _dao.getAllWallets();

  Future<int> create(WalletsCompanion data) => _dao.createWallet(data);

  Future<void> update(int id, WalletsCompanion data) =>
      _dao.updateWallet(id, data);

  Future<void> delete(int id) => _dao.deleteWallet(id);

  Future<double> getTotalBalance() => _dao.getTotalBalance();
}
