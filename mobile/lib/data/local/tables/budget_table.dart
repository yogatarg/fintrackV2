// lib/data/local/tables/budget_table.dart

import 'package:drift/drift.dart';
import 'category_table.dart';

class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get categoryId => integer().references(Categories, #id)();

  RealColumn get amount => real()();

  RealColumn get spentAmount => real().withDefault(const Constant(0))();

  DateTimeColumn get periodStart => dateTime()();

  DateTimeColumn get periodEnd => dateTime()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}
