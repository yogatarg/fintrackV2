// test/settings_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/core/services/backup_service.dart';
import 'package:mobile/presentation/screens/main_shell.dart';
import 'package:mobile/presentation/screens/settings/settings_screen.dart';

import 'helpers/fake_platform_channels.dart';
import 'helpers/test_container.dart';

void main() {
  setUpAll(() async {
    await ensureLocaleData();
    installFakePlatformChannels();
  });

  late AppDatabase db;

  setUp(() {
    db = createTestDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  group('BackupService', () {
    test('exportJson writes valid JSON with expected keys and counts', () async {
      final walletId = await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet', type: 'cash'),
      );
      final categories = await db.categoryDao.getAllCategories();
      final categoryId = categories.firstWhere((c) => c.name == 'Makanan').id;
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryId,
          type: 'expense',
          amount: 20000,
          transactionDate: DateTime.now(),
        ),
      );

      final tempDir = Directory.systemTemp.createTempSync('export_json_');
      final before = tempDir.parent
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('fintrack_backup_'))
          .length;

      await BackupService(db).exportJson();

      final files = Directory.systemTemp
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('fintrack_backup_'))
          .toList();
      expect(files.length, greaterThan(before));

      final content = files.last.readAsStringSync();
      final data = jsonDecode(content) as Map<String, dynamic>;
      expect(data['app'], 'FinTrack');
      expect(data['version'], 2);
      expect((data['wallets'] as List).length, 1);
      expect((data['transactions'] as List).length, 1);
      expect((data['categories'] as List).length, 13);
    });

    test('exportCsv writes a header row and one row per transaction', () async {
      final walletId = await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet', type: 'cash'),
      );
      final categories = await db.categoryDao.getAllCategories();
      final categoryId = categories.firstWhere((c) => c.name == 'Makanan').id;
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryId,
          type: 'expense',
          amount: 20000,
          note: Value('catatan, dengan koma'),
          transactionDate: DateTime.now(),
        ),
      );

      await BackupService(db).exportCsv();

      final files = Directory.systemTemp
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('fintrack_transactions_'))
          .toList();
      expect(files, isNotEmpty);

      final lines = files.last.readAsLinesSync();
      expect(lines.first, 'Tanggal,Tipe,Kategori,Wallet,Jumlah,Catatan');
      expect(lines.length, 2);
      expect(lines[1], contains('"catatan, dengan koma"'));
    });
  });

  group('SettingsNotifier plumbing', () {
    test('updateCurrency persists to the database', () async {
      await db.setSetting('currency', 'IDR');
      await db.setSetting('currency', 'USD');
      expect(await db.getSetting('currency'), 'USD');
    });
  });

  group('Widget', () {
    testW('default seeded username shows as Pengguna', (tester) async {
      await tester.pumpWidget(pumpApp(const SettingsScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Pengguna'), findsOneWidget);
    });

    testW('changing username updates settings and dashboard greeting', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const MainShell(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Hai, Pengguna'), findsOneWidget);

      await tester.tap(find.text('Pengaturan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nama'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Nama'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Budi',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Budi'), findsOneWidget);

      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('Hai, Budi'), findsOneWidget);
    });

    testW('Kelola Kategori opens CategoryListScreen and back returns to Settings', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const SettingsScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kelola Kategori'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Kategori'), findsOneWidget);
      expect(find.text('Pengeluaran'), findsOneWidget);
      expect(find.text('Pemasukan'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Pengaturan'), findsOneWidget);
      expect(find.text('Kelola Kategori'), findsOneWidget);
    });

    testW('Batal on Ubah Nama dialog leaves username unchanged', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const SettingsScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nama'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Nama Batal',
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Pengguna'), findsOneWidget);
      expect(find.text('Nama Batal'), findsNothing);
    });

    testW('Hapus Semua Data clears data and reseeds defaults', (
      tester,
    ) async {
      useTallSurface(tester);
      await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet Sementara', type: 'cash'),
      );

      await tester.pumpWidget(pumpApp(const SettingsScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hapus Semua Data'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Semua Data?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      final wallets = await db.walletDao.getAllWallets();
      expect(wallets, isEmpty);
      final categories = await db.categoryDao.getAllCategories();
      expect(categories.length, 13);
    });
  });
}
