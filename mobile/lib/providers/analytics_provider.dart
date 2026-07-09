// lib/providers/analytics_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_provider.dart';
import '../core/services/analytics_service.dart';

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService(ref.watch(databaseProvider));
});

final spendingAlertProvider = FutureProvider.autoDispose<SpendingAlertData>((
  ref,
) {
  return ref.watch(analyticsServiceProvider).getSpendingAlert();
});

final budgetRiskProvider = FutureProvider.autoDispose<List<BudgetRiskData>>((
  ref,
) {
  return ref.watch(analyticsServiceProvider).getBudgetRisk();
});

final spendingPredictionProvider =
    FutureProvider.autoDispose<SpendingPredictionData>((ref) {
  return ref.watch(analyticsServiceProvider).getSpendingPrediction();
});

final savingRecommendationProvider =
    FutureProvider.autoDispose<List<SavingRecommendationData>>((ref) {
  return ref.watch(analyticsServiceProvider).getSavingRecommendation();
});

final financialHealthProvider =
    FutureProvider.autoDispose<FinancialHealthData>((ref) {
  return ref.watch(analyticsServiceProvider).getFinancialHealthScore();
});

final anomalyDetectionProvider =
    FutureProvider.autoDispose<List<AnomalyData>>((ref) {
  return ref.watch(analyticsServiceProvider).getAnomalyDetection();
});

final monthlyReviewProvider = FutureProvider.autoDispose<MonthlyReviewData>((
  ref,
) {
  return ref.watch(analyticsServiceProvider).getMonthlyReview();
});

final noSpendDayProvider = FutureProvider.autoDispose<NoSpendDayData>((ref) {
  return ref.watch(analyticsServiceProvider).getNoSpendDay();
});
