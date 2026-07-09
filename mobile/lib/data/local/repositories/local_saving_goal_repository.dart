// lib/data/local/repositories/local_saving_goal_repository.dart

import '../../../core/database/app_database.dart';
import '../daos/saving_goal_dao.dart';

class LocalSavingGoalRepository {
  final SavingGoalDao _dao;

  LocalSavingGoalRepository(this._dao);

  Stream<List<SavingGoal>> watchAll() => _dao.watchAllGoals();

  Stream<List<SavingGoal>> watchActive() => _dao.watchActiveGoals();

  Future<List<SavingGoal>> getAll() => _dao.getAllGoals();

  Future<int> create(SavingGoalsCompanion data) => _dao.createGoal(data);

  Future<void> update(int id, SavingGoalsCompanion data) =>
      _dao.updateGoal(id, data);

  Future<void> addProgress(int id, double amount) =>
      _dao.addProgress(id, amount);

  Future<void> delete(int id) => _dao.deleteGoal(id);
}
