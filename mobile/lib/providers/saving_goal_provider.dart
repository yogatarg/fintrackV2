// lib/providers/saving_goal_provider.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/repository_providers.dart';
import '../data/local/repositories/local_saving_goal_repository.dart';

class SavingGoalState {
  final List<SavingGoal> goals;
  final bool isLoading;
  final String? errorMessage;

  SavingGoalState({
    this.goals = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  List<SavingGoal> get activeGoals =>
      goals.where((g) => g.status == 'active').toList();

  List<SavingGoal> get completedGoals =>
      goals.where((g) => g.status == 'completed').toList();

  SavingGoalState copyWith({
    List<SavingGoal>? goals,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SavingGoalState(
      goals: goals ?? this.goals,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class SavingGoalNotifier extends StateNotifier<SavingGoalState> {
  final LocalSavingGoalRepository _repository;
  late final StreamSubscription<List<SavingGoal>> _subscription;

  SavingGoalNotifier(this._repository)
      : super(SavingGoalState(isLoading: true)) {
    _subscription = _repository.watchAll().listen(
      (goals) {
        state = state.copyWith(goals: goals, isLoading: false);
      },
      onError: (Object error) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  Future<bool> create(SavingGoalsCompanion data) async {
    try {
      await _repository.create(data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> update(int id, SavingGoalsCompanion data) async {
    try {
      await _repository.update(id, data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> addProgress(int id, double amount) async {
    try {
      await _repository.addProgress(id, amount);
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

final savingGoalProvider =
    StateNotifierProvider<SavingGoalNotifier, SavingGoalState>((ref) {
  return SavingGoalNotifier(ref.watch(savingGoalRepositoryProvider));
});
