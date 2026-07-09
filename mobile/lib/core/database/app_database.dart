// lib/core/database/app_database.dart

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../data/local/tables/wallet_table.dart';
import '../../data/local/tables/category_table.dart';
import '../../data/local/tables/transaction_table.dart';
import '../../data/local/tables/budget_table.dart';
import '../../data/local/tables/saving_goal_table.dart';
import '../../data/local/tables/settings_table.dart';
import '../../data/local/daos/wallet_dao.dart';
import '../../data/local/daos/category_dao.dart';
import '../../data/local/daos/budget_dao.dart';
import '../../data/local/daos/saving_goal_dao.dart';
import '../../data/local/daos/transaction_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Wallets,
    Categories,
    Transactions,
    Budgets,
    SavingGoals,
    AppSettings,
  ],
  daos: [WalletDao, CategoryDao, BudgetDao, SavingGoalDao, TransactionDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'fintrack'));

  @visibleForTesting
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {},
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        if (details.wasCreated) {
          await _seedDefaultCategories();
          await _seedDefaultSettings();
        }
      },
    );
  }

  Future<void> _seedDefaultCategories() async {
    final defaults = [
      _cat('Gaji', 'income', '#3FB950', 'wallet'),
      _cat('Freelance', 'income', '#56C596', 'laptop'),
      _cat('Investasi', 'income', '#5BC8D5', 'trending-up'),
      _cat('Bonus', 'income', '#4E9AF1', 'gift'),
      _cat('Lainnya', 'income', '#7D8590', 'plus-circle'),
      _cat('Makanan', 'expense', '#F85149', 'utensils'),
      _cat('Transport', 'expense', '#E8825A', 'car'),
      _cat('Belanja', 'expense', '#E87BA0', 'shopping-bag'),
      _cat('Tagihan', 'expense', '#B57BED', 'file-text'),
      _cat('Hiburan', 'expense', '#8EB4E3', 'music'),
      _cat('Kesehatan', 'expense', '#4E9AF1', 'heart'),
      _cat('Pendidikan', 'expense', '#5BC8D5', 'book'),
      _cat('Lainnya', 'expense', '#7D8590', 'more-horizontal'),
    ];
    for (final c in defaults) {
      await into(categories).insert(c);
    }
  }

  CategoriesCompanion _cat(
    String name,
    String type,
    String color,
    String icon,
  ) {
    return CategoriesCompanion.insert(
      name: name,
      type: type,
      color: Value(color),
      icon: Value(icon),
      isDefault: const Value(true),
    );
  }

  Future<void> _seedDefaultSettings() async {
    final defaults = {
      'user_name': 'Pengguna',
      'currency': 'IDR',
      'theme': 'dark',
    };
    for (final e in defaults.entries) {
      await into(appSettings).insert(
        AppSettingsCompanion.insert(key: e.key, value: e.value),
      );
    }
  }

  Future<String?> getSetting(String key) async {
    final row = await (select(appSettings)..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(key: key, value: value),
    );
  }

  Future<void> clearAllData() async {
    await transaction(() async {
      // Hapus tabel anak (punya FK) dulu, baru tabel induk
      await delete(transactions).go();
      await delete(budgets).go();
      await delete(wallets).go();
      await delete(categories).go();
      await delete(savingGoals).go();
      await delete(appSettings).go();

      await _seedDefaultCategories();
      await _seedDefaultSettings();
    });
  }
}
