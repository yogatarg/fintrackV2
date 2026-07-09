// lib/presentation/screens/analytics/widgets/budget_risk_list.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../providers/analytics_provider.dart';
import '../../../widgets/common/app_card.dart';
import '../../../widgets/common/skeleton_box.dart';

Color _riskColor(String riskLevel) {
  switch (riskLevel) {
    case 'over':
      return AppColors.riskOver;
    case 'high':
      return AppColors.riskHigh;
    case 'medium':
      return AppColors.riskMedium;
    default:
      return AppColors.riskLow;
  }
}

class BudgetRiskList extends ConsumerWidget {
  const BudgetRiskList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(budgetRiskProvider);

    return asyncData.when(
      loading: () => const SkeletonBox(height: 130),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Risiko Budget', style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              if (items.isEmpty)
                const Text(
                  'Tidak ada budget aktif hari ini.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _riskColor(item.riskLevel),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            item.message,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                            ),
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
