// lib/core/database/repository_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/daos/wallet_dao.dart';
import '../../data/local/daos/category_dao.dart';
import '../../data/local/daos/transaction_dao.dart';
import '../../data/local/daos/budget_dao.dart';
import '../../data/local/daos/saving_goal_dao.dart';
import '../../data/local/repositories/local_wallet_repository.dart';
import '../../data/local/repositories/local_category_repository.dart';
import '../../data/local/repositories/local_transaction_repository.dart';
import '../../data/local/repositories/local_budget_repository.dart';
import '../../data/local/repositories/local_saving_goal_repository.dart';
import 'database_provider.dart';

// DAO Providers
final walletDaoProvider = Provider<WalletDao>((ref) {
  return ref.watch(databaseProvider).walletDao;
});

final categoryDaoProvider = Provider<CategoryDao>((ref) {
  return ref.watch(databaseProvider).categoryDao;
});

final transactionDaoProvider = Provider<TransactionDao>((ref) {
  return ref.watch(databaseProvider).transactionDao;
});

final budgetDaoProvider = Provider<BudgetDao>((ref) {
  return ref.watch(databaseProvider).budgetDao;
});

final savingGoalDaoProvider = Provider<SavingGoalDao>((ref) {
  return ref.watch(databaseProvider).savingGoalDao;
});

// Repository Providers
final walletRepositoryProvider = Provider<LocalWalletRepository>((ref) {
  return LocalWalletRepository(ref.watch(walletDaoProvider));
});

final categoryRepositoryProvider = Provider<LocalCategoryRepository>((ref) {
  return LocalCategoryRepository(ref.watch(categoryDaoProvider));
});

final transactionRepositoryProvider = Provider<LocalTransactionRepository>((
  ref,
) {
  return LocalTransactionRepository(ref.watch(transactionDaoProvider));
});

final budgetRepositoryProvider = Provider<LocalBudgetRepository>((ref) {
  return LocalBudgetRepository(ref.watch(budgetDaoProvider));
});

final savingGoalRepositoryProvider = Provider<LocalSavingGoalRepository>((
  ref,
) {
  return LocalSavingGoalRepository(ref.watch(savingGoalDaoProvider));
});
