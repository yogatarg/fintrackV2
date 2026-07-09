// lib/data/local/daos/transaction_dao.dart

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../tables/transaction_table.dart';
import '../tables/wallet_table.dart';
import '../tables/category_table.dart';
import '../tables/budget_table.dart';

part 'transaction_dao.g.dart';

class TransactionWithDetails {
  final Transaction transaction;
  final Wallet wallet;
  final Category category;

  const TransactionWithDetails({
    required this.transaction,
    required this.wallet,
    required this.category,
  });
}

class MonthlyTrendData {
  final DateTime month;
  final double income;
  final double expense;

  const MonthlyTrendData({
    required this.month,
    required this.income,
    required this.expense,
  });
}

@DriftAccessor(tables: [Transactions, Wallets, Categories, Budgets])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  Stream<List<TransactionWithDetails>> watchAllTransactions({
    String? type,
    int? walletId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final query = select(transactions).join([
      innerJoin(wallets, wallets.id.equalsExp(transactions.walletId)),
      innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..where(transactions.isDeleted.equals(false));

    if (type != null) {
      query.where(transactions.type.equals(type));
    }
    if (walletId != null) {
      query.where(transactions.walletId.equals(walletId));
    }
    if (categoryId != null) {
      query.where(transactions.categoryId.equals(categoryId));
    }
    if (startDate != null) {
      query.where(
        transactions.transactionDate.isBiggerOrEqualValue(startDate),
      );
    }
    if (endDate != null) {
      query.where(transactions.transactionDate.isSmallerOrEqualValue(endDate));
    }

    query.orderBy([
      OrderingTerm.desc(transactions.transactionDate),
      OrderingTerm.desc(transactions.createdAt),
    ]);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => TransactionWithDetails(
                  transaction: row.readTable(transactions),
                  wallet: row.readTable(wallets),
                  category: row.readTable(categories),
                ),
              )
              .toList(),
        );
  }

  Future<List<Transaction>> getAllTransactions() {
    return select(transactions).get();
  }

  Future<double> getMonthlyTotal(String type, DateTime month) async {
    final (start, end) = _monthRange(month);
    final sumAmount = transactions.amount.sum();

    final query = selectOnly(transactions)
      ..addColumns([sumAmount])
      ..where(
        transactions.type.equals(type) &
            transactions.isDeleted.equals(false) &
            transactions.transactionDate.isBiggerOrEqualValue(start) &
            transactions.transactionDate.isSmallerThanValue(end),
      );

    final row = await query.getSingle();
    return row.read(sumAmount) ?? 0.0;
  }

  Future<Map<int, double>> getExpenseByCategory(DateTime month) async {
    final (start, end) = _monthRange(month);
    final sumAmount = transactions.amount.sum();

    final query = selectOnly(transactions)
      ..addColumns([transactions.categoryId, sumAmount])
      ..where(
        transactions.type.equals('expense') &
            transactions.isDeleted.equals(false) &
            transactions.transactionDate.isBiggerOrEqualValue(start) &
            transactions.transactionDate.isSmallerThanValue(end),
      )
      ..groupBy([transactions.categoryId]);

    final rows = await query.get();
    return {
      for (final row in rows)
        row.read(transactions.categoryId)!: row.read(sumAmount) ?? 0.0,
    };
  }

  Future<List<MonthlyTrendData>> getMonthlyTrend(int monthCount) async {
    final now = DateTime.now();
    final result = <MonthlyTrendData>[];

    for (var i = monthCount - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final income = await getMonthlyTotal('income', month);
      final expense = await getMonthlyTotal('expense', month);
      result.add(
        MonthlyTrendData(month: month, income: income, expense: expense),
      );
    }

    return result;
  }

  Future<int> createTransaction(TransactionsCompanion entry) {
    return db.transaction(() async {
      final id = await into(transactions).insert(entry);

      await _updateWalletBalance(
        entry.walletId.value,
        entry.amount.value,
        entry.type.value,
        isReverse: false,
      );

      await _syncBudgetForCategory(
        entry.categoryId.value,
        entry.transactionDate.value,
      );

      return id;
    });
  }

  Future<void> updateTransaction(
    int id,
    TransactionsCompanion entry,
    Transaction oldTransaction,
  ) {
    return db.transaction(() async {
      // a. reversi balance wallet lama
      await _updateWalletBalance(
        oldTransaction.walletId,
        oldTransaction.amount,
        oldTransaction.type,
        isReverse: true,
      );

      // b. update transaksi
      await (update(transactions)..where((t) => t.id.equals(id))).write(
        entry,
      );

      // c. apply balance wallet baru
      final newWalletId = entry.walletId.present
          ? entry.walletId.value
          : oldTransaction.walletId;
      final newAmount =
          entry.amount.present ? entry.amount.value : oldTransaction.amount;
      final newType =
          entry.type.present ? entry.type.value : oldTransaction.type;

      await _updateWalletBalance(
        newWalletId,
        newAmount,
        newType,
        isReverse: false,
      );

      // d. sync budget untuk kategori lama dan baru
      final newCategoryId = entry.categoryId.present
          ? entry.categoryId.value
          : oldTransaction.categoryId;
      final newDate = entry.transactionDate.present
          ? entry.transactionDate.value
          : oldTransaction.transactionDate;

      await _syncBudgetForCategory(
        oldTransaction.categoryId,
        oldTransaction.transactionDate,
      );
      await _syncBudgetForCategory(newCategoryId, newDate);
    });
  }

  Future<void> deleteTransaction(Transaction transaction) {
    return db.transaction(() async {
      // a. soft delete transaksi
      await (update(transactions)..where((t) => t.id.equals(transaction.id)))
          .write(const TransactionsCompanion(isDeleted: Value(true)));

      // b. reversi balance wallet
      await _updateWalletBalance(
        transaction.walletId,
        transaction.amount,
        transaction.type,
        isReverse: true,
      );

      // c. sync budget
      await _syncBudgetForCategory(
        transaction.categoryId,
        transaction.transactionDate,
      );
    });
  }

  Future<void> _updateWalletBalance(
    int walletId,
    double amount,
    String type, {
    required bool isReverse,
  }) async {
    final double delta;
    if (type == 'income') {
      delta = isReverse ? -amount : amount;
    } else {
      delta = isReverse ? amount : -amount;
    }

    final wallet = await (select(
      wallets,
    )..where((w) => w.id.equals(walletId)))
        .getSingle();

    await (update(wallets)..where((w) => w.id.equals(walletId))).write(
      WalletsCompanion(balance: Value(wallet.balance + delta)),
    );
  }

  Future<void> _syncBudgetForCategory(int categoryId, DateTime date) async {
    final budget = await attachedDatabase.budgetDao.findActiveBudgetByCategory(
      categoryId,
      date,
    );
    if (budget == null) return;

    await attachedDatabase.budgetDao.syncSpentAmount(
      budget.id,
      categoryId,
      budget.periodStart,
      budget.periodEnd,
    );
  }

  (DateTime, DateTime) _monthRange(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    return (start, end);
  }
}
