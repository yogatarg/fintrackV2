// lib/presentation/screens/saving_goal/saving_goal_form_screen.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/saving_goal_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

String _formatAmountForInput(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.toStringAsFixed(0);
  }
  return amount.toString();
}

class SavingGoalFormScreen extends ConsumerStatefulWidget {
  final SavingGoal? goal;

  const SavingGoalFormScreen({super.key, this.goal});

  @override
  ConsumerState<SavingGoalFormScreen> createState() =>
      _SavingGoalFormScreenState();
}

class _SavingGoalFormScreenState extends ConsumerState<SavingGoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late DateTime _deadline;
  bool _isSaving = false;

  bool get _isEdit => widget.goal != null;

  DateTime get _minDeadline {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    _nameController = TextEditingController(text: goal?.name ?? '');
    _targetController = TextEditingController(
      text: goal != null ? _formatAmountForInput(goal.targetAmount) : '',
    );
    _deadline = goal?.deadline ?? _minDeadline;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final minDeadline = _minDeadline;
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline.isBefore(minDeadline) ? minDeadline : _deadline,
      firstDate: minDeadline,
      lastDate: DateTime(DateTime.now().year + 20, 12, 31),
    );
    if (picked != null) {
      setState(() => _deadline = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final name = _nameController.text.trim();
    final target = double.parse(
      _targetController.text.replaceAll(',', '.'),
    );
    final notifier = ref.read(savingGoalProvider.notifier);

    final bool success;
    if (_isEdit) {
      success = await notifier.update(
        widget.goal!.id,
        SavingGoalsCompanion(
          name: Value(name),
          targetAmount: Value(target),
          deadline: Value(_deadline),
        ),
      );
    } else {
      success = await notifier.create(
        SavingGoalsCompanion.insert(
          name: name,
          targetAmount: target,
          deadline: _deadline,
        ),
      );
    }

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
            'Gagal menyimpan target${error != null ? ': $error' : ''}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Ubah Target Tabungan' : 'Tambah Target Tabungan',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            CustomTextField(
              controller: _nameController,
              label: 'Nama Target',
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama wajib diisi'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            CustomTextField(
              controller: _targetController,
              label: 'Target Nominal',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Target wajib diisi';
                }
                final parsed = double.tryParse(value.replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) {
                  return 'Target tidak valid';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            InkWell(
              onTap: _pickDeadline,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Deadline'),
                child: Text(
                  DateFormatter.toDisplay(_deadline.toIso8601String()),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            CustomButton(
              label: _isEdit ? 'Simpan Perubahan' : 'Tambah Target',
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
