// lib/core/services/backup_service.dart

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';

class ImportResult {
  final bool isSuccess;
  final String? errorMessage;
  final Map<String, int>? importedCounts;
  final Map<String, dynamic>? previewData;

  ImportResult.success(this.importedCounts)
      : isSuccess = true,
        errorMessage = null,
        previewData = null;

  ImportResult.error(this.errorMessage)
      : isSuccess = false,
        importedCounts = null,
        previewData = null;

  ImportResult.preview(this.previewData)
      : isSuccess = true,
        errorMessage = null,
        importedCounts = null;
}

class BackupService {
  final AppDatabase _db;

  BackupService(this._db);

  /// Buka file picker untuk memilih file backup JSON. Return null jika
  /// user membatalkan.
  Future<String?> pickBackupFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    return result?.files.single.path;
  }

  Future<void> exportJson() async {
    // 1. Ambil semua data
    final wallets = await _db.walletDao.getAllWallets();
    final categories = await _db.categoryDao.getAllCategories();
    final transactions = await _db.transactionDao.getAllTransactions();
    final budgets = await _db.budgetDao.getAllBudgets();
    final goals = await _db.savingGoalDao.getAllGoals();

    // 2. Susun Map data
    final data = {
      'version': 2,
      'exported_at': DateTime.now().toIso8601String(),
      'app': 'FinTrack',
      'wallets': wallets
          .map(
            (w) => {
              'id': w.id,
              'name': w.name,
              'type': w.type,
              'balance': w.balance,
              'currency': w.currency,
              'icon': w.icon,
              'color': w.color,
              'created_at': w.createdAt.toIso8601String(),
            },
          )
          .toList(),
      'categories': categories
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'type': c.type,
              'icon': c.icon,
              'color': c.color,
              'is_default': c.isDefault,
            },
          )
          .toList(),
      'transactions': transactions
          .map(
            (t) => {
              'id': t.id,
              'wallet_id': t.walletId,
              'category_id': t.categoryId,
              'type': t.type,
              'amount': t.amount,
              'note': t.note,
              'transaction_date': t.transactionDate.toIso8601String(),
              'created_at': t.createdAt.toIso8601String(),
            },
          )
          .toList(),
      'budgets': budgets
          .map(
            (b) => {
              'id': b.id,
              'category_id': b.categoryId,
              'amount': b.amount,
              'spent_amount': b.spentAmount,
              'period_start': b.periodStart.toIso8601String(),
              'period_end': b.periodEnd.toIso8601String(),
            },
          )
          .toList(),
      'saving_goals': goals
          .map(
            (g) => {
              'id': g.id,
              'name': g.name,
              'target_amount': g.targetAmount,
              'current_amount': g.currentAmount,
              'deadline': g.deadline.toIso8601String(),
              'status': g.status,
              'icon': g.icon,
              'color': g.color,
            },
          )
          .toList(),
    };

    // 3. Convert ke JSON
    final json = const JsonEncoder.withIndent('  ').convert(data);

    // 4. Simpan ke temporary file
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/fintrack_backup_$timestamp.json');
    await file.writeAsString(json);

    // 5. Share file
    await Share.shareXFiles([XFile(file.path)], subject: 'FinTrack Backup');
  }

  Future<void> exportCsv() async {
    // 1. Semua transaksi (join wallet + category), diambil sekali dari stream
    final items = await _db.transactionDao.watchAllTransactions().first;

    // 2. Susun CSV
    final buffer = StringBuffer();
    buffer.writeln('Tanggal,Tipe,Kategori,Wallet,Jumlah,Catatan');

    for (final item in items) {
      final t = item.transaction;
      final row = [
        t.transactionDate.toIso8601String(),
        t.type,
        _escapeCsv(item.category.name),
        _escapeCsv(item.wallet.name),
        t.amount.toString(),
        _escapeCsv(t.note ?? ''),
      ];
      buffer.writeln(row.join(','));
    }

    // 3. Simpan dan share
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/fintrack_transactions_$timestamp.csv');
    await file.writeAsString(buffer.toString());

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'FinTrack Transactions',
    );
  }

  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  Future<ImportResult> importJson(String filePath) async {
    try {
      // 1. Baca file JSON
      final file = File(filePath);
      final content = await file.readAsString();
      final data = jsonDecode(content) as Map<String, dynamic>;

      // 2. Validasi
      if (!data.containsKey('version')) {
        return ImportResult.error(
          'File backup tidak valid: version tidak ditemukan.',
        );
      }
      if (data['app'] != 'FinTrack') {
        return ImportResult.error(
          'File backup tidak valid: bukan backup FinTrack.',
        );
      }

      // 3 & 4. Biarkan UI yang konfirmasi — kembalikan preview dulu
      return ImportResult.preview(data);
    } catch (e) {
      return ImportResult.error('Gagal membaca file backup: $e');
    }
  }

  Future<ImportResult> executeImport(Map<String, dynamic> data) async {
    final counts = <String, int>{
      'wallets': 0,
      'categories': 0,
      'transactions': 0,
      'budgets': 0,
      'saving_goals': 0,
    };

    try {
      // 1. Atomicity
      await _db.transaction(() async {
        // 2. Categories — skip yang sudah ada berdasarkan nama + type.
        // Insert langsung ke tabel (bukan lewat CategoryDao) supaya tidak
        // memicu efek samping apa pun — categories tidak punya efek samping,
        // tapi konsisten dengan pendekatan transaksi & budget di bawah.
        final categoryIdMap = <int, int>{};
        final existingCategories = await _db.categoryDao.getAllCategories();

        for (final raw in (data['categories'] as List<dynamic>? ?? [])) {
          final map = raw as Map<String, dynamic>;
          final oldId = map['id'] as int;
          final name = map['name'] as String;
          final type = map['type'] as String;

          final existing = existingCategories.where(
            (c) => c.name == name && c.type == type,
          );

          if (existing.isNotEmpty) {
            categoryIdMap[oldId] = existing.first.id;
            continue;
          }

          final newId = await _db.into(_db.categories).insert(
                CategoriesCompanion.insert(
                  name: name,
                  type: type,
                  icon: Value(map['icon'] as String?),
                  color: Value(map['color'] as String?),
                  isDefault: Value(map['is_default'] as bool? ?? false),
                ),
              );
          categoryIdMap[oldId] = newId;
          counts['categories'] = counts['categories']! + 1;
        }

        // 3. Wallets — skip yang sudah ada berdasarkan nama.
        // Insert langsung ke tabel dengan balance dari backup apa adanya,
        // BUKAN lewat WalletDao/TransactionDao.createTransaction, supaya
        // balance dari snapshot backup tidak ter-double-hitung nanti saat
        // transaksi di-replay (lihat catatan di langkah 4).
        final walletIdMap = <int, int>{};
        final existingWallets = await _db.walletDao.getAllWallets();

        for (final raw in (data['wallets'] as List<dynamic>? ?? [])) {
          final map = raw as Map<String, dynamic>;
          final oldId = map['id'] as int;
          final name = map['name'] as String;

          final existing = existingWallets.where((w) => w.name == name);

          if (existing.isNotEmpty) {
            walletIdMap[oldId] = existing.first.id;
            continue;
          }

          final newId = await _db.into(_db.wallets).insert(
                WalletsCompanion.insert(
                  name: name,
                  type: map['type'] as String,
                  balance: Value((map['balance'] as num).toDouble()),
                  currency: Value(map['currency'] as String? ?? 'IDR'),
                  icon: Value(map['icon'] as String?),
                  color: Value(map['color'] as String?),
                ),
              );
          walletIdMap[oldId] = newId;
          counts['wallets'] = counts['wallets']! + 1;
        }

        // 4. Transactions dengan mapping id lama -> id baru.
        // Insert langsung ke tabel (bukan lewat TransactionDao.createTransaction)
        // karena method itu punya efek samping mengubah wallet.balance dan
        // sync budget — balance & spentAmount sudah benar dari snapshot
        // backup, jadi tidak boleh di-replay ulang lewat efek samping itu.
        for (final raw in (data['transactions'] as List<dynamic>? ?? [])) {
          final map = raw as Map<String, dynamic>;
          final walletId = walletIdMap[map['wallet_id'] as int];
          final categoryId = categoryIdMap[map['category_id'] as int];
          if (walletId == null || categoryId == null) continue;

          await _db.into(_db.transactions).insert(
                TransactionsCompanion.insert(
                  walletId: walletId,
                  categoryId: categoryId,
                  type: map['type'] as String,
                  amount: (map['amount'] as num).toDouble(),
                  note: Value(map['note'] as String?),
                  transactionDate: DateTime.parse(
                    map['transaction_date'] as String,
                  ),
                ),
              );
          counts['transactions'] = counts['transactions']! + 1;
        }

        // 5. Budgets
        for (final raw in (data['budgets'] as List<dynamic>? ?? [])) {
          final map = raw as Map<String, dynamic>;
          final categoryId = categoryIdMap[map['category_id'] as int];
          if (categoryId == null) continue;

          await _db.into(_db.budgets).insert(
                BudgetsCompanion.insert(
                  categoryId: categoryId,
                  amount: (map['amount'] as num).toDouble(),
                  spentAmount: Value((map['spent_amount'] as num).toDouble()),
                  periodStart: DateTime.parse(map['period_start'] as String),
                  periodEnd: DateTime.parse(map['period_end'] as String),
                ),
              );
          counts['budgets'] = counts['budgets']! + 1;
        }

        // 6. Saving goals
        for (final raw in (data['saving_goals'] as List<dynamic>? ?? [])) {
          final map = raw as Map<String, dynamic>;

          await _db.into(_db.savingGoals).insert(
                SavingGoalsCompanion.insert(
                  name: map['name'] as String,
                  targetAmount: (map['target_amount'] as num).toDouble(),
                  currentAmount: Value(
                    (map['current_amount'] as num).toDouble(),
                  ),
                  deadline: DateTime.parse(map['deadline'] as String),
                  status: Value(map['status'] as String? ?? 'active'),
                  icon: Value(map['icon'] as String?),
                  color: Value(map['color'] as String?),
                ),
              );
          counts['saving_goals'] = counts['saving_goals']! + 1;
        }
      });

      // 7. Sukses
      return ImportResult.success(counts);
    } catch (e) {
      return ImportResult.error('Gagal mengimpor backup: $e');
    }
  }
}

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(databaseProvider));
});
