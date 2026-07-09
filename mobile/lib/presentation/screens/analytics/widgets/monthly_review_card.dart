// lib/presentation/screens/analytics/widgets/monthly_review_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class MonthlyReviewCard extends ConsumerWidget {
  const MonthlyReviewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(monthlyReviewProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 200),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Review Bulanan',
                      style: AppTextStyles.sectionTitle),
                  Text(data.period, style: AppTextStyles.label),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _StatColumn(
                      label: 'Pemasukan',
                      amount: data.totalIncome,
                      color: AppColors.income,
                    ),
                  ),
                  Expanded(
                    child: _StatColumn(
                      label: 'Pengeluaran',
                      amount: data.totalExpense,
                      color: AppColors.expense,
                    ),
                  ),
                  Expanded(
                    child: _StatColumn(
                      label: 'Tabungan',
                      amount: data.totalSaving,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Saving rate: ${data.savingRate.toStringAsFixed(0)}%',
                style: AppTextStyles.label,
              ),
              if (data.topCategories.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                const Text('Kategori Teratas', style: AppTextStyles.label),
                const SizedBox(height: AppSpacing.xs),
                ...data.topCategories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          c.categoryName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.format(c.total),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _StatColumn({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 4),
        Text(
          CurrencyFormatter.format(amount),
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
