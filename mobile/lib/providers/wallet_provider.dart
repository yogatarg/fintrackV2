// lib/providers/wallet_provider.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/repository_providers.dart';
import '../data/local/repositories/local_wallet_repository.dart';

class WalletState {
  final List<Wallet> wallets;
  final bool isLoading;
  final String? errorMessage;

  WalletState({
    this.wallets = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  double get totalBalance =>
      wallets.fold(0.0, (sum, wallet) => sum + wallet.balance);

  WalletState copyWith({
    List<Wallet>? wallets,
    bool? isLoading,
    String? errorMessage,
  }) {
    return WalletState(
      wallets: wallets ?? this.wallets,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  final LocalWalletRepository _repository;
  late final StreamSubscription<List<Wallet>> _subscription;

  WalletNotifier(this._repository) : super(WalletState(isLoading: true)) {
    _subscription = _repository.watchAll().listen(
      (wallets) {
        state = state.copyWith(wallets: wallets, isLoading: false);
      },
      onError: (Object error) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  Future<bool> create(WalletsCompanion data) async {
    try {
      await _repository.create(data);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> update(int id, WalletsCompanion data) async {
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

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((
  ref,
) {
  return WalletNotifier(ref.watch(walletRepositoryProvider));
});
