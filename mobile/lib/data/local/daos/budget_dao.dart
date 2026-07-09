// lib/data/local/daos/budget_dao.dart

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../tables/budget_table.dart';
import '../tables/category_table.dart';

part 'budget_dao.g.dart';

class BudgetWithCategory {
  final Budget budget;
  final Category category;

  const BudgetWithCategory({required this.budget, required this.category});
}

@DriftAccessor(tables: [Budgets, Categories])
class BudgetDao extends DatabaseAccessor<AppDatabase> with _$BudgetDaoMixin {
  BudgetDao(super.db);

  Stream<List<BudgetWithCategory>> watchAllBudgets() {
    final query = select(budgets).join([
      innerJoin(categories, categories.id.equalsExp(budgets.categoryId)),
    ])
      ..where(budgets.isDeleted.equals(false))
      ..orderBy([OrderingTerm.desc(budgets.periodStart)]);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => BudgetWithCategory(
                  budget: row.readTable(budgets),
                  category: row.readTable(categories),
                ),
              )
              .toList(),
        );
  }

  Stream<List<BudgetWithCategory>> watchActiveBudgets() {
    final now = DateTime.now();
    final query = select(budgets).join([
      innerJoin(categories, categories.id.equalsExp(budgets.categoryId)),
    ])
      ..where(
        budgets.isDeleted.equals(false) &
            budgets.periodStart.isSmallerOrEqualValue(now) &
            budgets.periodEnd.isBiggerOrEqualValue(now),
      );

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => BudgetWithCategory(
                  budget: row.readTable(budgets),
                  category: row.readTable(categories),
                ),
              )
              .toList(),
        );
  }

  Future<List<Budget>> getAllBudgets() {
    return select(budgets).get();
  }

  Future<Budget?> findActiveBudgetByCategory(int categoryId, DateTime date) {
    return (select(budgets)
          ..where(
            (b) =>
                b.categoryId.equals(categoryId) &
                b.isDeleted.equals(false) &
                b.periodStart.isSmallerOrEqualValue(date) &
                b.periodEnd.isBiggerOrEqualValue(date),
          ))
        .getSingleOrNull();
  }

  Future<int> createBudget(BudgetsCompanion budget) {
    return into(budgets).insert(budget);
  }

  Future<void> updateBudget(int id, BudgetsCompanion budget) {
    return (update(budgets)..where((b) => b.id.equals(id))).write(budget);
  }

  Future<void> deleteBudget(int id) {
    return (update(budgets)..where((b) => b.id.equals(id))).write(
      const BudgetsCompanion(isDeleted: Value(true)),
    );
  }

  Future<void> syncSpentAmount(
    int budgetId,
    int categoryId,
    DateTime start,
    DateTime end,
  ) async {
    final tx = attachedDatabase.transactions;
    final total = tx.amount.sum();

    final query = selectOnly(tx)
      ..addColumns([total])
      ..where(
        tx.categoryId.equals(categoryId) &
            tx.type.equals('expense') &
            tx.transactionDate.isBetweenValues(start, end) &
            tx.isDeleted.equals(false),
      );

    final row = await query.getSingle();
    final spent = row.read(total) ?? 0.0;

    await (update(budgets)..where((b) => b.id.equals(budgetId))).write(
      BudgetsCompanion(spentAmount: Value(spent)),
    );
  }
}
