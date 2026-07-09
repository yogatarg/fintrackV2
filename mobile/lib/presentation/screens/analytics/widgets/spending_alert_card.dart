// lib/presentation/screens/analytics/widgets/spending_alert_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class SpendingAlertCard extends ConsumerWidget {
  const SpendingAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(spendingAlertProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 110),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        final color =
            data.isAlertTriggered ? AppColors.expense : AppColors.primary;

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    data.isAlertTriggered
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    color: color,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Text('Peringatan Pengeluaran',
                      style: AppTextStyles.sectionTitle),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                data.message,
                style:
                    const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hari ini: ${CurrencyFormatter.format(data.todaySpending)}',
                    style: AppTextStyles.label,
                  ),
                  Text(
                    'Rata-rata: ${CurrencyFormatter.format(data.dailyAverage)}',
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
