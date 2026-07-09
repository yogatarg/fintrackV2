// lib/presentation/screens/analytics/widgets/spending_prediction_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class SpendingPredictionCard extends ConsumerWidget {
  const SpendingPredictionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(spendingPredictionProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 120),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        final color = data.percentageDifference > 0
            ? AppColors.expense
            : AppColors.income;

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Prediksi Pengeluaran',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              Text(
                CurrencyFormatter.format(data.predictedTotal),
                style: AppTextStyles.mediumAmount,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                data.message,
                style: TextStyle(color: color, fontSize: 12),
              ),
              if (data.daysRemaining > 0) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${data.daysRemaining} hari tersisa bulan ini',
                  style: AppTextStyles.label,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
