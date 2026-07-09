// lib/providers/category_provider.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/repository_providers.dart';
import '../data/local/repositories/local_category_repository.dart';

class CategoryState {
  final List<Category> categories;
  final bool isLoading;
  final String? errorMessage;

  CategoryState({
    this.categories = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  List<Category> get incomeCategories =>
      categories.where((c) => c.type == 'income').toList();

  List<Category> get expenseCategories =>
      categories.where((c) => c.type == 'expense').toList();

  CategoryState copyWith({
    List<Category>? categories,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CategoryState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class CategoryNotifier extends StateNotifier<CategoryState> {
  final LocalCategoryRepository _repository;
  late final StreamSubscription<List<Category>> _subscription;

  CategoryNotifier(this._repository) : super(CategoryState(isLoading: true)) {
    _subscription = _repository.watchAll().listen(
      (categories) {
        state = state.copyWith(categories: categories, isLoading: false);
      },
      onError: (Object error) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  Future<bool> create(CategoriesCompanion data) async {
    try {
      await _repository.create(data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> update(int id, CategoriesCompanion data) async {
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

final categoryProvider =
    StateNotifierProvider<CategoryNotifier, CategoryState>((ref) {
  return CategoryNotifier(ref.watch(categoryRepositoryProvider));
});
