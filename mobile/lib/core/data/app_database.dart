import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// The last complete Home document. Sign-out deletes the entire table.
class HomeSnapshots extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class DetailSnapshots extends Table {
  TextColumn get stokvelId => text()();
  TextColumn get payload => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {stokvelId};
}

class PendingContributions extends Table {
  TextColumn get key => text()();
  TextColumn get stokvelId => text()();
  TextColumn get cycleId => text()();
  IntColumn get amountCents => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get retryAt => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {key};
}

/// Only financial summaries and pending payments; never proof files or bank data.
@DriftDatabase(tables: [HomeSnapshots, DetailSnapshots, PendingContributions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'ronditrack'));

  @override
  int get schemaVersion => 1;

  Future<void> wipeMemberData() async {
    await delete(pendingContributions).go();
    await delete(homeSnapshots).go();
    await delete(detailSnapshots).go();
  }
}
