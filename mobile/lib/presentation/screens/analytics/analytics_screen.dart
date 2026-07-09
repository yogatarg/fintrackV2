// lib/presentation/screens/analytics/analytics_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/analytics_provider.dart';
import 'widgets/anomaly_list.dart';
import 'widgets/budget_risk_list.dart';
import 'widgets/financial_health_card.dart';
import 'widgets/monthly_review_card.dart';
import 'widgets/no_spend_day_card.dart';
import 'widgets/saving_recommendation_card.dart';
import 'widgets/spending_alert_card.dart';
import 'widgets/spending_prediction_card.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Insights')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _onRefresh(ref),
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: const [
            SpendingAlertCard(),
            SizedBox(height: AppSpacing.md),
            FinancialHealthCard(),
            SizedBox(height: AppSpacing.md),
            BudgetRiskList(),
            SizedBox(height: AppSpacing.md),
            SpendingPredictionCard(),
            SizedBox(height: AppSpacing.md),
            SavingRecommendationCard(),
            SizedBox(height: AppSpacing.md),
            AnomalyList(),
            SizedBox(height: AppSpacing.md),
            NoSpendDayCard(),
            SizedBox(height: AppSpacing.md),
            MonthlyReviewCard(),
          ],
        ),
      ),
    );
  }

  Future<void> _onRefresh(WidgetRef ref) async {
    await Future.wait([
      ref.refresh(spendingAlertProvider.future),
      ref.refresh(financialHealthProvider.future),
      ref.refresh(budgetRiskProvider.future),
      ref.refresh(spendingPredictionProvider.future),
      ref.refresh(savingRecommendationProvider.future),
      ref.refresh(anomalyDetectionProvider.future),
      ref.refresh(noSpendDayProvider.future),
      ref.refresh(monthlyReviewProvider.future),
    ]);
  }
}
