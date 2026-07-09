// lib/presentation/screens/analytics/widgets/financial_health_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class FinancialHealthCard extends ConsumerWidget {
  const FinancialHealthCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(financialHealthProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 190),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Skor Kesehatan Finansial',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${data.score}',
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      'Grade ${data.grade}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _ComponentBar(
                  label: 'Kepatuhan Budget', value: data.budgetCompliance),
              const SizedBox(height: AppSpacing.xs),
              _ComponentBar(
                  label: 'Konsistensi Menabung', value: data.savingConsistency),
              const SizedBox(height: AppSpacing.xs),
              _ComponentBar(
                  label: 'Rasio Pengeluaran', value: data.expenseRatio),
              const SizedBox(height: AppSpacing.xs),
              _ComponentBar(
                  label: 'Stabilitas Finansial',
                  value: data.financialStability),
              const SizedBox(height: AppSpacing.md),
              ...data.insights.map(
                (insight) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ',
                          style: TextStyle(color: AppColors.textMuted)),
                      Expanded(
                        child: Text(
                          insight,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ComponentBar extends StatelessWidget {
  final String label;
  final double value;

  const _ComponentBar({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.label),
            Text('${value.toStringAsFixed(0)}%', style: AppTextStyles.label),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: LinearProgressIndicator(
            value: (value / 100).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: AppColors.elevated,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ],
    );
  }
}
