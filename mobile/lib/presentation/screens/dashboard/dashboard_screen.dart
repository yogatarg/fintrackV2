// lib/presentation/screens/dashboard/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/dashboard/balance_card.dart';
import '../../widgets/dashboard/expense_chart.dart';
import '../../widgets/dashboard/monthly_trend_chart.dart';
import '../analytics/analytics_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardProvider);
    final userName = ref.watch(settingsProvider).userName;
    final data = dashboardState.data;

    return Scaffold(
      appBar: AppBar(title: Text('Hai, $userName')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.read(dashboardProvider.notifier).fetch(),
        child: dashboardState.isLoading && data == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : data == null
                ? Center(
                    child: Text(
                      dashboardState.errorMessage ?? 'Gagal memuat data',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView(
                    padding: AppSpacing.screenPadding,
                    children: [
                      BalanceCard(
                        totalBalance: data.totalBalance,
                        monthlyIncome: data.monthlyIncome,
                        monthlyExpense: data.monthlyExpense,
                        monthlyNet: data.monthlyNet,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _SmartInsightsBanner(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AnalyticsScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const SectionHeader(title: 'Pengeluaran per Kategori'),
                      const SizedBox(height: AppSpacing.sm),
                      ExpenseChart(data: data.expenseByCategory),
                      const SizedBox(height: AppSpacing.lg),
                      const SectionHeader(title: 'Tren 6 Bulan Terakhir'),
                      const SizedBox(height: AppSpacing.sm),
                      MonthlyTrendChart(data: data.monthlyTrend),
                    ],
                  ),
      ),
    );
  }
}

class _SmartInsightsBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _SmartInsightsBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(
              child: Text(
                'Lihat Smart Insights',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.primary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
