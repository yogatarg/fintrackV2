// lib/presentation/screens/category/category_form_screen.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/category_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  final Category? category;

  const CategoryFormScreen({super.key, this.category});

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _type;
  bool _isSaving = false;

  bool get _isEdit => widget.category != null;

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    _nameController = TextEditingController(text: category?.name ?? '');
    _type = category?.type ?? 'expense';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final notifier = ref.read(categoryProvider.notifier);
    final name = _nameController.text.trim();

    final bool success;
    if (_isEdit) {
      success = await notifier.update(
        widget.category!.id,
        CategoriesCompanion(name: Value(name), type: Value(_type)),
      );
    } else {
      success = await notifier.create(
        CategoriesCompanion.insert(name: name, type: _type),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop();
    } else {
      final error = ref.read(categoryProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.expense,
          content: Text(
            'Gagal menyimpan kategori${error != null ? ': $error' : ''}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Kategori' : 'Tambah Kategori'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            CustomTextField(
              controller: _nameController,
              label: 'Nama Kategori',
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama wajib diisi'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Tipe', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Pengeluaran'),
                    selected: _type == 'expense',
                    onSelected: (_) => setState(() => _type = 'expense'),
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
                    onSelected: (_) => setState(() => _type = 'income'),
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
            const SizedBox(height: AppSpacing.xl),
            CustomButton(
              label: _isEdit ? 'Simpan Perubahan' : 'Tambah Kategori',
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
