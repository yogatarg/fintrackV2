// lib/data/local/tables/transaction_table.dart

import 'package:drift/drift.dart';
import 'wallet_table.dart';
import 'category_table.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get walletId => integer().references(Wallets, #id)();

  IntColumn get categoryId => integer().references(Categories, #id)();

  TextColumn get type => text()(); // income | expense

  RealColumn get amount => real()();

  TextColumn get note => text().nullable()();

  DateTimeColumn get transactionDate => dateTime()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}
