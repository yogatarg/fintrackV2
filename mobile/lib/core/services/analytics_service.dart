// lib/core/services/analytics_service.dart

import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class AnalyticsService {
  final AppDatabase _db;

  AnalyticsService(AppDatabase db) : _db = db;

  Future<SpendingAlertData> getSpendingAlert() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final start30 = today.subtract(const Duration(days: 30));

    final tx = _db.transactions;

    // 1. Total pengeluaran hari ini
    final todaySum = tx.amount.sum();
    final todayQuery = _db.selectOnly(tx)
      ..addColumns([todaySum])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(today) &
            tx.transactionDate.isSmallerThanValue(tomorrow),
      );
    final todayRow = await todayQuery.getSingle();
    final todaySpending = todayRow.read(todaySum) ?? 0.0;

    // 2 & 3. Total pengeluaran 30 hari terakhir (exclude hari ini)
    // + jumlah hari aktif (hari yang punya transaksi expense) di rentang itu
    final rangeQuery = _db.selectOnly(tx)
      ..addColumns([tx.amount, tx.transactionDate])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(start30) &
            tx.transactionDate.isSmallerThanValue(today),
      );
    final rangeRows = await rangeQuery.get();

    var totalExpense30Hari = 0.0;
    final activeDays = <String>{};
    for (final row in rangeRows) {
      totalExpense30Hari += row.read(tx.amount) ?? 0.0;
      final date = row.read(tx.transactionDate)!;
      activeDays.add('${date.year}-${date.month}-${date.day}');
    }

    // 4. Rata-rata pengeluaran per hari aktif
    final dailyAverage =
        activeDays.isEmpty ? 0.0 : totalExpense30Hari / activeDays.length;

    // 5. Trigger alert jika pengeluaran hari ini > 1.5x rata-rata harian
    final isAlertTriggered = todaySpending > dailyAverage * 1.5;

    // 6. Persentase di atas rata-rata
    final percentageAboveAverage =
        dailyAverage > 0 ? ((todaySpending / dailyAverage) - 1) * 100 : 0.0;

    // 7. Pesan
    final String message;
    if (todaySpending == 0) {
      message = 'Belum ada pengeluaran hari ini. Pertahankan!';
    } else if (isAlertTriggered) {
      message =
          'Pengeluaran hari ini ${percentageAboveAverage.toStringAsFixed(0)}% '
          'lebih tinggi dibanding rata-rata harian Anda.';
    } else {
      message = 'Pengeluaran hari ini masih dalam batas normal.';
    }

    return SpendingAlertData(
      isAlertTriggered: isAlertTriggered,
      todaySpending: todaySpending,
      dailyAverage: dailyAverage,
      percentageAboveAverage: percentageAboveAverage,
      message: message,
    );
  }

  Future<List<BudgetRiskData>> getBudgetRisk() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final budgets = _db.budgets;
    final categories = _db.categories;

    // 1. Semua budget aktif hari ini, join Categories untuk nama kategori
    final query = _db.select(budgets).join([
      innerJoin(categories, categories.id.equalsExp(budgets.categoryId)),
    ])
      ..where(
        budgets.isDeleted.equals(false) &
            budgets.periodStart.isSmallerOrEqualValue(today) &
            budgets.periodEnd.isBiggerOrEqualValue(today),
      );

    final rows = await query.get();

    // 2. Hitung risk per budget
    return rows.map((row) {
      final budget = row.readTable(budgets);
      final category = row.readTable(categories);

      final usagePercentage =
          budget.amount == 0 ? 0.0 : (budget.spentAmount / budget.amount) * 100;

      final totalDays = budget.periodEnd.difference(budget.periodStart).inDays;
      final elapsedDays = today.difference(budget.periodStart).inDays;
      final periodProgressPercentage =
          totalDays == 0 ? 0.0 : (elapsedDays / totalDays) * 100;

      final String riskLevel;
      if (budget.spentAmount > budget.amount) {
        riskLevel = 'over';
      } else if (usagePercentage > periodProgressPercentage + 20) {
        riskLevel = 'high';
      } else if (usagePercentage >= 80) {
        riskLevel = 'medium';
      } else {
        riskLevel = 'low';
      }

      final usageStr = usagePercentage.toStringAsFixed(0);
      final progressStr = periodProgressPercentage.toStringAsFixed(0);

      final String message;
      switch (riskLevel) {
        case 'over':
          message =
              'Budget ${category.name} melebihi batas! Terpakai $usageStr%';
          break;
        case 'high':
          message =
              'Budget ${category.name} terpakai $usageStr% padahal periode '
              'baru $progressStr%';
          break;
        case 'medium':
          message = 'Budget ${category.name} hampir habis, sudah $usageStr%';
          break;
        default:
          message = 'Budget ${category.name} masih aman, terpakai $usageStr%';
      }

      return BudgetRiskData(
        budgetId: budget.id,
        categoryName: category.name,
        usagePercentage: usagePercentage,
        periodProgressPercentage: periodProgressPercentage,
        riskLevel: riskLevel,
        message: message,
      );
    }).toList();
  }

  Future<SpendingPredictionData> getSpendingPrediction() async {
    // 1. Variabel waktu
    final today = DateTime.now();
    final startOfMonth = DateTime(today.year, today.month, 1);
    final endOfMonth = DateTime(today.year, today.month + 1, 0);
    final dayOfMonth = today.day;
    final totalDaysMonth = endOfMonth.day;
    final daysRemaining = totalDaysMonth - dayOfMonth;

    final tx = _db.transactions;

    // 2. currentSpending: bulan ini s/d hari ini
    final currentSum = tx.amount.sum();
    final currentQuery = _db.selectOnly(tx)
      ..addColumns([currentSum])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(startOfMonth) &
            tx.transactionDate.isSmallerOrEqualValue(today),
      );
    final currentRow = await currentQuery.getSingle();
    final currentSpending = currentRow.read(currentSum) ?? 0.0;

    // 3. Belum ada data pengeluaran bulan ini
    if (currentSpending == 0 || dayOfMonth == 0) {
      return const SpendingPredictionData(
        currentSpending: 0,
        dailyAverage: 0,
        predictedTotal: 0,
        lastMonthSpending: 0,
        percentageDifference: 0,
        daysRemaining: 0,
        message: 'Belum ada data pengeluaran bulan ini',
      );
    }

    // 4 & 5. Prediksi total bulan ini
    final dailyAverage = currentSpending / dayOfMonth;
    final predictedTotal = currentSpending + (dailyAverage * daysRemaining);

    // 6. lastMonthSpending
    final startOfLastMonth = DateTime(today.year, today.month - 1, 1);
    final endOfLastMonth = DateTime(today.year, today.month, 0);
    final lastMonthSum = tx.amount.sum();
    final lastMonthQuery = _db.selectOnly(tx)
      ..addColumns([lastMonthSum])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(startOfLastMonth) &
            tx.transactionDate.isSmallerOrEqualValue(endOfLastMonth),
      );
    final lastMonthRow = await lastMonthQuery.getSingle();
    final lastMonthSpending = lastMonthRow.read(lastMonthSum) ?? 0.0;

    // 7. percentageDifference
    final percentageDifference = lastMonthSpending > 0
        ? ((predictedTotal - lastMonthSpending) / lastMonthSpending) * 100
        : 0.0;

    // 8. message
    final predictedStr = CurrencyFormatter.format(predictedTotal);
    final String message;
    if (lastMonthSpending == 0) {
      message = 'Prediksi pengeluaran bulan ini $predictedStr';
    } else {
      final direction =
          percentageDifference >= 0 ? 'lebih tinggi' : 'lebih rendah';
      final diffStr = percentageDifference.abs().toStringAsFixed(0);
      message =
          'Prediksi $predictedStr, $diffStr% $direction dibanding bulan lalu';
    }

    return SpendingPredictionData(
      currentSpending: currentSpending,
      dailyAverage: dailyAverage,
      predictedTotal: predictedTotal,
      lastMonthSpending: lastMonthSpending,
      percentageDifference: percentageDifference,
      daysRemaining: daysRemaining,
      message: message,
    );
  }

  Future<List<SavingRecommendationData>> getSavingRecommendation() async {
    final now = DateTime.now();

    // 1. Semua saving goal aktif
    final goals = await (_db.select(
      _db.savingGoals,
    )..where((g) => g.status.equals('active') & g.isDeleted.equals(false)))
        .get();

    final result = <SavingRecommendationData>[];

    for (final goal in goals) {
      final remainingAmount = goal.targetAmount - goal.currentAmount;
      if (remainingAmount <= 0) continue;

      // monthsRemaining, minimal 1 bulan
      final rawMonths = goal.deadline.difference(now).inDays / 30;
      final ceilMonths = rawMonths.ceil();
      final monthsRemaining = ceilMonths < 1 ? 1 : ceilMonths;

      final monthlyRequired = remainingAmount / monthsRemaining;

      final isAchievable = monthsRemaining > 0 && remainingAmount > 0;

      final targetStr = CurrencyFormatter.format(goal.targetAmount);
      final monthlyStr = CurrencyFormatter.format(monthlyRequired);

      final message =
          'Untuk mencapai ${goal.name} $targetStr dalam $monthsRemaining '
          'bulan, Anda perlu menabung $monthlyStr per bulan.';

      result.add(
        SavingRecommendationData(
          goalId: goal.id,
          goalName: goal.name,
          targetAmount: goal.targetAmount,
          currentAmount: goal.currentAmount,
          remainingAmount: remainingAmount,
          deadline: DateFormatter.toDisplay(goal.deadline.toIso8601String()),
          monthsRemaining: monthsRemaining,
          monthlyRequired: monthlyRequired,
          isAchievable: isAchievable,
          message: message,
        ),
      );
    }

    return result;
  }

  Future<FinancialHealthData> getFinancialHealthScore() async {
    final now = DateTime.now();

    final budgetCompliance = await _getBudgetComplianceScore(now);
    final savingConsistency = await _getSavingConsistencyScore(now);
    final expenseRatio = await _getExpenseRatioScore(now);
    final financialStability = await _getFinancialStabilityScore();

    final rawScore = (budgetCompliance * 0.30) +
        (savingConsistency * 0.25) +
        (expenseRatio * 0.25) +
        (financialStability * 0.20);
    final score = rawScore.round();

    final String grade;
    if (score >= 85) {
      grade = 'A';
    } else if (score >= 70) {
      grade = 'B';
    } else if (score >= 55) {
      grade = 'C';
    } else if (score >= 40) {
      grade = 'D';
    } else {
      grade = 'F';
    }

    final insights = <String>[];
    if (budgetCompliance < 60) {
      insights.add('Beberapa budget melebihi batas.');
    }
    if (savingConsistency < 60) {
      insights.add('Konsistensi menabung perlu ditingkatkan.');
    }
    if (expenseRatio < 40) {
      insights.add('Rasio pengeluaran terhadap pemasukan tinggi.');
    }
    if (financialStability < 50) {
      insights.add('Progress saving goal masih rendah.');
    }
    if (insights.isEmpty) {
      insights.add('Kondisi keuangan Anda sangat baik!');
    }

    return FinancialHealthData(
      score: score,
      grade: grade,
      budgetCompliance: budgetCompliance,
      savingConsistency: savingConsistency,
      expenseRatio: expenseRatio,
      financialStability: financialStability,
      insights: insights,
    );
  }

  (DateTime, DateTime) _monthBounds(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    return (start, end);
  }

  Future<double> _monthlyTypeTotal(String type, DateTime month) async {
    final (start, end) = _monthBounds(month);
    final tx = _db.transactions;
    final sumAmount = tx.amount.sum();

    final query = _db.selectOnly(tx)
      ..addColumns([sumAmount])
      ..where(
        tx.type.equals(type) &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(start) &
            tx.transactionDate.isSmallerThanValue(end),
      );

    final row = await query.getSingle();
    return row.read(sumAmount) ?? 0.0;
  }

  // KOMPONEN 1: budgetCompliance (30%)
  Future<double> _getBudgetComplianceScore(DateTime now) async {
    final threeMonthsAgo = DateTime(now.year, now.month - 2, 1);

    final budgets = await (_db.select(_db.budgets)
          ..where(
            (b) =>
                b.isDeleted.equals(false) &
                b.periodStart.isBiggerOrEqualValue(threeMonthsAgo),
          ))
        .get();

    if (budgets.isEmpty) return 50.0;

    final compliantCount =
        budgets.where((b) => b.spentAmount <= b.amount).length;

    return (compliantCount / budgets.length) * 100;
  }

  // KOMPONEN 2: savingConsistency (25%)
  Future<double> _getSavingConsistencyScore(DateTime now) async {
    var hasAnyData = false;
    var positiveMonths = 0;

    for (var i = 0; i < 3; i++) {
      final month = DateTime(now.year, now.month - i, 1);
      final income = await _monthlyTypeTotal('income', month);
      final expense = await _monthlyTypeTotal('expense', month);

      if (income > 0 || expense > 0) hasAnyData = true;
      if (income > expense) positiveMonths++;
    }

    if (!hasAnyData) return 50.0;

    return (positiveMonths / 3) * 100;
  }

  // KOMPONEN 3: expenseRatio (25%)
  Future<double> _getExpenseRatioScore(DateTime now) async {
    final income = await _monthlyTypeTotal('income', now);
    final expense = await _monthlyTypeTotal('expense', now);

    if (income == 0) return 50.0;

    final ratio = expense / income;
    final score = (1 - ratio) * 100 + 30;

    if (score < 0) return 0.0;
    if (score > 100) return 100.0;
    return score;
  }

  // KOMPONEN 4: financialStability (20%)
  Future<double> _getFinancialStabilityScore() async {
    final goals = await (_db.select(_db.savingGoals)
          ..where(
            (g) => g.status.equals('active') & g.isDeleted.equals(false),
          ))
        .get();

    if (goals.isEmpty) return 50.0;

    final onTrack = goals.where((g) {
      if (g.targetAmount <= 0) return false;
      final progressPercentage = (g.currentAmount / g.targetAmount) * 100;
      return progressPercentage >= 30;
    }).length;

    return (onTrack / goals.length) * 100;
  }

  Future<List<AnomalyData>> getAnomalyDetection() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final ninetyDaysAgo = today.subtract(const Duration(days: 90));

    final tx = _db.transactions;
    final categories = _db.categories;

    // 1. Transaksi expense 7 hari terakhir, join Category untuk nama
    final recentQuery = _db.select(tx).join([
      innerJoin(categories, categories.id.equalsExp(tx.categoryId)),
    ])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(sevenDaysAgo),
      );
    final recentRows = await recentQuery.get();

    final historyCache = <int, List<Transaction>>{};
    final anomalies = <AnomalyData>[];

    for (final row in recentRows) {
      final transaction = row.readTable(tx);
      final category = row.readTable(categories);

      // 2. Histori 90 hari terakhir untuk kategori yang sama (di-cache)
      var history = historyCache[transaction.categoryId];
      if (history == null) {
        history = await (_db.select(tx)
              ..where(
                (t) =>
                    t.categoryId.equals(transaction.categoryId) &
                    t.type.equals('expense') &
                    t.isDeleted.equals(false) &
                    t.transactionDate.isBiggerOrEqualValue(ninetyDaysAgo),
              ))
            .get();
        historyCache[transaction.categoryId] = history;
      }

      // 3. Minimal 5 data histori
      if (history.length < 5) continue;

      // 4. mean & standar deviasi (sample variance, n-1)
      final amounts = history.map((h) => h.amount).toList();
      final mean = amounts.reduce((a, b) => a + b) / amounts.length;
      final variance =
          amounts.map((a) => (a - mean) * (a - mean)).reduce((a, b) => a + b) /
              (amounts.length - 1);
      final stdDev = math.sqrt(variance);

      // 5. Data terlalu seragam
      if (stdDev < 100) continue;

      // 6. zScore
      final zScore = (transaction.amount - mean) / stdDev;
      if (zScore <= 2.0) continue;

      // 7. Anomali
      final dateStr = DateFormatter.toDisplay(
        transaction.transactionDate.toIso8601String(),
      );

      anomalies.add(
        AnomalyData(
          transactionId: transaction.id,
          categoryName: category.name,
          amount: transaction.amount,
          normalAverage: mean,
          deviationScore: zScore,
          transactionDate: dateStr,
          message: 'Pengeluaran ${category.name} pada $dateStr jauh di atas '
              'pola normal Anda.',
        ),
      );
    }

    // 8. Maksimal 10
    return anomalies.take(10).toList();
  }

  Future<MonthlyReviewData> getMonthlyReview({DateTime? targetMonth}) async {
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, 1);
    final lastMonth = DateTime(now.year, now.month - 1, 1);

    // 1. targetMonth = param ?? bulan lalu
    var resolvedMonth = targetMonth != null
        ? DateTime(targetMonth.year, targetMonth.month, 1)
        : lastMonth;

    // 2. Cegah request bulan yang akan datang
    if (resolvedMonth.isAfter(thisMonth)) {
      resolvedMonth = lastMonth;
    }

    final startOfMonth = DateTime(resolvedMonth.year, resolvedMonth.month, 1);
    final endOfMonth = DateTime(
      resolvedMonth.year,
      resolvedMonth.month + 1,
      0,
    );

    final tx = _db.transactions;

    // 3. totalIncome
    final incomeSum = tx.amount.sum();
    final incomeQuery = _db.selectOnly(tx)
      ..addColumns([incomeSum])
      ..where(
        tx.type.equals('income') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(startOfMonth) &
            tx.transactionDate.isSmallerOrEqualValue(endOfMonth),
      );
    final incomeRow = await incomeQuery.getSingle();
    final totalIncome = incomeRow.read(incomeSum) ?? 0.0;

    // 4. totalExpense
    final expenseSum = tx.amount.sum();
    final expenseQuery = _db.selectOnly(tx)
      ..addColumns([expenseSum])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(startOfMonth) &
            tx.transactionDate.isSmallerOrEqualValue(endOfMonth),
      );
    final expenseRow = await expenseQuery.getSingle();
    final totalExpense = expenseRow.read(expenseSum) ?? 0.0;

    // 5. totalSaving
    final totalSavingRaw = totalIncome - totalExpense;
    final totalSaving = totalSavingRaw < 0 ? 0.0 : totalSavingRaw;

    // 6. savingRate
    final savingRate =
        totalIncome > 0 ? (totalSaving / totalIncome) * 100 : 0.0;

    // 7. topCategories: 5 kategori expense terbesar bulan ini
    final categorySum = tx.amount.sum();
    final topQuery = _db.selectOnly(tx)
      ..addColumns([tx.categoryId, categorySum])
      ..where(
        tx.type.equals('expense') &
            tx.isDeleted.equals(false) &
            tx.transactionDate.isBiggerOrEqualValue(startOfMonth) &
            tx.transactionDate.isSmallerOrEqualValue(endOfMonth),
      )
      ..groupBy([tx.categoryId])
      ..orderBy([OrderingTerm.desc(categorySum)])
      ..limit(5);
    final topRows = await topQuery.get();

    // Ambil semua kategori (termasuk yang sudah soft-deleted) untuk resolve
    // nama, supaya review bulan lampau tetap menampilkan nama kategori lama.
    final allCategories = await _db.select(_db.categories).get();
    final categoryById = {for (final c in allCategories) c.id: c};

    final topCategories = topRows.map((row) {
      final categoryId = row.read(tx.categoryId)!;
      final total = row.read(categorySum) ?? 0.0;
      final category = categoryById[categoryId];
      return CategorySummaryData(
        categoryName: category?.name ?? 'Lainnya',
        total: total,
      );
    }).toList();

    // 8. period format YYYY-MM
    final period = '${resolvedMonth.year.toString().padLeft(4, '0')}-'
        '${resolvedMonth.month.toString().padLeft(2, '0')}';

    return MonthlyReviewData(
      period: period,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      totalSaving: totalSaving,
      savingRate: savingRate,
      topCategories: topCategories,
    );
  }

  Future<NoSpendDayData> getNoSpendDay() async {
    // 1. Variabel waktu
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOfMonth = DateTime(today.year, today.month, 1);
    final yearAgo = today.subtract(const Duration(days: 365));
    final tomorrow = today.add(const Duration(days: 1));

    final tx = _db.transactions;

    // Ambil hari-hari dengan expense dalam 365 hari terakhir sekali saja —
    // himpunan hari bulan ini adalah subset dari rentang ini, jadi tidak
    // perlu query terpisah untuk langkah 2.
    final rows = await (_db.select(tx)
          ..where(
            (t) =>
                t.type.equals('expense') &
                t.isDeleted.equals(false) &
                t.transactionDate.isBiggerOrEqualValue(yearAgo) &
                t.transactionDate.isSmallerThanValue(tomorrow),
          ))
        .get();

    final spendDays = <DateTime>{};
    for (final row in rows) {
      final d = row.transactionDate;
      spendDays.add(DateTime(d.year, d.month, d.day));
    }

    // 2 & 3. Hari expense bulan ini
    final spendDaysThisMonth =
        spendDays.where((d) => !d.isBefore(startOfMonth)).length;
    final totalDaysThisMonth = today.day;
    final noSpendDaysThisMonth = totalDaysThisMonth - spendDaysThisMonth;

    // 4. currentStreak — hitung mundur dari kemarin
    int currentStreak;
    if (spendDays.contains(today)) {
      currentStreak = 0;
    } else {
      var streak = 0;
      var date = today.subtract(const Duration(days: 1));
      while (!spendDays.contains(date)) {
        streak++;
        date = date.subtract(const Duration(days: 1));
        if (streak > 365) break;
      }
      currentStreak = streak;
    }

    // 5. longestStreak — gap terpanjang antar spend days berurutan
    final sortedSpendDays = spendDays.toList()..sort();
    var longestStreak = 0;
    for (var i = 1; i < sortedSpendDays.length; i++) {
      final gap =
          sortedSpendDays[i].difference(sortedSpendDays[i - 1]).inDays - 1;
      if (gap > longestStreak) longestStreak = gap;
    }

    // 6. message
    final String message;
    if (currentStreak > 0) {
      message = 'Streak $currentStreak hari tanpa pengeluaran!';
    } else {
      message = 'Bulan ini $noSpendDaysThisMonth hari tanpa pengeluaran.';
    }

    return NoSpendDayData(
      noSpendDaysThisMonth: noSpendDaysThisMonth,
      spendDaysThisMonth: spendDaysThisMonth,
      totalDaysThisMonth: totalDaysThisMonth,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      message: message,
    );
  }
}

class SpendingAlertData {
  final bool isAlertTriggered;
  final double todaySpending;
  final double dailyAverage;
  final double percentageAboveAverage;
  final String message;

  const SpendingAlertData({
    required this.isAlertTriggered,
    required this.todaySpending,
    required this.dailyAverage,
    required this.percentageAboveAverage,
    required this.message,
  });
}

class BudgetRiskData {
  final int budgetId;
  final String categoryName;
  final double usagePercentage;
  final double periodProgressPercentage;
  final String riskLevel; // low | medium | high | over
  final String message;

  const BudgetRiskData({
    required this.budgetId,
    required this.categoryName,
    required this.usagePercentage,
    required this.periodProgressPercentage,
    required this.riskLevel,
    required this.message,
  });
}

class SpendingPredictionData {
  final double currentSpending;
  final double dailyAverage;
  final double predictedTotal;
  final double lastMonthSpending;
  final double percentageDifference;
  final int daysRemaining;
  final String message;

  const SpendingPredictionData({
    required this.currentSpending,
    required this.dailyAverage,
    required this.predictedTotal,
    required this.lastMonthSpending,
    required this.percentageDifference,
    required this.daysRemaining,
    required this.message,
  });
}

class SavingRecommendationData {
  final int goalId;
  final String goalName;
  final double targetAmount;
  final double currentAmount;
  final double remainingAmount;
  final String deadline;
  final int monthsRemaining;
  final double monthlyRequired;
  final bool isAchievable;
  final String message;

  const SavingRecommendationData({
    required this.goalId,
    required this.goalName,
    required this.targetAmount,
    required this.currentAmount,
    required this.remainingAmount,
    required this.deadline,
    required this.monthsRemaining,
    required this.monthlyRequired,
    required this.isAchievable,
    required this.message,
  });
}

class FinancialHealthData {
  final int score;
  final String grade;
  final double budgetCompliance;
  final double savingConsistency;
  final double expenseRatio;
  final double financialStability;
  final List<String> insights;

  const FinancialHealthData({
    required this.score,
    required this.grade,
    required this.budgetCompliance,
    required this.savingConsistency,
    required this.expenseRatio,
    required this.financialStability,
    required this.insights,
  });
}

class AnomalyData {
  final int transactionId;
  final String categoryName;
  final double amount;
  final double normalAverage;
  final double deviationScore;
  final String transactionDate;
  final String message;

  const AnomalyData({
    required this.transactionId,
    required this.categoryName,
    required this.amount,
    required this.normalAverage,
    required this.deviationScore,
    required this.transactionDate,
    required this.message,
  });
}

class CategorySummaryData {
  final String categoryName;
  final double total;

  const CategorySummaryData({required this.categoryName, required this.total});
}

class MonthlyReviewData {
  final String period;
  final double totalIncome;
  final double totalExpense;
  final double totalSaving;
  final double savingRate;
  final List<CategorySummaryData> topCategories;

  const MonthlyReviewData({
    required this.period,
    required this.totalIncome,
    required this.totalExpense,
    required this.totalSaving,
    required this.savingRate,
    required this.topCategories,
  });
}

class NoSpendDayData {
  final int noSpendDaysThisMonth;
  final int spendDaysThisMonth;
  final int totalDaysThisMonth;
  final int currentStreak;
  final int longestStreak;
  final String message;

  const NoSpendDayData({
    required this.noSpendDaysThisMonth,
    required this.spendDaysThisMonth,
    required this.totalDaysThisMonth,
    required this.currentStreak,
    required this.longestStreak,
    required this.message,
  });
}
