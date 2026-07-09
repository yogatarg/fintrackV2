// test/app_launch_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/presentation/screens/main_shell.dart';
import 'package:mobile/presentation/screens/splash/splash_screen.dart';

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

  group('Widget', () {
    testW('splash screen renders without throwing', (tester) async {
      await tester.pumpWidget(pumpApp(const SplashScreen(), db: db));
      await tester.pump();

      expect(find.text('FinTrack'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Let the pending 1.5s navigation delay elapse so no Timer leaks past
      // this test.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();
    });

    testW('splash navigates to MainShell after the delay', (tester) async {
      await tester.pumpWidget(pumpApp(const SplashScreen(), db: db));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Hai, Pengguna'), findsOneWidget);
    });

    testW('MainShell renders and can switch between all 5 tabs without crash', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const MainShell(), db: db));
      await tester.pumpAndSettle();

      for (final label in [
        'Dashboard',
        'Transaksi',
        'Wallet',
        'Budget & Tabungan',
        'Pengaturan',
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
    });
  });
}
