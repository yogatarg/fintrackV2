// lib/presentation/screens/saving_goal/add_progress_sheet.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/saving_goal_provider.dart';
import '../../widgets/common/custom_text_field.dart';

class AddProgressSheet extends ConsumerStatefulWidget {
  final SavingGoal goal;

  const AddProgressSheet({super.key, required this.goal});

  @override
  ConsumerState<AddProgressSheet> createState() => _AddProgressSheetState();
}

class _AddProgressSheetState extends ConsumerState<AddProgressSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  bool _isSaving = false;

  double get _remaining =>
      (widget.goal.targetAmount - widget.goal.currentAmount).clamp(
        0,
        double.infinity,
      );

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setQuickAmount(double fraction) {
    final amount = _remaining * fraction;
    setState(() {
      _amountController.text = amount == amount.roundToDouble()
          ? amount.toStringAsFixed(0)
          : amount.toStringAsFixed(2);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final amount = double.parse(_amountController.text.replaceAll(',', '.'));
    final success = await ref
        .read(savingGoalProvider.notifier)
        .addProgress(widget.goal.id, amount);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop();
    } else {
      final error = ref.read(savingGoalProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.expense,
          content: Text(
            'Gagal menambah progress${error != null ? ': $error' : ''}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.goal.name, style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sisa target: ${CurrencyFormatter.format(_remaining)}',
              style: AppTextStyles.label,
            ),
            const SizedBox(height: AppSpacing.md),
            CustomTextField(
              controller: _amountController,
              label: 'Jumlah',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Jumlah wajib diisi';
                }
                final parsed = double.tryParse(value.replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) {
                  return 'Jumlah tidak valid';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              children: [
                _QuickAmountChip(
                  label: '25%',
                  onTap: () => _setQuickAmount(0.25),
                ),
                _QuickAmountChip(
                  label: '50%',
                  onTap: () => _setQuickAmount(0.5),
                ),
                _QuickAmountChip(
                  label: '100%',
                  onTap: () => _setQuickAmount(1),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    child: _isSaving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Text('Tambahkan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAmountChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      backgroundColor: AppColors.elevated,
      side: const BorderSide(color: AppColors.border),
      labelStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
    );
  }
}
