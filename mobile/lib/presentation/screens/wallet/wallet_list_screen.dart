// lib/presentation/screens/wallet/wallet_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/wallet_provider.dart';
import '../../widgets/common/app_card.dart';
import 'wallet_form_screen.dart';

class WalletListScreen extends ConsumerWidget {
  const WalletListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletState = ref.watch(walletProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          // walletProvider sudah reactive (watchAllWallets stream), jadi
          // tidak perlu invalidate manual — cukup beri jeda kecil supaya
          // indikator refresh sempat terlihat.
          await Future.delayed(const Duration(milliseconds: 300));
        },
        child: walletState.isLoading && walletState.wallets.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  _TotalBalanceCard(total: walletState.totalBalance),
                  const SizedBox(height: AppSpacing.lg),
                  if (walletState.wallets.isEmpty)
                    _buildEmptyState()
                  else
                    ...walletState.wallets.map(
                      (wallet) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.sm,
                        ),
                        child: _WalletTile(
                          wallet: wallet,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => WalletFormScreen(wallet: wallet),
                            ),
                          ),
                          onLongPress: () =>
                              _confirmDelete(context, ref, wallet),
                        ),
                      ),
                    ),
                  const SizedBox(height: 80),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'wallet-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const WalletFormScreen()),
        ),
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            size: 48,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Belum ada wallet',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Wallet wallet,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Hapus Wallet?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: Text(
            'Wallet "${wallet.name}" akan dihapus. Tindakan ini tidak '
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
      final success = await ref.read(walletProvider.notifier).delete(wallet.id);
      if (!context.mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.expense,
            content: Text('Gagal menghapus wallet.'),
          ),
        );
      }
    }
  }
}

class _TotalBalanceCard extends StatelessWidget {
  final double total;

  const _TotalBalanceCard({required this.total});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Saldo', style: AppTextStyles.label),
          const SizedBox(height: 10),
          Text(
            CurrencyFormatter.format(total),
            style: AppTextStyles.heroAmount,
          ),
        ],
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  final Wallet wallet;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _WalletTile({
    required this.wallet,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final icon = kWalletIcons[wallet.icon] ?? Icons.account_balance_wallet;
    final color =
        wallet.color != null ? colorFromHex(wallet.color!) : AppColors.primary;
    final typeLabel = kWalletTypeLabels[wallet.type] ?? wallet.type;

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(wallet.name, style: AppTextStyles.body),
                const SizedBox(height: 2),
                Text(typeLabel, style: AppTextStyles.label),
              ],
            ),
          ),
          Text(
            CurrencyFormatter.format(wallet.balance),
            style: AppTextStyles.mediumAmount,
          ),
        ],
      ),
    );
  }
}
