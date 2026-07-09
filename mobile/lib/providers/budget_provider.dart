// lib/providers/budget_provider.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/repository_providers.dart';
import '../data/local/daos/budget_dao.dart';
import '../data/local/repositories/local_budget_repository.dart';

class BudgetState {
  final List<BudgetWithCategory> budgets;
  final bool isLoading;
  final String? errorMessage;

  BudgetState({
    this.budgets = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  BudgetState copyWith({
    List<BudgetWithCategory>? budgets,
    bool? isLoading,
    String? errorMessage,
  }) {
    return BudgetState(
      budgets: budgets ?? this.budgets,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class BudgetNotifier extends StateNotifier<BudgetState> {
  final LocalBudgetRepository _repository;
  late final StreamSubscription<List<BudgetWithCategory>> _subscription;

  BudgetNotifier(this._repository) : super(BudgetState(isLoading: true)) {
    _subscription = _repository.watchAll().listen(
      (budgets) {
        state = state.copyWith(budgets: budgets, isLoading: false);
      },
      onError: (Object error) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  Future<bool> create(BudgetsCompanion data) async {
    try {
      await _repository.create(data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> update(int id, BudgetsCompanion data) async {
    try {
      await _repository.update(id, data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final budgetProvider = StateNotifierProvider<BudgetNotifier, BudgetState>((
  ref,
) {
  return BudgetNotifier(ref.watch(budgetRepositoryProvider));
});
