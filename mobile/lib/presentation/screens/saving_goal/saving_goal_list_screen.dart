// lib/presentation/screens/saving_goal/saving_goal_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/saving_goal_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/section_header.dart';
import 'add_progress_sheet.dart';
import 'saving_goal_form_screen.dart';

bool _isOnTrack(SavingGoal goal) {
  final now = DateTime.now();
  final totalDuration = goal.deadline.difference(goal.createdAt).inDays;
  final elapsedDuration = now.difference(goal.createdAt).inDays;

  if (totalDuration <= 0) {
    return goal.currentAmount >= goal.targetAmount;
  }

  final elapsedRatio = (elapsedDuration / totalDuration).clamp(0.0, 1.0);
  final progressRatio = goal.targetAmount == 0
      ? 1.0
      : (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0);

  return progressRatio >= elapsedRatio;
}

class SavingGoalListScreen extends ConsumerWidget {
  const SavingGoalListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(savingGoalProvider);
    final active = state.activeGoals;
    final completed = state.completedGoals;

    return Scaffold(
      body: active.isEmpty && completed.isEmpty
          ? const Center(
              child: Text(
                'Belum ada target tabungan',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            )
          : ListView(
              padding: AppSpacing.screenPadding,
              children: [
                if (active.isNotEmpty) ...[
                  const SectionHeader(title: 'Aktif'),
                  const SizedBox(height: AppSpacing.sm),
                  ...active.map(
                    (goal) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.sm,
                      ),
                      child: _SavingGoalTile(
                        goal: goal,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SavingGoalFormScreen(goal: goal),
                          ),
                        ),
                        onLongPress: () => _confirmDelete(context, ref, goal),
                        onAddProgress: () =>
                            _openAddProgressSheet(context, goal),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (completed.isNotEmpty) ...[
                  const SectionHeader(title: 'Tercapai'),
                  const SizedBox(height: AppSpacing.sm),
                  ...completed.map(
                    (goal) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.sm,
                      ),
                      child: _SavingGoalTile(
                        goal: goal,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SavingGoalFormScreen(goal: goal),
                          ),
                        ),
                        onLongPress: () => _confirmDelete(context, ref, goal),
                        onAddProgress: null,
                      ),
                    ),
                  ),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'saving-goal-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const SavingGoalFormScreen(),
          ),
        ),
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  void _openAddProgressSheet(BuildContext context, SavingGoal goal) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddProgressSheet(goal: goal),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SavingGoal goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Hapus Target Tabungan?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: Text(
            'Target "${goal.name}" akan dihapus. Tindakan ini tidak '
            'dapat dibatalkan.',
            style: const TextStyle(color: AppColors.textMuted),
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
      final success =
          await ref.read(savingGoalProvider.notifier).delete(goal.id);
      if (!context.mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.expense,
            content: Text('Gagal menghapus target tabungan.'),
          ),
        );
      }
    }
  }
}

class _SavingGoalTile extends StatelessWidget {
  final SavingGoal goal;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback? onAddProgress;

  const _SavingGoalTile({
    required this.goal,
    required this.onTap,
    required this.onLongPress,
    required this.onAddProgress,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = goal.status == 'active';
    final progressRatio = goal.targetAmount == 0
        ? 0.0
        : (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0);

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(goal.name, style: AppTextStyles.body)),
              if (isActive) _StatusBadge(goal: goal),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: progressRatio,
              minHeight: 8,
              backgroundColor: AppColors.elevated,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${CurrencyFormatter.format(goal.currentAmount)} / '
            '${CurrencyFormatter.format(goal.targetAmount)}',
            style: AppTextStyles.label,
          ),
          if (isActive && onAddProgress != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onAddProgress,
                child: const Text('Tambah Tabungan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final SavingGoal goal;

  const _StatusBadge({required this.goal});

  @override
  Widget build(BuildContext context) {
    final onTrack = _isOnTrack(goal);
    final color = onTrack ? AppColors.primary : AppColors.warning;
    final label = onTrack ? 'On Track' : 'Tertinggal';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
