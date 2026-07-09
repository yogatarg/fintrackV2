// lib/data/local/repositories/local_budget_repository.dart

import '../../../core/database/app_database.dart';
import '../daos/budget_dao.dart';

class LocalBudgetRepository {
  final BudgetDao _dao;

  LocalBudgetRepository(this._dao);

  Stream<List<BudgetWithCategory>> watchAll() => _dao.watchAllBudgets();

  Stream<List<BudgetWithCategory>> watchActive() => _dao.watchActiveBudgets();

  Future<List<Budget>> getAll() => _dao.getAllBudgets();

  Future<int> create(BudgetsCompanion data) => _dao.createBudget(data);

  Future<void> update(int id, BudgetsCompanion data) =>
      _dao.updateBudget(id, data);

  Future<void> delete(int id) => _dao.deleteBudget(id);

  Future<void> syncSpent(
    int budgetId,
    int categoryId,
    DateTime start,
    DateTime end,
  ) =>
      _dao.syncSpentAmount(budgetId, categoryId, start, end);
}
