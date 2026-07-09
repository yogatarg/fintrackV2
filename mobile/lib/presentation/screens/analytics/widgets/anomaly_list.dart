// lib/presentation/screens/analytics/widgets/anomaly_list.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

class AnomalyList extends ConsumerWidget {
  const AnomalyList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(anomalyDetectionProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 120),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Anomali Pengeluaran',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              if (items.isEmpty)
                const Text(
                  'Tidak ada anomali terdeteksi 7 hari terakhir.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.trending_up,
                          color: AppColors.warning,
                          size: 16,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.message,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${CurrencyFormatter.format(item.amount)} · ${item.transactionDate}',
                                style: AppTextStyles.label,
                              ),
                            ],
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
