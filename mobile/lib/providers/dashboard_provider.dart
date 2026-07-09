// lib/providers/dashboard_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/repository_providers.dart';
import '../data/local/daos/transaction_dao.dart';
import '../data/local/repositories/local_category_repository.dart';
import '../data/local/repositories/local_transaction_repository.dart';
import '../data/local/repositories/local_wallet_repository.dart';

class ExpenseByCategoryData {
  final int categoryId;
  final String categoryName;
  final String color;
  final double total;

  const ExpenseByCategoryData({
    required this.categoryId,
    required this.categoryName,
    required this.color,
    required this.total,
  });
}

class DashboardData {
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final List<ExpenseByCategoryData> expenseByCategory;
  final List<MonthlyTrendData> monthlyTrend;

  const DashboardData({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.expenseByCategory,
    required this.monthlyTrend,
  });

  double get monthlyNet => monthlyIncome - monthlyExpense;
}

class DashboardState {
  final DashboardData? data;
  final bool isLoading;
  final String? errorMessage;

  DashboardState({this.data, this.isLoading = false, this.errorMessage});

  DashboardState copyWith({
    DashboardData? data,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DashboardState(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  final LocalWalletRepository _walletRepository;
  final LocalTransactionRepository _transactionRepository;
  final LocalCategoryRepository _categoryRepository;

  DashboardNotifier(
    this._walletRepository,
    this._transactionRepository,
    this._categoryRepository,
  ) : super(DashboardState(isLoading: true)) {
    fetch();
  }

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true);

    try {
      final now = DateTime.now();

      final totalBalance = await _walletRepository.getTotalBalance();
      final monthlyIncome = await _transactionRepository.getMonthlyTotal(
        'income',
        now,
      );
      final monthlyExpense = await _transactionRepository.getMonthlyTotal(
        'expense',
        now,
      );

      final expenseMap = await _transactionRepository.getExpenseByCategory(
        now,
      );
      final categories = await _categoryRepository.getAll();
      final categoryById = {for (final c in categories) c.id: c};

      final expenseByCategory = expenseMap.entries.map((entry) {
        final category = categoryById[entry.key];
        return ExpenseByCategoryData(
          categoryId: entry.key,
          categoryName: category?.name ?? 'Lainnya',
          color: category?.color ?? '#7D8590',
          total: entry.value,
        );
      }).toList();

      final monthlyTrend = await _transactionRepository.getMonthlyTrend(6);

      state = state.copyWith(
        data: DashboardData(
          totalBalance: totalBalance,
          monthlyIncome: monthlyIncome,
          monthlyExpense: monthlyExpense,
          expenseByCategory: expenseByCategory,
          monthlyTrend: monthlyTrend,
        ),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier(
    ref.watch(walletRepositoryProvider),
    ref.watch(transactionRepositoryProvider),
    ref.watch(categoryRepositoryProvider),
  );
});
