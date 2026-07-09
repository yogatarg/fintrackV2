// lib/presentation/screens/analytics/widgets/no_spend_day_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class NoSpendDayCard extends ConsumerWidget {
  const NoSpendDayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(noSpendDayProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 130),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('No Spend Day', style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${data.currentStreak}',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      height: 1,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 6, bottom: 4),
                    child: Text('hari beruntun', style: AppTextStyles.label),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                data.message,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${data.noSpendDaysThisMonth}/${data.totalDaysThisMonth} hari bulan ini',
                    style: AppTextStyles.label,
                  ),
                  Text(
                    'Rekor: ${data.longestStreak} hari',
                    style: AppTextStyles.label,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
