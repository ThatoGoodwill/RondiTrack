import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/data/app_database.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/failure_mapper.dart';

/// Idempotency retention on the API is seven days; local limit is six.
const outboxMaxAge = Duration(days: 6);

class ContributionOutbox {
  ContributionOutbox(this.db, this.dio);
  final AppDatabase db;
  final Dio dio;
  Future<void>? _inflight;

  Future<String> queue({
    required String stokvelId,
    required String cycleId,
    required int amountCents,
  }) async {
    if (amountCents <= 0) throw const RuleFailure('Enter an amount above R 0.');
    final existing = await (db.select(db.pendingContributions)
      ..where((row) => row.stokvelId.equals(stokvelId) &
        row.cycleId.equals(cycleId))).getSingleOrNull();
    if (existing != null) {
      if (existing.amountCents != amountCents) {
        throw const RuleFailure('There is already an unconfirmed contribution for this cycle. Review or send that payment before changing the amount.');
      }
      return existing.key; // repeated tap reuses the exact same intent
    }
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

  Future<bool> isPending(String key) async =>
      (await (db.select(db.pendingContributions)
        ..where((row) => row.key.equals(key))).getSingleOrNull()) != null;

  Future<void> sendPending() {
    final existing = _inflight;
    if (existing != null) return existing;
    final future = _sendPending();
    _inflight = future;
    return future.whenComplete(() => _inflight = null);
  }

  Future<void> _sendPending() async {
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
        // Preserve the unconfirmed intent for human review. Never silently
        // discard a financial record simply because the API rejected it.
        throw failure;
      }
    }
  }

  Future<void> _remove(String key) async {
    await (db.delete(db.pendingContributions)
      ..where((row) => row.key.equals(key))).go();
  }
}
