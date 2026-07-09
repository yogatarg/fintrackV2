// lib/data/local/repositories/local_transaction_repository.dart

import '../../../core/database/app_database.dart';
import '../daos/transaction_dao.dart';

class LocalTransactionRepository {
  final TransactionDao _dao;

  LocalTransactionRepository(this._dao);

  Stream<List<TransactionWithDetails>> watchAll({
    String? type,
    int? walletId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
  }) =>
      _dao.watchAllTransactions(
        type: type,
        walletId: walletId,
        categoryId: categoryId,
        startDate: startDate,
        endDate: endDate,
      );

  Future<List<Transaction>> getAll() => _dao.getAllTransactions();

  Future<double> getMonthlyTotal(String type, DateTime month) =>
      _dao.getMonthlyTotal(type, month);

  Future<Map<int, double>> getExpenseByCategory(DateTime month) =>
      _dao.getExpenseByCategory(month);

  Future<List<MonthlyTrendData>> getMonthlyTrend(int monthCount) =>
      _dao.getMonthlyTrend(monthCount);

  Future<int> create(TransactionsCompanion data) =>
      _dao.createTransaction(data);

  Future<void> update(int id, TransactionsCompanion data, Transaction old) =>
      _dao.updateTransaction(id, data, old);

  Future<void> delete(Transaction transaction) =>
      _dao.deleteTransaction(transaction);
}
