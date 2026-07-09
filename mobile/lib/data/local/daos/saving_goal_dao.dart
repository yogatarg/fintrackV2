// lib/data/local/daos/saving_goal_dao.dart

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../tables/saving_goal_table.dart';

part 'saving_goal_dao.g.dart';

@DriftAccessor(tables: [SavingGoals])
class SavingGoalDao extends DatabaseAccessor<AppDatabase>
    with _$SavingGoalDaoMixin {
  SavingGoalDao(super.db);

  Stream<List<SavingGoal>> watchAllGoals() {
    return (select(savingGoals)
          ..where((g) => g.isDeleted.equals(false))
          ..orderBy([
            (g) => OrderingTerm(
                  expression: g.status.equals('active'),
                  mode: OrderingMode.desc,
                ),
            (g) => OrderingTerm.asc(g.deadline),
          ]))
        .watch();
  }

  Stream<List<SavingGoal>> watchActiveGoals() {
    return (select(savingGoals)
          ..where(
            (g) => g.status.equals('active') & g.isDeleted.equals(false),
          ))
        .watch();
  }

  Future<List<SavingGoal>> getAllGoals() {
    return select(savingGoals).get();
  }

  Future<int> createGoal(SavingGoalsCompanion goal) {
    return into(savingGoals).insert(goal);
  }

  Future<void> updateGoal(int id, SavingGoalsCompanion goal) {
    return (update(savingGoals)..where((g) => g.id.equals(id))).write(goal);
  }

  Future<void> addProgress(int id, double amount) async {
    final goal = await (select(savingGoals)..where((g) => g.id.equals(id)))
        .getSingleOrNull();
    if (goal == null) return;

    final newAmount = goal.currentAmount + amount;

    final companion = newAmount >= goal.targetAmount
        ? SavingGoalsCompanion(
            currentAmount: Value(goal.targetAmount),
            status: const Value('completed'),
          )
        : SavingGoalsCompanion(currentAmount: Value(newAmount));

    await (update(savingGoals)..where((g) => g.id.equals(id))).write(
      companion,
    );
  }

  Future<void> deleteGoal(int id) {
    return (update(savingGoals)..where((g) => g.id.equals(id))).write(
      const SavingGoalsCompanion(isDeleted: Value(true)),
    );
  }
}
