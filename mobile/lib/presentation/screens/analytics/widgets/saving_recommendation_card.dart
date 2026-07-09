// lib/presentation/screens/analytics/widgets/saving_recommendation_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class SavingRecommendationCard extends ConsumerWidget {
  const SavingRecommendationCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(savingRecommendationProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 130),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rekomendasi Menabung',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              if (items.isEmpty)
                const Text(
                  'Belum ada target tabungan aktif.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.goalName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.message,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${CurrencyFormatter.format(item.monthlyRequired)}/bulan',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
