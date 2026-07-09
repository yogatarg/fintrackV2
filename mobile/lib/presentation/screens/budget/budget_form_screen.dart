// lib/presentation/screens/budget/budget_form_screen.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/budget_provider.dart';
import '../../../providers/category_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

String _formatAmountForInput(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.toStringAsFixed(0);
  }
  return amount.toString();
}

class BudgetFormScreen extends ConsumerStatefulWidget {
  final Budget? budget;

  const BudgetFormScreen({super.key, this.budget});

  @override
  ConsumerState<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends ConsumerState<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  int? _categoryId;
  late DateTime _periodStart;
  late DateTime _periodEnd;
  bool _isSaving = false;

  bool get _isEdit => widget.budget != null;

  DateTime get _maxPeriodEnd =>
      DateTime(_periodStart.year + 1, _periodStart.month, _periodStart.day);

  @override
  void initState() {
    super.initState();
    final budget = widget.budget;
    _amountController = TextEditingController(
      text: budget != null ? _formatAmountForInput(budget.amount) : '',
    );
    _categoryId = budget?.categoryId;
    _periodStart = budget?.periodStart ?? DateTime.now();
    _periodEnd =
        budget?.periodEnd ?? DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickPeriodStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _periodStart,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );
    if (picked == null) return;

    setState(() {
      _periodStart = picked;
      // Pastikan periodEnd tetap valid: tidak sebelum periodStart baru,
      // dan tidak melebihi 1 tahun dari periodStart baru.
      final maxEnd = _maxPeriodEnd;
      if (_periodEnd.isBefore(_periodStart) || _periodEnd.isAfter(maxEnd)) {
        _periodEnd = maxEnd;
      }
    });
  }

  Future<void> _pickPeriodEnd() async {
    final maxEnd = _maxPeriodEnd;
    final picked = await showDatePicker(
      context: context,
      initialDate: _periodEnd.isAfter(maxEnd) ? maxEnd : _periodEnd,
      firstDate: _periodStart,
      lastDate: maxEnd,
    );
    if (picked != null) {
      setState(() => _periodEnd = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.expense,
          content: Text('Pilih kategori terlebih dahulu.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final amount = double.parse(_amountController.text.replaceAll(',', '.'));
    final notifier = ref.read(budgetProvider.notifier);

    final bool success;
    if (_isEdit) {
      success = await notifier.update(
        widget.budget!.id,
        BudgetsCompanion(
          amount: Value(amount),
          periodStart: Value(_periodStart),
          periodEnd: Value(_periodEnd),
        ),
      );
    } else {
      success = await notifier.create(
        BudgetsCompanion.insert(
          categoryId: _categoryId!,
          amount: amount,
          periodStart: _periodStart,
          periodEnd: _periodEnd,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop();
    } else {
      final error = ref.read(budgetProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.expense,
          content: Text(
            'Gagal menyimpan budget${error != null ? ': $error' : ''}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseCategories = ref.watch(categoryProvider).expenseCategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Budget' : 'Tambah Budget'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: expenseCategories
                  .map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  )
                  .toList(),
              // Saat edit, kategori tidak bisa diubah.
              onChanged: _isEdit
                  ? null
                  : (value) => setState(() => _categoryId = value),
              validator: (value) => value == null ? 'Pilih kategori' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            CustomTextField(
              controller: _amountController,
              label: 'Jumlah Budget',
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
            const SizedBox(height: AppSpacing.lg),
            InkWell(
              onTap: _pickPeriodStart,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Periode Mulai',
                ),
                child: Text(
                  DateFormatter.toDisplay(_periodStart.toIso8601String()),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            InkWell(
              onTap: _pickPeriodEnd,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Periode Selesai',
                ),
                child: Text(
                  DateFormatter.toDisplay(_periodEnd.toIso8601String()),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            CustomButton(
              label: _isEdit ? 'Simpan Perubahan' : 'Tambah Budget',
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
