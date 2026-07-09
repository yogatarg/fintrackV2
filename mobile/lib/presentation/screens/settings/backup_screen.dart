// lib/presentation/screens/settings/backup_screen.dart

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/backup_service.dart';
import '../../widgets/common/app_card.dart';

class BackupImportScreen extends ConsumerStatefulWidget {
  const BackupImportScreen({super.key});

  @override
  ConsumerState<BackupImportScreen> createState() => _BackupImportScreenState();
}

class _BackupImportScreenState extends ConsumerState<BackupImportScreen> {
  bool _isLoading = false;
  Map<String, dynamic>? _previewData;

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    final path = result?.files.single.path;
    if (path == null) return;

    setState(() => _isLoading = true);

    final importResult = await ref.read(backupServiceProvider).importJson(path);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (importResult.previewData != null) {
      setState(() => _previewData = importResult.previewData);
    } else {
      _showSnackBar(
        importResult.errorMessage ?? 'Gagal membaca file backup.',
        isError: true,
      );
    }
  }

  Future<void> _executeImport() async {
    final data = _previewData;
    if (data == null) return;

    setState(() => _isLoading = true);

    final result = await ref.read(backupServiceProvider).executeImport(data);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      _showSnackBar(
        'Import berhasil: ${_summarize(result.importedCounts)}',
        isError: false,
      );
      Navigator.of(context).pop();
    } else {
      _showSnackBar(
        result.errorMessage ?? 'Gagal mengimpor data.',
        isError: true,
      );
    }
  }

  void _cancelPreview() {
    setState(() => _previewData = null);
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.expense : AppColors.primary,
        content: Text(message),
      ),
    );
  }

  String _summarize(Map<String, int>? counts) {
    if (counts == null) return '';
    return counts.entries.map((e) => '${e.value} ${e.key}').join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewData;

    return Scaffold(
      appBar: AppBar(title: const Text('Import Data')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.upload_file,
                  size: 64,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Pilih file backup JSON',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'File harus berformat .json dari export FinTrack',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _pickFile,
                    child: _isLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Text('Pilih File'),
                  ),
                ),
              ],
            ),
          ),
          if (preview != null) ...[
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Data yang akan diimport:',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ..._buildPreviewLines(preview),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : _cancelPreview,
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _executeImport,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text('Import Sekarang'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildPreviewLines(Map<String, dynamic> data) {
    final counts = {
      'wallet': (data['wallets'] as List<dynamic>? ?? []).length,
      'kategori': (data['categories'] as List<dynamic>? ?? []).length,
      'transaksi': (data['transactions'] as List<dynamic>? ?? []).length,
      'budget': (data['budgets'] as List<dynamic>? ?? []).length,
      'saving goal': (data['saving_goals'] as List<dynamic>? ?? []).length,
    };

    return counts.entries
        .map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '- ${e.value} ${e.key}',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
        )
        .toList();
  }
}
