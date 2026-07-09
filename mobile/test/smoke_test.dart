// test/smoke_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_container.dart';

void main() {
  test('AppDatabase.forTesting seeds 13 default categories and 3 settings', () async {
    final db = createTestDatabase();
    addTearDown(db.close);

    final categories = await db.categoryDao.getAllCategories();
    expect(categories.length, 13);
    expect(categories.every((c) => c.isDefault), isTrue);

    final userName = await db.getSetting('user_name');
    final currency = await db.getSetting('currency');
    final theme = await db.getSetting('theme');
    expect(userName, 'Pengguna');
    expect(currency, 'IDR');
    expect(theme, 'dark');
  });
}
