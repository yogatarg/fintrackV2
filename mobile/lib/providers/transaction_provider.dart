// lib/providers/transaction_provider.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/repository_providers.dart';
import '../data/local/daos/transaction_dao.dart';
import '../data/local/repositories/local_transaction_repository.dart';

class TransactionFilter {
  final String? type;
  final int? walletId;
  final int? categoryId;
  final DateTime? startDate;
  final DateTime? endDate;

  const TransactionFilter({
    this.type,
    this.walletId,
    this.categoryId,
    this.startDate,
    this.endDate,
  });

  bool get isEmpty =>
      type == null &&
      walletId == null &&
      categoryId == null &&
      startDate == null &&
      endDate == null;

  TransactionFilter copyWith({
    String? type,
    int? walletId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return TransactionFilter(
      type: type ?? this.type,
      walletId: walletId ?? this.walletId,
      categoryId: categoryId ?? this.categoryId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }
}

class TransactionState {
  final List<TransactionWithDetails> items;
  final bool isLoading;
  final String? errorMessage;
  final TransactionFilter filter;

  TransactionState({
    this.items = const [],
    this.isLoading = false,
    this.errorMessage,
    this.filter = const TransactionFilter(),
  });

  TransactionState copyWith({
    List<TransactionWithDetails>? items,
    bool? isLoading,
    String? errorMessage,
    TransactionFilter? filter,
  }) {
    return TransactionState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      filter: filter ?? this.filter,
    );
  }
}

class TransactionNotifier extends StateNotifier<TransactionState> {
  final LocalTransactionRepository _repository;
  late StreamSubscription<List<TransactionWithDetails>> _subscription;

  TransactionNotifier(this._repository)
      : super(TransactionState(isLoading: true)) {
    _subscription = _watch(state.filter);
  }

  StreamSubscription<List<TransactionWithDetails>> _watch(
    TransactionFilter filter,
  ) {
    return _repository
        .watchAll(
      type: filter.type,
      walletId: filter.walletId,
      categoryId: filter.categoryId,
      startDate: filter.startDate,
      endDate: filter.endDate,
    )
        .listen(
      (items) {
        state = state.copyWith(items: items, isLoading: false);
      },
      onError: (Object error) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  Future<void> applyFilter(TransactionFilter filter) async {
    await _subscription.cancel();
    state = state.copyWith(filter: filter, isLoading: true);
    _subscription = _watch(filter);
  }

  Future<bool> create(TransactionsCompanion data) async {
    try {
      await _repository.create(data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> update(
    int id,
    TransactionsCompanion data,
    Transaction oldTransaction,
  ) async {
    try {
      await _repository.update(id, data, oldTransaction);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> delete(Transaction transaction) async {
    try {
      await _repository.delete(transaction);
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

final transactionProvider =
    StateNotifierProvider<TransactionNotifier, TransactionState>((ref) {
  return TransactionNotifier(ref.watch(transactionRepositoryProvider));
});
