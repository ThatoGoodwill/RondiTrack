import 'package:dio/dio.dart';
import 'dart:convert';
import 'package:drift/drift.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/cache_health.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/data/wire_models.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/failure_mapper.dart';
import '../../stokvel/domain/statuses.dart';
import '../domain/home_repository.dart';
import '../domain/models.dart';

/// All wire-shape knowledge lives in data/. No DTO escapes to presentation.
class ApiHomeRepository implements HomeRepository {
  const ApiHomeRepository(this.dio, {this.db, this.cacheHealth});
  final Dio dio;
  final AppDatabase? db;
  final CacheHealthController? cacheHealth;

  @override
  Future<List<HomeEntry>> loadHome(String persona) async {
    try {
      final response = await dio.get<dynamic>('/api/v1/me/home');
      final body = Map<String, dynamic>.from(response.data as Map);
      final wire = HomeWireResponse.fromJson(body);
      await db?.into(db!.homeSnapshots).insertOnConflictUpdate(
        HomeSnapshotsCompanion.insert(id: 'home',
          payload: jsonEncode(body), fetchedAt: DateTime.now().toUtc()));
      cacheHealth?.fresh();
      return wire.stokvels.map(mapHomeWire).toList(growable: false);
    } on Object catch (error) {
      final failure = mapFailure(error);
      if (failure is OfflineFailure || failure is ServerFailure) {
        final cached = db == null ? null : await (db!.select(db!.homeSnapshots)
          ..where((row) => row.id.equals('home'))).getSingleOrNull();
        if (cached != null) {
          cacheHealth?.stale(cached.fetchedAt);
          final wire = HomeWireResponse.fromJson(
            Map<String, dynamic>.from(jsonDecode(cached.payload) as Map));
          return wire.stokvels.map(mapHomeWire).toList(growable: false);
        }
      }
      throw failure;
    }
  }

  @override
  Future<StokvelDetails> loadDetail(String persona, String stokvelId) async {
    try {
      // The server-derived membership list is the authority. A non-member
      // sees the exact same Not found as an unknown id.
      final entries = await loadHome(persona);
      HomeEntry? selected;
      for (final entry in entries) {
        if (entry.membership.stokvelId == stokvelId) selected = entry;
      }
      if (selected == null) throw const NotFoundFailure();

      final cycle = selected.currentCycle;
      if (cycle == null) return StokvelDetails(home: selected, contributions: []);
      final response = await dio.get<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(stokvelId)}/contributions',
        queryParameters: {'cycleId': cycle.id, 'pageSize': 100},
      );
      final body = Map<String, dynamic>.from(response.data as Map);
      final wire = ContributionPageWire.fromJson(body);
      final contributions = wire.items.map(mapContributionWire).toList(growable: false);
      await db?.into(db!.detailSnapshots).insertOnConflictUpdate(
        DetailSnapshotsCompanion.insert(stokvelId: stokvelId,
          payload: jsonEncode(body), fetchedAt: DateTime.now().toUtc()));
      return StokvelDetails(home: selected, contributions: contributions);
    } on Object catch (error) {
      final failure = mapFailure(error);
      if (failure is OfflineFailure || failure is ServerFailure) {
        final cached = db == null ? null : await (db!.select(db!.detailSnapshots)
          ..where((row) => row.stokvelId.equals(stokvelId))).getSingleOrNull();
        final entries = await loadHome(persona);
        if (cached != null) {
          HomeEntry? entry;
          for (final item in entries) {
            if (item.membership.stokvelId == stokvelId) entry = item;
          }
          if (entry != null) {
            cacheHealth?.stale(cached.fetchedAt);
            final wire = ContributionPageWire.fromJson(
              Map<String, dynamic>.from(jsonDecode(cached.payload) as Map));
            return StokvelDetails(home: entry,
              contributions: wire.items.map(mapContributionWire).toList());
          }
        }
      }
      throw failure;
    }
  }
}

HomeEntry mapHomeEntry(Map<String, dynamic> data) =>
    mapHomeWire(HomeStokvelWire.fromJson(data));

HomeEntry mapHomeWire(HomeStokvelWire data) {
  final raw = data.currentCycle;
  final cycle = raw == null ? null : CurrentCycle(
    id: raw.id,
    label: raw.label,
    status: CycleStatus.fromApi(raw.status),
    paidCents: Cents(raw.paidCents),
    owedCents: Cents(raw.owedCents),
    endsOnDate: raw.endsOn,
  );
  final due = data.nextPayoutDueUtc;
  return HomeEntry(
    membership: Membership(
      stokvelId: data.stokvelId,
      role: StokvelRole.fromApi(data.role)),
    name: data.name,
    arrearsCents: Cents(data.arrearsCents),
    currentCycle: cycle,
    nextPayoutDueUtc: due == null ? null : DateTime.parse(due).toUtc(),
  );
}

ContributionEntry mapContributionWire(ContributionWire data) {
  final cents = data.amountCents;
  return ContributionEntry(
    id: data.id,
    userId: data.userId,
    amountCents: Cents(cents),
    recordedAtUtc: DateTime.parse(data.recordedAt).toUtc(),
    status: ContributionStatus.recorded,
  );
}
