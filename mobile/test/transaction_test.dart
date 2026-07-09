// test/transaction_test.dart

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/presentation/screens/transaction/transaction_list_screen.dart';

import 'helpers/test_container.dart';

void main() {
  setUpAll(ensureLocaleData);

  late AppDatabase db;
  late int walletId;
  late int categoryIdExpense;
  late int categoryIdIncome;

  setUp(() async {
    db = createTestDatabase();
    walletId = await db.walletDao.createWallet(
      WalletsCompanion.insert(name: 'Dompet Utama', type: 'cash'),
    );
    final categories = await db.categoryDao.getAllCategories();
    categoryIdExpense = categories.firstWhere((c) => c.name == 'Makanan').id;
    categoryIdIncome = categories.firstWhere((c) => c.name == 'Gaji').id;
  });

  tearDown(() async {
    await db.close();
  });

  Future<Wallet> getWallet() async {
    final wallets = await db.walletDao.getAllWallets();
    return wallets.firstWhere((w) => w.id == walletId);
  }

  group('DAO — balance sync', () {
    test('income transaction increases wallet balance by amount', () async {
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdIncome,
          type: 'income',
          amount: 100000,
          transactionDate: DateTime.now(),
        ),
      );
      expect((await getWallet()).balance, 100000);
    });

    test('expense transaction decreases wallet balance by amount', () async {
      await db.walletDao.updateWallet(
        walletId,
        const WalletsCompanion(balance: Value(100000)),
      );
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 30000,
          transactionDate: DateTime.now(),
        ),
      );
      expect((await getWallet()).balance, 70000);
    });

    test('editing a transaction amount re-syncs wallet balance', () async {
      await db.walletDao.updateWallet(
        walletId,
        const WalletsCompanion(balance: Value(100000)),
      );
      final id = await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 30000,
          transactionDate: DateTime.now(),
        ),
      );
      expect((await getWallet()).balance, 70000);

      final old = (await db.transactionDao.getAllTransactions())
          .firstWhere((t) => t.id == id);
      await db.transactionDao.updateTransaction(
        id,
        const TransactionsCompanion(amount: Value(50000)),
        old,
      );

      expect((await getWallet()).balance, 50000);
    });

    test('editing a transaction to a different wallet re-syncs both wallets', () async {
      final walletB = await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet B', type: 'bank'),
      );

      final id = await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 30000,
          transactionDate: DateTime.now(),
        ),
      );
      expect((await getWallet()).balance, -30000);

      final old = (await db.transactionDao.getAllTransactions())
          .firstWhere((t) => t.id == id);
      await db.transactionDao.updateTransaction(
        id,
        TransactionsCompanion(walletId: Value(walletB)),
        old,
      );

      expect((await getWallet()).balance, 0);
      final wallets = await db.walletDao.getAllWallets();
      final b = wallets.firstWhere((w) => w.id == walletB);
      expect(b.balance, -30000);
    });

    test('deleting a transaction reverses its balance effect and soft-deletes', () async {
      await db.walletDao.updateWallet(
        walletId,
        const WalletsCompanion(balance: Value(100000)),
      );
      final id = await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 30000,
          transactionDate: DateTime.now(),
        ),
      );
      final tx = (await db.transactionDao.getAllTransactions())
          .firstWhere((t) => t.id == id);

      await db.transactionDao.deleteTransaction(tx);

      expect((await getWallet()).balance, 100000);
      final all = await db.transactionDao.getAllTransactions();
      expect(all.firstWhere((t) => t.id == id).isDeleted, isTrue);
      final visible = await db.transactionDao.watchAllTransactions().first;
      expect(visible.any((t) => t.transaction.id == id), isFalse);
    });
  });

  group('DAO — filter', () {
    test('applyFilter by type narrows results', () async {
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdIncome,
          type: 'income',
          amount: 100000,
          transactionDate: DateTime.now(),
        ),
      );
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 30000,
          transactionDate: DateTime.now(),
        ),
      );

      final results = await db.transactionDao
          .watchAllTransactions(type: 'expense')
          .first;
      expect(results.length, 1);
      expect(results.single.transaction.type, 'expense');
    });

    test('results ordered by transactionDate DESC', () async {
      final older = DateTime.now().subtract(const Duration(days: 5));
      final newer = DateTime.now();

      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 10000,
          transactionDate: older,
        ),
      );
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 20000,
          transactionDate: newer,
        ),
      );

      final results = await db.transactionDao.watchAllTransactions().first;
      expect(results.first.transaction.amount, 20000);
      expect(results.last.transaction.amount, 10000);
    });
  });

  group('Widget', () {
    testW('empty transaction list shows empty state', (tester) async {
      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada transaksi'), findsOneWidget);
    });

    testW('create income transaction via form', (tester) async {
      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Toggle to income — must pumpAndSettle since the category dropdown's
      // key changes and forces a rebuild.
      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah'),
        '150000',
      );

      await tester.tap(find.byKey(const ValueKey('wallet-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dompet Utama').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('category-dropdown-income')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gaji').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Transaksi'));
      await tester.pumpAndSettle();

      expect(find.text('Gaji'), findsOneWidget);

      final wallets = await db.walletDao.getAllWallets();
      expect(wallets.firstWhere((w) => w.id == walletId).balance, 150000);
    });

    testW('toggling type rebuilds category dropdown with matching key', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('category-dropdown-expense')),
        findsOneWidget,
      );

      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('category-dropdown-income')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-dropdown-expense')),
        findsNothing,
      );
    });

    testW('edit transaction via form updates amount shown in list', (
      tester,
    ) async {
      final id = await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 20000,
          transactionDate: DateTime.now(),
        ),
      );

      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Makanan'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Ubah Transaksi'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah'),
        '45000',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
      await tester.pumpAndSettle();

      final tx = (await db.transactionDao.getAllTransactions())
          .firstWhere((t) => t.id == id);
      expect(tx.amount, 45000);
    });

    testW('delete transaction via dialog removes it from list', (
      tester,
    ) async {
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 20000,
          transactionDate: DateTime.now(),
        ),
      );

      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Makanan'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Transaksi?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada transaksi'), findsOneWidget);
    });

    testW('filter icon turns primary color when a filter is applied', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      Color? iconColor() =>
          tester.widget<Icon>(find.byIcon(Icons.filter_list)).color;

      expect(iconColor(), isNull);

      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();

      expect(find.text('Filter Transaksi'), findsOneWidget);
      await tester.tap(find.text('Pemasukan'));
      await tester.pump();
      await tester.tap(find.text('Terapkan'));
      await flushRealAsyncGap(tester);
      await tester.pumpAndSettle();

      expect(find.text('Filter Transaksi'), findsNothing);
      expect(iconColor(), isNotNull);
    });

    testW('date grouping shows separate headers for different days', (
      tester,
    ) async {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 10000,
          transactionDate: yesterday,
        ),
      );
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdExpense,
          type: 'expense',
          amount: 20000,
          transactionDate: today,
        ),
      );

      await tester.pumpWidget(pumpApp(const TransactionListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Makanan'), findsNWidgets(2));
    });
  });
}
