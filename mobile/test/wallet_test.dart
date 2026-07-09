// test/wallet_test.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/presentation/screens/wallet/wallet_list_screen.dart';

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
    test('createWallet defaults balance to 0', () async {
      final id = await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet Test', type: 'cash'),
      );
      final wallets = await db.walletDao.getAllWallets();
      final wallet = wallets.firstWhere((w) => w.id == id);
      expect(wallet.balance, 0.0);
    });
  });

  group('Widget', () {
    testW('empty wallet list shows empty state', (tester) async {
      await tester.pumpWidget(pumpApp(const WalletListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada wallet'), findsOneWidget);
    });

    testW('create wallet via form sets balance to 0', (tester) async {
      await tester.pumpWidget(pumpApp(const WalletListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Wallet'),
        'Dompet Baru',
      );
      await tester.tap(find.text('Bank'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Wallet'));
      await tester.pumpAndSettle();

      expect(find.text('Dompet Baru'), findsOneWidget);

      final wallets = await db.walletDao.getAllWallets();
      final created = wallets.firstWhere((w) => w.name == 'Dompet Baru');
      expect(created.balance, 0.0);
      expect(created.type, 'bank');
    });

    testW('edit wallet updates name in list', (tester) async {
      await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet Lama', type: 'cash'),
      );

      await tester.pumpWidget(pumpApp(const WalletListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dompet Lama'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Ubah Wallet'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Wallet'),
        'Dompet Diubah',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Dompet Diubah'), findsOneWidget);
      expect(find.text('Dompet Lama'), findsNothing);
    });

    testW('cancel delete dialog leaves wallet in place', (tester) async {
      await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet Aman', type: 'cash'),
      );

      await tester.pumpWidget(pumpApp(const WalletListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Dompet Aman'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Wallet?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Dompet Aman'), findsOneWidget);
    });

    testW('confirm delete removes wallet from list', (tester) async {
      await db.walletDao.createWallet(
        WalletsCompanion.insert(name: 'Dompet Hapus', type: 'cash'),
      );

      await tester.pumpWidget(pumpApp(const WalletListScreen(), db: db));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Dompet Hapus'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Dompet Hapus'), findsNothing);
      expect(find.text('Belum ada wallet'), findsOneWidget);
    });

    testW('total balance reflects sum of all wallets', (tester) async {
      await db.walletDao.createWallet(
        WalletsCompanion.insert(
          name: 'Dompet A',
          type: 'cash',
          balance: const Value(100000),
        ),
      );
      await db.walletDao.createWallet(
        WalletsCompanion.insert(
          name: 'Dompet B',
          type: 'bank',
          balance: const Value(50000),
        ),
      );

      await tester.pumpWidget(pumpApp(const WalletListScreen(), db: db));
      await tester.pumpAndSettle();

      expect(find.text('Total Saldo'), findsOneWidget);
      expect(find.textContaining('150.000'), findsOneWidget);
    });
  });
}
