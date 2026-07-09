// lib/data/local/tables/wallet_table.dart

import 'package:drift/drift.dart';

class Wallets extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 255)();

  TextColumn get type => text()(); // cash | bank | e-wallet | investment

  RealColumn get balance => real().withDefault(const Constant(0))();

  TextColumn get currency => text().withDefault(const Constant('IDR'))();

  TextColumn get icon => text().nullable()();

  TextColumn get color => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}
