// test/category_test.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/presentation/screens/category/category_list_screen.dart';

import 'helpers/test_container.dart';

void main() {
  setUpAll(ensureLocaleData);

  late AppDatabase db;

  setUp(() {
    db = createTestDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  group('DAO', () {
    test('updateCategory on a default category affects 0 rows', () async {
      final categories = await db.categoryDao.getAllCategories();
      final gaji = categories.firstWhere((c) => c.name == 'Gaji');
      expect(gaji.isDefault, isTrue);

      await db.categoryDao.updateCategory(
        gaji.id,
        const CategoriesCompanion(name: Value('Gaji Diubah')),
      );

      final after = await db.categoryDao.getAllCategories();
      final unchanged = after.firstWhere((c) => c.id == gaji.id);
      expect(unchanged.name, 'Gaji');
    });

    test('deleteCategory on a default category affects 0 rows', () async {
      final categories = await db.categoryDao.getAllCategories();
      final gaji = categories.firstWhere((c) => c.name == 'Gaji');

      await db.categoryDao.deleteCategory(gaji.id);

      final after = await db.categoryDao.getAllCategories();
      final unchanged = after.firstWhere((c) => c.id == gaji.id);
      expect(unchanged.isDeleted, isFalse);
    });
  });

  group('Widget', () {
    testW('default categories are seeded and visible with Default badge', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const CategoryListScreen(), db: db));
      await tester.pumpAndSettle();

      // Default tab is Pengeluaran (expense) — 8 default expense categories.
      expect(find.text('Makanan'), findsOneWidget);
      expect(find.text('Default'), findsWidgets);
    });

    testW('tab switch shows correct type list', (tester) async {
      await tester.pumpWidget(pumpApp(const CategoryListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Makanan'), findsOneWidget);
      expect(find.text('Gaji'), findsNothing);

      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();

      expect(find.text('Gaji'), findsOneWidget);
      expect(find.text('Makanan'), findsNothing);
    });

    testW('create custom category appears without Default badge', (
      tester,
    ) async {
      useTallSurface(tester);
      await tester.pumpWidget(pumpApp(const CategoryListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Kategori'),
        'Kategori Kustom',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Kategori'));
      await tester.pumpAndSettle();

      expect(find.text('Kategori Kustom'), findsOneWidget);

      final categories = await db.categoryDao.getAllCategories();
      final created = categories.firstWhere((c) => c.name == 'Kategori Kustom');
      expect(created.isDefault, isFalse);
      expect(created.type, 'expense');
    });

    testW('edit custom category succeeds', (tester) async {
      useTallSurface(tester);
      final id = await db.categoryDao.createCategory(
        CategoriesCompanion.insert(name: 'Kustom Lama', type: 'expense'),
      );

      await tester.pumpWidget(pumpApp(const CategoryListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kustom Lama'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Ubah Kategori'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Kategori'),
        'Kustom Baru',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Kustom Baru'), findsOneWidget);

      final categories = await db.categoryDao.getAllCategories();
      final updated = categories.firstWhere((c) => c.id == id);
      expect(updated.name, 'Kustom Baru');
    });

    testW('delete custom category removes it from list', (tester) async {
      useTallSurface(tester);
      await db.categoryDao.createCategory(
        CategoriesCompanion.insert(name: 'Kustom Hapus', type: 'expense'),
      );

      await tester.pumpWidget(pumpApp(const CategoryListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Kustom Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Kategori?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Kustom Hapus'), findsNothing);
    });

    testW('default category tap and long-press have no effect', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const CategoryListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Makanan'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Kategori'), findsNothing);

      await tester.longPress(find.text('Makanan'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Kategori?'), findsNothing);
    });
  });
}
