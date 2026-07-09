// lib/data/local/tables/saving_goal_table.dart

import 'package:drift/drift.dart';

class SavingGoals extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  RealColumn get targetAmount => real()();

  RealColumn get currentAmount => real().withDefault(const Constant(0))();

  DateTimeColumn get deadline => dateTime()();

  TextColumn get status => text().withDefault(const Constant('active'))();
  // active | completed | cancelled

  TextColumn get icon => text().nullable()();

  TextColumn get color => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}
