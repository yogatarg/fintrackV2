// test/saving_goal_test.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/presentation/screens/saving_goal/saving_goal_list_screen.dart';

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

  group('DAO — addProgress', () {
    test('increases currentAmount by amount while below target', () async {
      final id = await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Liburan',
          targetAmount: 1000000,
          deadline: DateTime.now().add(const Duration(days: 90)),
        ),
      );

      await db.savingGoalDao.addProgress(id, 300000);

      final goal = (await db.savingGoalDao.getAllGoals())
          .firstWhere((g) => g.id == id);
      expect(goal.currentAmount, 300000);
      expect(goal.status, 'active');
    });

    test('clamps currentAmount to target and completes when exceeding it', () async {
      final id = await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Liburan',
          targetAmount: 100000,
          currentAmount: const Value(80000),
          deadline: DateTime.now().add(const Duration(days: 90)),
        ),
      );

      await db.savingGoalDao.addProgress(id, 50000);

      final goal = (await db.savingGoalDao.getAllGoals())
          .firstWhere((g) => g.id == id);
      expect(goal.currentAmount, 100000);
      expect(goal.status, 'completed');
    });

    test('completes when exactly hitting target', () async {
      final id = await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Liburan',
          targetAmount: 100000,
          currentAmount: const Value(80000),
          deadline: DateTime.now().add(const Duration(days: 90)),
        ),
      );

      await db.savingGoalDao.addProgress(id, 20000);

      final goal = (await db.savingGoalDao.getAllGoals())
          .firstWhere((g) => g.id == id);
      expect(goal.currentAmount, 100000);
      expect(goal.status, 'completed');
    });
  });

  group('Widget', () {
    testW('empty saving goal list shows empty state', (tester) async {
      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada target tabungan'), findsOneWidget);
    });

    testW('create saving goal via form appears under Aktif with 0 progress', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Target'),
        'Dana Darurat',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target Nominal'),
        '1000000',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Target'));
      await tester.pumpAndSettle();

      expect(find.text('AKTIF'), findsOneWidget);
      expect(find.text('Dana Darurat'), findsOneWidget);

      final goal = (await db.savingGoalDao.getAllGoals())
          .firstWhere((g) => g.name == 'Dana Darurat');
      expect(goal.currentAmount, 0);
      expect(goal.targetAmount, 1000000);
    });

    testW('active goal shows On Track when progress keeps pace with time', (
      tester,
    ) async {
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Sesuai Target',
          targetAmount: 100000,
          currentAmount: const Value(60000),
          deadline: DateTime.now().add(const Duration(days: 10)),
          createdAt: Value(DateTime.now().subtract(const Duration(days: 10))),
        ),
      );

      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('On Track'), findsOneWidget);
    });

    testW('active goal shows Tertinggal when behind pace', (tester) async {
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Ketinggalan',
          targetAmount: 100000,
          currentAmount: const Value(20000),
          deadline: DateTime.now().add(const Duration(days: 10)),
          createdAt: Value(DateTime.now().subtract(const Duration(days: 10))),
        ),
      );

      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Tertinggal'), findsOneWidget);
    });

    testW('Tambah Tabungan sheet shows remaining amount and quick chips', (
      tester,
    ) async {
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Motor Baru',
          targetAmount: 100000,
          currentAmount: const Value(40000),
          deadline: DateTime.now().add(const Duration(days: 90)),
        ),
      );

      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah Tabungan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sisa target'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      await tester.tap(find.text('100%'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Jumlah'),
      );
      expect(field.controller!.text, '60000');
    });

    testW('goal auto-completes and moves from Aktif to Tercapai at 100%', (
      tester,
    ) async {
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Hampir Selesai',
          targetAmount: 100000,
          currentAmount: const Value(80000),
          deadline: DateTime.now().add(const Duration(days: 90)),
        ),
      );

      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('AKTIF'), findsOneWidget);
      expect(find.text('TERCAPAI'), findsNothing);

      await tester.tap(find.text('Tambah Tabungan'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jumlah'),
        '20000',
      );
      await tester.tap(find.text('Tambahkan'));
      await tester.pumpAndSettle();

      expect(find.text('TERCAPAI'), findsOneWidget);
      expect(find.text('AKTIF'), findsNothing);

      final goal = (await db.savingGoalDao.getAllGoals())
          .firstWhere((g) => g.name == 'Hampir Selesai');
      expect(goal.status, 'completed');
    });

    testW('delete saving goal via dialog', (tester) async {
      await db.savingGoalDao.createGoal(
        SavingGoalsCompanion.insert(
          name: 'Target Hapus',
          targetAmount: 100000,
          deadline: DateTime.now().add(const Duration(days: 90)),
        ),
      );

      await tester.pumpWidget(pumpApp(const SavingGoalListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Target Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Target Tabungan?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada target tabungan'), findsOneWidget);
    });
  });
}
