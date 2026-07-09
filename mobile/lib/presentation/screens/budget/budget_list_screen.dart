// lib/presentation/screens/budget/budget_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/local/daos/budget_dao.dart';
import '../../../providers/budget_provider.dart';
import '../../widgets/common/app_card.dart';
import 'budget_form_screen.dart';

String _riskLevelFor(Budget budget) {
  if (budget.spentAmount > budget.amount) return 'over';

  final totalDays = budget.periodEnd.difference(budget.periodStart).inDays;
  final elapsedDays = DateTime.now().difference(budget.periodStart).inDays;

  final usagePercentage =
      budget.amount == 0 ? 0.0 : (budget.spentAmount / budget.amount) * 100;
  final periodProgressPercentage =
      totalDays == 0 ? 0.0 : (elapsedDays / totalDays) * 100;

  if (usagePercentage > periodProgressPercentage + 20) return 'high';
  if (usagePercentage >= 80) return 'medium';
  return 'low';
}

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

String _riskLabel(String riskLevel) {
  switch (riskLevel) {
    case 'over':
      return 'Melebihi';
    case 'high':
      return 'Tinggi';
    case 'medium':
      return 'Waspada';
    default:
      return 'Aman';
  }
}

class BudgetListScreen extends ConsumerWidget {
  const BudgetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetState = ref.watch(budgetProvider);

    return Scaffold(
      body: budgetState.isLoading && budgetState.budgets.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : budgetState.budgets.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada budget',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                )
              : ListView.separated(
                  padding: AppSpacing.screenPadding,
                  itemCount: budgetState.budgets.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = budgetState.budgets[index];
                    return _BudgetTile(
                      item: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BudgetFormScreen(budget: item.budget),
                        ),
                      ),
                      onLongPress: () =>
                          _confirmDelete(context, ref, item.budget),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'budget-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const BudgetFormScreen()),
        ),
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Budget budget,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Hapus Budget?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: const Text(
            'Budget ini akan dihapus. Tindakan ini tidak dapat dibatalkan.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Hapus',
                style: TextStyle(color: AppColors.expense),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final success = await ref.read(budgetProvider.notifier).delete(budget.id);
      if (!context.mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.expense,
            content: Text('Gagal menghapus budget.'),
          ),
        );
      }
    }
  }
}

class _BudgetTile extends StatelessWidget {
  final BudgetWithCategory item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _BudgetTile({
    required this.item,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final budget = item.budget;
    final category = item.category;
    final riskLevel = _riskLevelFor(budget);
    final color = _riskColor(riskLevel);
    final usageRatio = budget.amount == 0
        ? 0.0
        : (budget.spentAmount / budget.amount).clamp(0.0, 1.0);

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(category.name, style: AppTextStyles.body),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  _riskLabel(riskLevel),
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: usageRatio,
              minHeight: 8,
              backgroundColor: AppColors.elevated,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${CurrencyFormatter.format(budget.spentAmount)} / '
                '${CurrencyFormatter.format(budget.amount)}',
                style: AppTextStyles.label,
              ),
              Text(
                '${DateFormatter.toDisplay(budget.periodStart.toIso8601String())} - '
                '${DateFormatter.toDisplay(budget.periodEnd.toIso8601String())}',
                style: AppTextStyles.label,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
