// lib/presentation/screens/category/category_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/category_provider.dart';
import '../../widgets/common/app_card.dart';
import 'category_form_screen.dart';

Color _colorFromHex(String hex) {
  final value = int.parse(hex.replaceFirst('#', ''), radix: 16);
  return Color(0xFF000000 | value);
}

class CategoryListScreen extends ConsumerWidget {
  const CategoryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryState = ref.watch(categoryProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kategori'),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Pengeluaran'),
              Tab(text: 'Pemasukan'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _CategoryTabList(
              categories: categoryState.expenseCategories,
              onTapCategory: (category) => _navigateToForm(context, category),
              onLongPressCategory: (category) =>
                  _confirmDelete(context, ref, category),
            ),
            _CategoryTabList(
              categories: categoryState.incomeCategories,
              onTapCategory: (category) => _navigateToForm(context, category),
              onLongPressCategory: (category) =>
                  _confirmDelete(context, ref, category),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          heroTag: 'category-fab',
          backgroundColor: AppColors.primary,
          onPressed: () => _navigateToForm(context, null),
          child: const Icon(Icons.add, color: Colors.black),
        ),
      ),
    );
  }

  void _navigateToForm(BuildContext context, Category? category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryFormScreen(category: category),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Hapus Kategori?',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: Text(
            'Kategori "${category.name}" akan dihapus. Tindakan ini tidak '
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
      final success =
          await ref.read(categoryProvider.notifier).delete(category.id);
      if (!context.mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.expense,
            content: Text('Gagal menghapus kategori.'),
          ),
        );
      }
    }
  }
}

class _CategoryTabList extends StatelessWidget {
  final List<Category> categories;
  final void Function(Category) onTapCategory;
  final void Function(Category) onLongPressCategory;

  const _CategoryTabList({
    required this.categories,
    required this.onTapCategory,
    required this.onLongPressCategory,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada kategori',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    return ListView.separated(
      padding: AppSpacing.screenPadding,
      itemCount: categories.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final category = categories[index];
        return _CategoryTile(
          category: category,
          onTap: category.isDefault ? null : () => onTapCategory(category),
          onLongPress:
              category.isDefault ? null : () => onLongPressCategory(category),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _CategoryTile({
    required this.category,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final color = category.color != null
        ? _colorFromHex(category.color!)
        : AppColors.primary;

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.circle, color: color, size: 12),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(category.name, style: AppTextStyles.body),
          ),
          if (category.isDefault)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.elevated,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Default',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}
