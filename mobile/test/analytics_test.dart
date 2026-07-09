// test/analytics_test.dart

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/core/services/analytics_service.dart';
import 'package:mobile/presentation/screens/analytics/analytics_screen.dart';
import 'package:mobile/presentation/screens/analytics/widgets/anomaly_list.dart';
import 'package:mobile/presentation/screens/analytics/widgets/budget_risk_list.dart';
import 'package:mobile/presentation/screens/analytics/widgets/financial_health_card.dart';
import 'package:mobile/presentation/screens/analytics/widgets/monthly_review_card.dart';
import 'package:mobile/presentation/screens/analytics/widgets/no_spend_day_card.dart';
import 'package:mobile/presentation/screens/analytics/widgets/saving_recommendation_card.dart';
import 'package:mobile/presentation/screens/analytics/widgets/spending_alert_card.dart';
import 'package:mobile/presentation/screens/analytics/widgets/spending_prediction_card.dart';

import 'helpers/test_container.dart';

void main() {
  setUpAll(ensureLocaleData);

  late AppDatabase db;
  late AnalyticsService service;
  late int walletId;
  late int categoryIdExpense;
  late int categoryIdIncome;

  setUp(() async {
    db = createTestDatabase();
    service = AnalyticsService(db);
    walletId = await db.walletDao.createWallet(
      WalletsCompanion.insert(name: 'Dompet', type: 'cash'),
    );
    final categories = await db.categoryDao.getAllCategories();
    categoryIdExpense = categories.firstWhere((c) => c.name == 'Makanan').id;
    categoryIdIncome = categories.firstWhere((c) => c.name == 'Gaji').id;
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> addExpense(double amount, DateTime date) {
    return db.transactionDao.createTransaction(
      TransactionsCompanion.insert(
        walletId: walletId,
        categoryId: categoryIdExpense,
        type: 'expense',
        amount: amount,
        transactionDate: date,
      ),
    );
  }

  group('AnalyticsService', () {
    test('getSpendingAlert: no spending today gives a calm message', () async {
      final data = await service.getSpendingAlert();
      expect(data.isAlertTriggered, isFalse);
      expect(data.todaySpending, 0);
      expect(data.message, contains('Belum ada pengeluaran'));
    });

    test('getSpendingAlert: today far above 30-day average triggers alert', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      // 5 days of a modest daily average.
      for (var i = 1; i <= 5; i++) {
        await addExpense(10000, today.subtract(Duration(days: i)));
      }
      // Today's spending is far more than 1.5x the average.
      await addExpense(100000, today);

      final data = await service.getSpendingAlert();
      expect(data.isAlertTriggered, isTrue);
      expect(data.todaySpending, 100000);
    });

    test('getBudgetRisk: reflects seeded budget risk level', () async {
      await db.budgetDao.createBudget(
        BudgetsCompanion.insert(
          categoryId: categoryIdExpense,
          amount: 100000,
          spentAmount: const Value(150000),
          periodStart: DateTime.now().subtract(const Duration(days: 5)),
          periodEnd: DateTime.now().add(const Duration(days: 5)),
        ),
      );

      final risks = await service.getBudgetRisk();
      expect(risks.single.riskLevel, 'over');
    });

    test('getSpendingPrediction: no data this month returns zeroed result', () async {
      final data = await service.getSpendingPrediction();
      expect(data.currentSpending, 0);
      expect(data.predictedTotal, 0);
      expect(data.message, 'Belum ada data pengeluaran bulan ini');
    });

    test('getSpendingPrediction: projects total from current daily average', () async {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      await addExpense(now.day * 1000.0, startOfMonth);

      final data = await service.getSpendingPrediction();
      expect(data.currentSpending, greaterThan(0));
      expect(data.predictedTotal, greaterThanOrEqualTo(data.currentSpending));
    });

    test('getSavingRecommendation: only lists goals with remaining amount', () async {
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Belum Selesai',
          targetAmount: 100000,
          currentAmount: const Value(40000),
          deadline: DateTime.now().add(const Duration(days: 60)),
        ),
      );
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Sudah Selesai',
          targetAmount: 100000,
          currentAmount: const Value(100000),
          status: const Value('completed'),
          deadline: DateTime.now().add(const Duration(days: 60)),
        ),
      );

      final recs = await service.getSavingRecommendation();
      expect(recs.length, 1);
      expect(recs.single.goalName, 'Belum Selesai');
      expect(recs.single.remainingAmount, 60000);
      expect(
        recs.single.monthlyRequired,
        closeTo(60000 / recs.single.monthsRemaining, 0.01),
      );
    });

    test('getFinancialHealthScore: defaults to 50/D with no data', () async {
      final data = await service.getFinancialHealthScore();
      expect(data.score, 50);
      expect(data.grade, 'D');
    });

    test('getAnomalyDetection: flags a strong outlier against stable history', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // 10 stable baseline expenses (low variance), outside the 7-day window.
      for (var i = 0; i < 10; i++) {
        final amount = i.isEven ? 49000.0 : 51000.0;
        await addExpense(amount, today.subtract(Duration(days: 30 + i)));
      }
      // A single large outlier within the last 7 days.
      await addExpense(500000, today);

      final anomalies = await service.getAnomalyDetection();
      expect(anomalies.length, 1);
      expect(anomalies.single.amount, 500000);
      expect(anomalies.single.deviationScore, greaterThan(2.0));
    });

    test('getAnomalyDetection: fewer than 5 history points yields no anomaly', () async {
      final today = DateTime.now();
      for (var i = 0; i < 3; i++) {
        await addExpense(50000, today.subtract(Duration(days: i)));
      }
      await addExpense(500000, today);

      final anomalies = await service.getAnomalyDetection();
      expect(anomalies, isEmpty);
    });

    test('getMonthlyReview: sums income/expense for the target month', () async {
      final now = DateTime.now();
      final targetMonth = DateTime(now.year, now.month, 1);
      final withinMonth = DateTime(now.year, now.month, 10);

      await db.transactionDao.createTransaction(
        TransactionsCompanion.insert(
          walletId: walletId,
          categoryId: categoryIdIncome,
          type: 'income',
          amount: 1000000,
          transactionDate: withinMonth,
        ),
      );
      await addExpense(400000, withinMonth);

      final review = await service.getMonthlyReview(targetMonth: targetMonth);
      expect(review.totalIncome, 1000000);
      expect(review.totalExpense, 400000);
      expect(review.totalSaving, 600000);
      expect(review.savingRate, closeTo(60, 0.01));
      expect(review.topCategories.single.categoryName, 'Makanan');
    });

    test('getNoSpendDay: counts the streak since the last spend day', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      await addExpense(20000, today.subtract(const Duration(days: 5)));

      final data = await service.getNoSpendDay();
      expect(data.currentStreak, 4);
      expect(data.message, contains('Streak 4 hari'));
    });
  });

  group('Widget', () {
    testW('AnalyticsScreen renders all 8 cards without crash', (
      tester,
    ) async {
      useTallSurface(tester);
      // Seed a non-trivial dataset so every card has real data to render.
      await addExpense(50000, DateTime.now());
      await db.budgetDao.createBudget(
        BudgetsCompanion.insert(
          categoryId: categoryIdExpense,
          amount: 100000,
          spentAmount: const Value(50000),
          periodStart: DateTime.now().subtract(const Duration(days: 5)),
          periodEnd: DateTime.now().add(const Duration(days: 5)),
        ),
      );
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Tabungan',
          targetAmount: 100000,
          currentAmount: const Value(40000),
          deadline: DateTime.now().add(const Duration(days: 60)),
        ),
      );

      await tester.pumpWidget(pumpApp(const AnalyticsScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.byType(SpendingAlertCard), findsOneWidget);
      expect(find.byType(FinancialHealthCard), findsOneWidget);
      expect(find.byType(BudgetRiskList), findsOneWidget);
      expect(find.byType(SpendingPredictionCard), findsOneWidget);
      expect(find.byType(SavingRecommendationCard), findsOneWidget);
      expect(find.byType(AnomalyList), findsOneWidget);
      expect(find.byType(NoSpendDayCard), findsOneWidget);
      expect(find.byType(MonthlyReviewCard), findsOneWidget);
    });
  });
}
