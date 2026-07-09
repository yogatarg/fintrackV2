// test/dashboard_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/presentation/screens/analytics/analytics_screen.dart';
import 'package:mobile/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:mobile/presentation/widgets/dashboard/expense_chart.dart';
import 'package:mobile/presentation/widgets/dashboard/monthly_trend_chart.dart';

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
    testW('shows CircularProgressIndicator while loading', (tester) async {
      await tester.pumpWidget(pumpApp(const DashboardScreen(), db: db));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Let the in-flight fetch() settle so no timers/futures leak past
      // this test.
      await tester.pumpAndSettle();
    });

    testW('balance shows 0 with no data, greeting shows default name', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const DashboardScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Hai, Pengguna'), findsOneWidget);
      expect(find.textContaining('Rp'), findsWidgets);
    });

    testW('expense chart does not crash on empty data', (tester) async {
      await tester.pumpWidget(pumpApp(const DashboardScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.byType(ExpenseChart), findsOneWidget);
      expect(find.text('Belum ada pengeluaran bulan ini'), findsOneWidget);
    });

    testW('monthly trend chart renders on empty data', (tester) async {
      useTallSurface(tester);
      await tester.pumpWidget(pumpApp(const DashboardScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.byType(MonthlyTrendChart), findsOneWidget);
    });

    testW('Smart Insights banner navigates to AnalyticsScreen', (
      tester,
    ) async {
      await tester.pumpWidget(pumpApp(const DashboardScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lihat Smart Insights'));
      await tester.pumpAndSettle();

      expect(find.byType(AnalyticsScreen), findsOneWidget);
    });
  });
}
