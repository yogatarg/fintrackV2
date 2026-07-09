// lib/presentation/screens/settings/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/backup_service.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/section_header.dart';
import '../category/category_list_screen.dart';
import 'backup_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const SectionHeader(title: 'Profil'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                leading: const Icon(
                  Icons.person_outline,
                  color: AppColors.textMuted,
                ),
                title: const Text('Nama', style: AppTextStyles.body),
                subtitle: Text(
                  settingsState.userName,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                trailing: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onTap: () =>
                    _showEditNameDialog(context, ref, settingsState.userName),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Data'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.label_outline,
                      color: AppColors.textMuted,
                    ),
                    title:
                        const Text('Kelola Kategori', style: AppTextStyles.body),
                    subtitle: const Text(
                      'Tambah, edit, atau hapus kategori',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CategoryListScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.download_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: const Text('Export JSON', style: AppTextStyles.body),
                    subtitle: const Text(
                      'Backup semua data ke file JSON',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    onTap: () => _handleExportJson(context, ref),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.table_chart_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: const Text('Export CSV', style: AppTextStyles.body),
                    subtitle: const Text(
                      'Export transaksi ke spreadsheet',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    onTap: () => _handleExportCsv(context, ref),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.upload_outlined,
                      color: AppColors.textMuted,
                    ),
                    title: const Text('Import Data', style: AppTextStyles.body),
                    subtitle: const Text(
                      'Restore data dari file backup',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BackupImportScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Tentang'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  const ListTile(
                    title: Text('Versi Aplikasi', style: AppTextStyles.body),
                    subtitle: Text(
                      '2.0.0 (Offline First)',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: AppColors.expense,
                    ),
                    title: const Text(
                      'Hapus Semua Data',
                      style: TextStyle(
                        color: AppColors.expense,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Tidak dapat dibatalkan',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    onTap: () => _showClearDataDialog(context, ref),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Ubah Nama',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: CustomTextField(controller: controller, label: 'Nama'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  await ref
                      .read(settingsProvider.notifier)
                      .updateUserName(name);
                }
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    // The dialog's closing route transition can still reference this
    // controller (via CustomTextField's animated decoration) for a frame
    // after showDialog's future resolves — disposing synchronously here
    // races that animation and throws "used after being disposed".
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  Future<void> _handleExportJson(BuildContext context, WidgetRef ref) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
    );

    try {
      await ref.read(backupServiceProvider).exportJson();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal export JSON: $e')));
      }
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  Future<void> _handleExportCsv(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(backupServiceProvider).exportCsv();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal export CSV: $e')));
      }
    }
  }

  Future<void> _showClearDataDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Hapus Semua Data?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: const Text(
            'Semua wallet, transaksi, budget, kategori, dan saving goal '
            'akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.',
            style: TextStyle(color: AppColors.expense),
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
      await ref.read(databaseProvider).clearAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Semua data berhasil dihapus.')),
        );
      }
    }
  }
}
