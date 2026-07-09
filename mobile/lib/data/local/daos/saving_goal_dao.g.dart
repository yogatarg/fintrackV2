// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saving_goal_dao.dart';

// ignore_for_file: type=lint
mixin _$SavingGoalDaoMixin on DatabaseAccessor<AppDatabase> {
  $SavingGoalsTable get savingGoals => attachedDatabase.savingGoals;
  SavingGoalDaoManager get managers => SavingGoalDaoManager(this);
}

class SavingGoalDaoManager {
  final _$SavingGoalDaoMixin _db;
  SavingGoalDaoManager(this._db);
  $$SavingGoalsTableTableManager get savingGoals =>
      $$SavingGoalsTableTableManager(_db.attachedDatabase, _db.savingGoals);
}
