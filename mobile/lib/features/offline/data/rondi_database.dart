import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'rondi_database.g.dart';

class CachedHomes extends Table {
  TextColumn get ownerId => text()();
  TextColumn get payload => text()();
  DateTimeColumn get refreshedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerId};
}

class PendingPayments extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get stokvelId => text()();
  TextColumn get cycleId => text()();
  IntColumn get amountCents => integer()();
  TextColumn get idempotencyKey => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [CachedHomes, PendingPayments])
class RondiDatabase extends _$RondiDatabase {
  RondiDatabase(super.executor);

  factory RondiDatabase.open() =>
      RondiDatabase(driftDatabase(name: 'ronditrack_mobile'));

  @override
  int get schemaVersion => 1;

  Future<void> storeHome(String owner, String json) async {
    await into(cachedHomes).insertOnConflictUpdate(CachedHomesCompanion.insert(
      ownerId: owner, payload: json, refreshedAt: DateTime.now().toUtc()));
  }

  Future<CachedHome?> getHome(String owner) =>
      (select(cachedHomes)..where((row) => row.ownerId.equals(owner)))
          .getSingleOrNull();

  Stream<CachedHome?> watchHome(String owner) =>
      (select(cachedHomes)..where((row) => row.ownerId.equals(owner)))
          .watchSingleOrNull();

  Future<List<PendingPayment>> pendingFor(String owner) =>
      (select(pendingPayments)..where((row) => row.ownerId.equals(owner))
        ..orderBy([(row) => OrderingTerm.asc(row.createdAt)])).get();

  Future<void> wipeAll() async {
    await transaction(() async {
      await delete(cachedHomes).go();
      await delete(pendingPayments).go();
    });
  }
}

final rondiDatabaseProvider = Provider<RondiDatabase>((ref) {
  final database = RondiDatabase.open();
  ref.onDispose(database.close);
  return database;
});
