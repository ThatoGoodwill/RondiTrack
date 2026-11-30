import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/database_provider.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/failure_mapper.dart';

/// Idempotency retention on the API is seven days; local limit is six.
const outboxMaxAge = Duration(days: 6);

class ContributionOutbox {
  const ContributionOutbox(this.db, this.dio);
  final AppDatabase db;
  final Dio dio;

  Future<String> queue({
    required String stokvelId,
    required String cycleId,
    required int amountCents,
  }) async {
    if (amountCents <= 0) throw const RuleFailure('Enter an amount above R 0.');
    final existing = await (db.select(db.pendingContributions)
      ..where((row) => row.stokvelId.equals(stokvelId) &
        row.cycleId.equals(cycleId))).getSingleOrNull();
    if (existing != null) return existing.key; // one tap, one pending payment
    final key = const Uuid().v4();
    await db.into(db.pendingContributions).insert(
      PendingContributionsCompanion.insert(
        key: key,
        stokvelId: stokvelId,
        cycleId: cycleId,
        amountCents: amountCents,
        createdAt: DateTime.now().toUtc(),
        retryAt: const Value(null),
      ),
    );
    return key;
  }

  Future<int> pendingCount() async =>
      (await db.select(db.pendingContributions).get()).length;

  Future<void> sendPending() async {
    final rows = await (db.select(db.pendingContributions)
      ..orderBy([(row) => OrderingTerm.asc(row.createdAt)])).get();
    for (final row in rows) {
      final now = DateTime.now().toUtc();
      if (now.difference(row.createdAt.toUtc()) >= outboxMaxAge) {
        await _remove(row.key); // never retry after the API forgets the key
        continue;
      }
      if (row.retryAt != null && now.isBefore(row.retryAt!.toUtc())) continue;
      try {
        final me = await dio.get<dynamic>('/api/v1/me');
        final userId = Map<String, dynamic>.from(me.data as Map)['id'] as String;
        await dio.post<dynamic>(
          '/api/v1/stokvels/${Uri.encodeComponent(row.stokvelId)}/contributions',
          data: {
            'userId': userId,
            'contributionCycleId': row.cycleId,
            'amount': row.amountCents / 100,
          },
          options: Options(headers: {'Idempotency-Key': row.key}),
        );
        await _remove(row.key);
      } on Object catch (error) {
        final failure = mapFailure(error);
        if (failure is RateLimitedFailure) {
          final wait = failure.waitSeconds ?? 60;
          await (db.update(db.pendingContributions)
            ..where((item) => item.key.equals(row.key))).write(
              PendingContributionsCompanion(retryAt: Value(
                now.add(Duration(seconds: wait)))));
          break;
        }
        if (failure is OfflineFailure || failure is ServerFailure) {
          break; // uncertain server outcome: retry later with SAME key
        }
        if (failure is UnauthorisedFailure) break;
        // Definite refusal (403, 404, 409, 422, invalid request).
        await _remove(row.key);
      }
    }
  }

  Future<void> _remove(String key) async {
    await (db.delete(db.pendingContributions)
      ..where((row) => row.key.equals(key))).go();
  }
}

final contributionOutboxProvider = Provider<ContributionOutbox>((ref) =>
  ContributionOutbox(ref.watch(appDatabaseProvider), ref.watch(dioProvider)));
