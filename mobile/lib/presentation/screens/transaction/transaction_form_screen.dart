// lib/presentation/screens/transaction/transaction_form_screen.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../providers/transaction_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

String _formatAmountForInput(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.toStringAsFixed(0);
  }
  return amount.toString();
}

class TransactionFormScreen extends ConsumerStatefulWidget {
  final Transaction? transaction;

  const TransactionFormScreen({super.key, this.transaction});

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late String _type;
  int? _walletId;
  int? _categoryId;
  late DateTime _date;
  bool _isSaving = false;

  bool get _isEdit => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _amountController = TextEditingController(
      text: tx != null ? _formatAmountForInput(tx.amount) : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');
    _type = tx?.type ?? 'expense';
    _walletId = tx?.walletId;
    _categoryId = tx?.categoryId;
    _date = tx?.transactionDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onTypeChanged(String type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _categoryId = null; // reset saat type berubah
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_walletId == null || _categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.expense,
          content: Text('Pilih wallet dan kategori terlebih dahulu.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final amount = double.parse(_amountController.text.replaceAll(',', '.'));
    final note = _noteController.text.trim();
    final notifier = ref.read(transactionProvider.notifier);

    final bool success;
    if (_isEdit) {
      success = await notifier.update(
        widget.transaction!.id,
        TransactionsCompanion(
          walletId: Value(_walletId!),
          categoryId: Value(_categoryId!),
          type: Value(_type),
          amount: Value(amount),
          note: Value(note.isEmpty ? null : note),
          transactionDate: Value(_date),
        ),
        widget.transaction!,
      );
    } else {
      success = await notifier.create(
        TransactionsCompanion.insert(
          walletId: _walletId!,
          categoryId: _categoryId!,
          type: _type,
          amount: amount,
          note: Value(note.isEmpty ? null : note),
          transactionDate: _date,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      // Transaksi mempengaruhi balance & ringkasan dashboard, tapi
      // dashboardProvider cuma fetch sekali (bukan stream) — invalidate
      // supaya data dashboard ikut ter-refresh.
      ref.invalidate(dashboardProvider);
      Navigator.of(context).pop();
    } else {
      final error = ref.read(transactionProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.expense,
          content: Text(
            'Gagal menyimpan transaksi${error != null ? ': $error' : ''}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletProvider).wallets;
    final categoryState = ref.watch(categoryProvider);
    final categories = _type == 'income'
        ? categoryState.incomeCategories
        : categoryState.expenseCategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Transaksi' : 'Tambah Transaksi'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Pengeluaran'),
                    selected: _type == 'expense',
                    onSelected: (_) => _onTypeChanged('expense'),
                    selectedColor: AppColors.expense.withValues(alpha: 0.2),
                    backgroundColor: AppColors.elevated,
                    labelStyle: TextStyle(
                      color: _type == 'expense'
                          ? AppColors.expense
                          : AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    side: BorderSide(
                      color: _type == 'expense'
                          ? AppColors.expense
                          : AppColors.border,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Pemasukan'),
                    selected: _type == 'income',
                    onSelected: (_) => _onTypeChanged('income'),
                    selectedColor: AppColors.income.withValues(alpha: 0.2),
                    backgroundColor: AppColors.elevated,
                    labelStyle: TextStyle(
                      color: _type == 'income'
                          ? AppColors.income
                          : AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    side: BorderSide(
                      color: _type == 'income'
                          ? AppColors.income
                          : AppColors.border,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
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
            const SizedBox(height: AppSpacing.lg),
            DropdownButtonFormField<int>(
              key: const ValueKey('wallet-dropdown'),
              initialValue: _walletId,
              decoration: const InputDecoration(labelText: 'Wallet'),
              items: wallets
                  .map(
                    (w) => DropdownMenuItem(value: w.id, child: Text(w.name)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _walletId = value),
              validator: (value) => value == null ? 'Pilih wallet' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            DropdownButtonFormField<int>(
              // Key ikut berubah saat tipe berganti supaya dropdown ini
              // benar-benar dibangun ulang (bukan sekadar reassign value)
              // agar reset _categoryId di atas ikut tercermin di tampilan.
              key: ValueKey('category-dropdown-$_type'),
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: categories
                  .map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _categoryId = value),
              validator: (value) => value == null ? 'Pilih kategori' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Tanggal'),
                child: Text(DateFormatter.toDisplay(_date.toIso8601String())),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            CustomTextField(
              controller: _noteController,
              label: 'Catatan (opsional)',
            ),
            const SizedBox(height: AppSpacing.xl),
            CustomButton(
              label: _isEdit ? 'Simpan Perubahan' : 'Tambah Transaksi',
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
