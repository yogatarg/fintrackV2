// test/helpers/test_container.dart

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:meta/meta.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/core/database/database_provider.dart';

AppDatabase createTestDatabase() {
  return AppDatabase.forTesting(NativeDatabase.memory());
}

ProviderContainer createTestContainer({AppDatabase? db}) {
  return ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db ?? createTestDatabase())],
  );
}

List<Override> testOverrides({AppDatabase? db}) {
  return [databaseProvider.overrideWithValue(db ?? createTestDatabase())];
}

Widget pumpApp(Widget home, {AppDatabase? db}) {
  return ProviderScope(
    overrides: testOverrides(db: db),
    child: MaterialApp(
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      home: home,
    ),
  );
}

Future<void> ensureLocaleData() => initializeDateFormatting('id_ID', null);

/// Drift's stream-query cancellation schedules a zero-duration [Timer] when a
/// [StreamSubscription] is cancelled (e.g. a Riverpod StateNotifier's
/// dispose()). If the widget tree is torn down only via flutter_test's
/// automatic end-of-test cleanup, that timer never gets a chance to fire and
/// `flutter_test` fails the test with "A Timer is still pending". Disposing
/// the tree explicitly (by pumping a blank widget) and pumping once more
/// flushes it before the test body returns.
Future<void> disposeAndFlush(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // A bare pump() doesn't advance flutter_test's FakeAsync clock, so a
  // zero-duration Timer scheduled during dispose (above) never actually
  // fires. A tiny explicit duration advances the clock past it.
  await tester.pump(const Duration(milliseconds: 1));
}

/// Drop-in replacement for [testWidgets] that automatically flushes the
/// pending-timer-on-dispose issue (see [disposeAndFlush]) after every test
/// body, so individual tests never need to remember to call it themselves.
@isTest
void testW(
  String description,
  Future<void> Function(WidgetTester tester) callback,
) {
  testWidgets(description, (tester) async {
    await callback(tester);
    await disposeAndFlush(tester);
  });
}

/// Any user action that re-subscribes a Drift stream query mid-test (e.g.
/// applying a transaction filter, which cancels the old subscription and
/// creates a new one) awaits real cross-isolate communication with the
/// NativeDatabase executor that FakeAsync's virtual clock cannot advance —
/// unlike the dispose-time Timer that a duration-pump resolves, this needs a
/// genuine tick of the real event loop. Call right after the triggering tap,
/// before pumpAndSettle().
Future<void> flushRealAsyncGap(WidgetTester tester) {
  return tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
}

/// Opt-in tall viewport for screens with long lists (many seeded/created
/// items) so every item is visible without needing to scroll — scrolling
/// nested Scrollables (e.g. TabBarView + ListView) reliably in flutter_test
/// is fragile. Only use where actually needed: a tall surface can shift
/// where modals/bottom sheets/dialogs anchor, so it's opt-in per test rather
/// than applied to every [testW] test.
void useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
