// lib/presentation/screens/transaction/transaction_filter_sheet.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/transaction_provider.dart';
import '../../../providers/wallet_provider.dart';

class TransactionFilterSheet extends ConsumerStatefulWidget {
  const TransactionFilterSheet({super.key});

  @override
  ConsumerState<TransactionFilterSheet> createState() =>
      _TransactionFilterSheetState();
}

class _TransactionFilterSheetState
    extends ConsumerState<TransactionFilterSheet> {
  String? _type;
  int? _walletId;
  int? _categoryId;
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    final filter = ref.read(transactionProvider).filter;
    _type = filter.type;
    _walletId = filter.walletId;
    _categoryId = filter.categoryId;
    if (filter.startDate != null && filter.endDate != null) {
      _dateRange = DateTimeRange(
        start: filter.startDate!,
        end: filter.endDate!,
      );
    }
  }

  void _reset() {
    setState(() {
      _type = null;
      _walletId = null;
      _categoryId = null;
      _dateRange = null;
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  Future<void> _apply() async {
    await ref.read(transactionProvider.notifier).applyFilter(
          TransactionFilter(
            type: _type,
            walletId: _walletId,
            categoryId: _categoryId,
            startDate: _dateRange?.start,
            endDate: _dateRange?.end,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletProvider).wallets;
    final categories = ref.watch(categoryProvider).categories;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filter Transaksi', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSpacing.md),
          const Text('Tipe', style: AppTextStyles.label),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _type == null,
                onSelected: (_) => setState(() => _type = null),
              ),
              ChoiceChip(
                label: const Text('Pemasukan'),
                selected: _type == 'income',
                onSelected: (_) => setState(() => _type = 'income'),
              ),
              ChoiceChip(
                label: const Text('Pengeluaran'),
                selected: _type == 'expense',
                onSelected: (_) => setState(() => _type = 'expense'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Wallet', style: AppTextStyles.label),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<int?>(
            initialValue: _walletId,
            decoration: const InputDecoration(hintText: 'Semua wallet'),
            items: [
              const DropdownMenuItem<int?>(
                child: Text('Semua wallet'),
              ),
              ...wallets.map(
                (w) => DropdownMenuItem<int?>(
                  value: w.id,
                  child: Text(w.name),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _walletId = value),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Kategori', style: AppTextStyles.label),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<int?>(
            initialValue: _categoryId,
            decoration: const InputDecoration(hintText: 'Semua kategori'),
            items: [
              const DropdownMenuItem<int?>(
                child: Text('Semua kategori'),
              ),
              ...categories.map(
                (c) => DropdownMenuItem<int?>(
                  value: c.id,
                  child: Text(c.name),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _categoryId = value),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Rentang Tanggal', style: AppTextStyles.label),
          const SizedBox(height: AppSpacing.xs),
          InkWell(
            onTap: _pickDateRange,
            child: InputDecorator(
              decoration: const InputDecoration(),
              child: Text(
                _dateRange == null
                    ? 'Semua tanggal'
                    : '${DateFormatter.toDisplay(_dateRange!.start.toIso8601String())} - '
                        '${DateFormatter.toDisplay(_dateRange!.end.toIso8601String())}',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _reset,
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ElevatedButton(
                  onPressed: _apply,
                  child: const Text('Terapkan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
