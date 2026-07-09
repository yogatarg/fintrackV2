// lib/presentation/screens/transaction/transaction_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/local/daos/transaction_dao.dart';
import '../../../providers/transaction_provider.dart';
import '../../widgets/common/app_card.dart';
import 'transaction_filter_sheet.dart';
import 'transaction_form_screen.dart';

Map<DateTime, List<TransactionWithDetails>> _groupByDate(
  List<TransactionWithDetails> items,
) {
  final map = <DateTime, List<TransactionWithDetails>>{};
  for (final item in items) {
    final d = item.transaction.transactionDate;
    final dateKey = DateTime(d.year, d.month, d.day);
    map.putIfAbsent(dateKey, () => []).add(item);
  }
  return map;
}

class TransactionListScreen extends ConsumerWidget {
  const TransactionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionState = ref.watch(transactionProvider);
    final isFilterActive = !transactionState.filter.isEmpty;
    final grouped = _groupByDate(transactionState.items);
    final dateKeys = grouped.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color: isFilterActive ? AppColors.primary : null,
            ),
            onPressed: () => _openFilterSheet(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          // transactionProvider sudah reactive (watchAllTransactions stream),
          // jadi tidak perlu invalidate manual.
          await Future.delayed(const Duration(milliseconds: 300));
        },
        child: transactionState.isLoading && transactionState.items.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : dateKeys.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(
                        child: Text(
                          'Belum ada transaksi',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: AppSpacing.screenPadding,
                    itemCount: dateKeys.length,
                    itemBuilder: (context, index) {
                      final dateKey = dateKeys[index];
                      final items = grouped[dateKey]!;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormatter.toDisplay(
                                dateKey.toIso8601String(),
                              ),
                              style: AppTextStyles.sectionTitle,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ...items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: _TransactionTile(
                                  item: item,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => TransactionFormScreen(
                                        transaction: item.transaction,
                                      ),
                                    ),
                                  ),
                                  onLongPress: () => _confirmDelete(
                                    context,
                                    ref,
                                    item.transaction,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'transaction-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const TransactionFormScreen(),
          ),
        ),
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  void _openFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const TransactionFilterSheet(),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Transaction transaction,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Hapus Transaksi?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: const Text(
            'Transaksi ini akan dihapus. Tindakan ini tidak dapat '
            'dibatalkan.',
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
      final success =
          await ref.read(transactionProvider.notifier).delete(transaction);
      if (!context.mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.expense,
            content: Text('Gagal menghapus transaksi.'),
          ),
        );
      }
    }
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionWithDetails item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _TransactionTile({
    required this.item,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final transaction = item.transaction;
    final isIncome = transaction.type == 'income';
    final amountColor = isIncome ? AppColors.income : AppColors.expense;
    final note = transaction.note;
    final subtitleParts = [
      item.wallet.name,
      if (note != null && note.isNotEmpty) note,
    ];

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isIncome
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: amountColor,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.category.name, style: AppTextStyles.body),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' • '),
                  style: AppTextStyles.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'} ${CurrencyFormatter.format(transaction.amount)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }
}
