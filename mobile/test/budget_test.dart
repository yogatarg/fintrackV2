// test/budget_test.dart

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/core/services/analytics_service.dart';
import 'package:mobile/presentation/screens/budget/budget_list_screen.dart';

import 'helpers/test_container.dart';

void main() {
  setUpAll(ensureLocaleData);

  late AppDatabase db;
  late int categoryId;

  setUp(() async {
    db = createTestDatabase();
    final categories = await db.categoryDao.getAllCategories();
    categoryId = categories.firstWhere((c) => c.name == 'Makanan').id;
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> seedBudget({
    required double amount,
    required double spentAmount,
    required DateTime periodStart,
    required DateTime periodEnd,
  }) {
    return db.budgetDao.createBudget(
      BudgetsCompanion.insert(
        categoryId: categoryId,
        amount: amount,
        spentAmount: Value(spentAmount),
        periodStart: periodStart,
        periodEnd: periodEnd,
      ),
    );
  }

  group('DAO — spentAmount sync', () {
    test('spentAmount stays 0 when no matching transactions exist', () async {
      final id = await seedBudget(
        amount: 100000,
        spentAmount: 0,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );
      final budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.firstWhere((b) => b.id == id).spentAmount, 0);
    });

    test('creating a matching expense transaction auto-syncs spentAmount', () async {
      final walletId = await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet', type: 'cash'),
      );
      await seedBudget(
        amount: 100000,
        spentAmount: 0,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );

      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryId,
          type: 'expense',
          amount: 40000,
          transactionDate: DateTime.now(),
        ),
      );

      final budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.single.spentAmount, 40000);
    });

    test('spentAmount recomputes from scratch after edit and delete', () async {
      final walletId = await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet', type: 'cash'),
      );
      await seedBudget(
        amount: 100000,
        spentAmount: 0,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );

      final id1 = await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryId,
          type: 'expense',
          amount: 40000,
          transactionDate: DateTime.now(),
        ),
      );
      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryId,
          type: 'expense',
          amount: 20000,
          transactionDate: DateTime.now(),
        ),
      );

      var budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.single.spentAmount, 60000);

      final old = (await db.transactionDao.getAllTransactions())
          .firstWhere((t) => t.id == id1);
      await db.transactionDao.updateTransaction(
        id1,
        const TransactionsCompanion(amount: Value(10000)),
        old,
      );
      budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.single.spentAmount, 30000);

      final tx = (await db.transactionDao.getAllTransactions())
          .firstWhere((t) => t.id == id1);
      await db.transactionDao.deleteTransaction(tx);
      budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.single.spentAmount, 20000);
    });
  });

  group('DAO — risk formula (via AnalyticsService.getBudgetRisk)', () {
    test('risk = over when spentAmount > amount', () async {
      await seedBudget(
        amount: 100000,
        spentAmount: 150000,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );
      final risks = await AnalyticsService(db).getBudgetRisk();
      expect(risks.single.riskLevel, 'over');
    });

    test('risk = high when usage% exceeds periodProgress% + 20', () async {
      // totalDays=20, elapsed=10 -> periodProgress=50%; usage=80% > 70%.
      await seedBudget(
        amount: 100000,
        spentAmount: 80000,
        periodStart: DateTime.now().subtract(const Duration(days: 10)),
        periodEnd: DateTime.now().add(const Duration(days: 10)),
      );
      final risks = await AnalyticsService(db).getBudgetRisk();
      expect(risks.single.riskLevel, 'high');
    });

    test('risk = medium when usage% >= 80 and within periodProgress% + 20', () async {
      // totalDays=20, elapsed=14 -> periodProgress=70%; usage=85% <= 90%.
      await seedBudget(
        amount: 100000,
        spentAmount: 85000,
        periodStart: DateTime.now().subtract(const Duration(days: 14)),
        periodEnd: DateTime.now().add(const Duration(days: 6)),
      );
      final risks = await AnalyticsService(db).getBudgetRisk();
      expect(risks.single.riskLevel, 'medium');
    });

    test('risk = low otherwise', () async {
      await seedBudget(
        amount: 100000,
        spentAmount: 30000,
        periodStart: DateTime.now().subtract(const Duration(days: 10)),
        periodEnd: DateTime.now().add(const Duration(days: 10)),
      );
      final risks = await AnalyticsService(db).getBudgetRisk();
      expect(risks.single.riskLevel, 'low');
    });

    test('usagePercentage is 0 when amount is 0', () async {
      await seedBudget(
        amount: 0,
        spentAmount: 0,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );
      final risks = await AnalyticsService(db).getBudgetRisk();
      expect(risks.single.usagePercentage, 0);
      expect(risks.single.riskLevel, 'low');
    });
  });

  group('Widget', () {
    testW('empty budget list shows empty state', (tester) async {
      await tester.pumpWidget(pumpApp(const BudgetListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada budget'), findsOneWidget);
    });

    testW('create budget via form', (tester) async {
      await tester.pumpWidget(pumpApp(const BudgetListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Makanan').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Budget'),
        '500000',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Budget'));
      await tester.pumpAndSettle();

      final budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.single.amount, 500000);
      expect(find.text('Makanan'), findsOneWidget);
    });

    testW('editing a budget disables the category dropdown', (tester) async {
      final id = await seedBudget(
        amount: 100000,
        spentAmount: 0,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );

      await tester.pumpWidget(pumpApp(const BudgetListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Makanan'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Ubah Budget'), findsOneWidget);
      final dropdown = tester.widget<DropdownButtonFormField<int>>(
        find.byType(DropdownButtonFormField<int>),
      );
      expect(dropdown.onChanged, isNull);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Budget'),
        '250000',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
      await tester.pumpAndSettle();

      final budgets = await db.budgetDao.getAllBudgets();
      expect(budgets.firstWhere((b) => b.id == id).amount, 250000);
    });

    testW('risk labels render correctly for differently-configured budgets', (
      tester,
    ) async {
      useTallSurface(tester);

      final categories = await db.categoryDao.getAllCategories();
      final transport = categories.firstWhere((c) => c.name == 'Transport').id;
      final belanja = categories.firstWhere((c) => c.name == 'Belanja').id;
      final tagihan = categories.firstWhere((c) => c.name == 'Tagihan').id;

      // over: Makanan
      await seedBudget(
        amount: 100000,
        spentAmount: 150000,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );
      // high: Transport
      await db.budgetDao.createBudget(
        BudgetsCompanion.insert(
          categoryId: transport,
          amount: 100000,
          spentAmount: const Value(80000),
          periodStart: DateTime.now().subtract(const Duration(days: 10)),
          periodEnd: DateTime.now().add(const Duration(days: 10)),
        ),
      );
      // medium: Belanja
      await db.budgetDao.createBudget(
        BudgetsCompanion.insert(
          categoryId: belanja,
          amount: 100000,
          spentAmount: const Value(85000),
          periodStart: DateTime.now().subtract(const Duration(days: 14)),
          periodEnd: DateTime.now().add(const Duration(days: 6)),
        ),
      );
      // low: Tagihan
      await db.budgetDao.createBudget(
        BudgetsCompanion.insert(
          categoryId: tagihan,
          amount: 100000,
          spentAmount: const Value(30000),
          periodStart: DateTime.now().subtract(const Duration(days: 10)),
          periodEnd: DateTime.now().add(const Duration(days: 10)),
        ),
      );

      await tester.pumpWidget(pumpApp(const BudgetListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Melebihi'), findsOneWidget);
      expect(find.text('Tinggi'), findsOneWidget);
      expect(find.text('Waspada'), findsOneWidget);
      expect(find.text('Aman'), findsOneWidget);
    });

    testW('delete budget via dialog', (tester) async {
      await seedBudget(
        amount: 100000,
        spentAmount: 0,
        periodStart: DateTime.now().subtract(const Duration(days: 5)),
        periodEnd: DateTime.now().add(const Duration(days: 5)),
      );

      await tester.pumpWidget(pumpApp(const BudgetListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Makanan'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Budget?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada budget'), findsOneWidget);
    });
  });
}
