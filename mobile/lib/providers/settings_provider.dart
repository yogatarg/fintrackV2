// lib/providers/settings_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';

class SettingsState {
  final String userName;
  final String currency;
  final bool isLoading;

  SettingsState({
    this.userName = 'Pengguna',
    this.currency = 'IDR',
    this.isLoading = false,
  });

  SettingsState copyWith({
    String? userName,
    String? currency,
    bool? isLoading,
  }) {
    return SettingsState(
      userName: userName ?? this.userName,
      currency: currency ?? this.currency,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  final AppDatabase _db;

  SettingsNotifier(this._db) : super(SettingsState()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    state = state.copyWith(isLoading: true);

    final userName = await _db.getSetting('user_name');
    final currency = await _db.getSetting('currency');

    state = state.copyWith(
      userName: userName ?? 'Pengguna',
      currency: currency ?? 'IDR',
      isLoading: false,
    );
  }

  Future<void> updateUserName(String name) async {
    await _db.setSetting('user_name', name);
    state = state.copyWith(userName: name);
  }

  Future<void> updateCurrency(String currency) async {
    await _db.setSetting('currency', currency);
    state = state.copyWith(currency: currency);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier(ref.watch(databaseProvider));
});
