import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/auth/token_claims.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/failure_mapper.dart';
import '../../../core/network/session.dart';
import 'rondi_database.dart';

enum PaymentOutcome { paid, pending, refused, waiting, expired }
final class PaymentResult {
  const PaymentResult(this.outcome, {this.message});
  final PaymentOutcome outcome;
  final String? message;
}

/// Maximum retry age = six days, below the API's seven-day key retention.
const maxPaymentAge = Duration(days: 6);

class PaymentOutbox {
  PaymentOutbox(this.db, this.dio, {Uuid? uuid}) :
      uuid = uuid ?? const Uuid();

  final RondiDatabase db;
  final Dio dio;
  final Uuid uuid;

  /// One idempotency key per tap, stored transactionally before network I/O.
  Future<PendingPayment> enqueue({
    required String userId,
    required String stokvelId,
    required String cycleId,
    required int amountCents,
  }) async {
    if (amountCents <= 0) throw const RuleFailure('Enter a positive amount.');
    return db.transaction(() async {
      final existing = await db.pendingFor(userId);
      for (final payment in existing) {
        if (payment.stokvelId == stokvelId &&
            payment.cycleId == cycleId) {
          return payment; // A second tap cannot create a second payment.
        }
      }
      final id = uuid.v4();
      final key = uuid.v4();
      final created = DateTime.now().toUtc();
      await db.into(db.pendingPayments).insert(PendingPaymentsCompanion.insert(
        id: id, ownerId: userId, stokvelId: stokvelId, cycleId: cycleId,
        amountCents: amountCents, idempotencyKey: key,
        createdAt: created));
      return (await db.pendingFor(userId)).firstWhere((row) => row.id == id);
    });
  }

  Future<PaymentResult> send(PendingPayment payment) async {
    if (DateTime.now().toUtc().difference(payment.createdAt.toUtc()) >
        maxPaymentAge) {
      await (db.delete(db.pendingPayments)..where((row) =>
        row.id.equals(payment.id))).go();
      return const PaymentResult(PaymentOutcome.expired,
        message: 'Payment request expired. Check your contributions before trying again.');
    }
    final whole = payment.amountCents ~/ 100;
    final cents = (payment.amountCents % 100).toString().padLeft(2, '0');
    // Raw JSON numeric token avoids converting money through a floating-point
    // double. The server expects decimal rands rather than cents for writes.
    final data = '{"userId":"${payment.ownerId}",'
      '"contributionCycleId":"${payment.cycleId}",'
      '"amount":$whole.$cents}';
    try {
      await dio.post<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(payment.stokvelId)}'
        '/contributions',
        data: data,
        options: Options(contentType: 'application/json',
          headers: {'Idempotency-Key': payment.idempotencyKey}));
      await (db.delete(db.pendingPayments)..where((row) =>
        row.id.equals(payment.id))).go();
      return const PaymentResult(PaymentOutcome.paid);
    } on Object catch (error) {
      final failure = mapFailure(error);
      if (failure is RateLimitedFailure) {
        return PaymentResult(PaymentOutcome.waiting, message: failure.message);
      }
      if (failure is OfflineFailure || failure is ServerFailure) {
        return const PaymentResult(PaymentOutcome.pending,
          message: 'Payment is pending. It has not been recorded yet.');
      }
      if (failure is ConflictFailure || failure is ForbiddenFailure ||
          failure is RuleFailure || failure is ValidationFailure ||
          failure is NotFoundFailure) {
        await (db.delete(db.pendingPayments)..where((row) =>
          row.id.equals(payment.id))).go();
        return PaymentResult(PaymentOutcome.refused, message: failure.message);
      }
      return PaymentResult(PaymentOutcome.pending, message: failure.message);
    }
  }

  Future<List<PaymentResult>> retryPending(String owner) async {
    final results = <PaymentResult>[];
    for (final payment in await db.pendingFor(owner)) {
      results.add(await send(payment));
    }
    return results;
  }
}

final paymentOutboxProvider = Provider<PaymentOutbox>((ref) =>
    PaymentOutbox(ref.watch(rondiDatabaseProvider), ref.watch(dioProvider)));

final currentUserIdProvider = Provider<String?>((ref) {
  final token = ref.watch(accessSessionProvider)?.token;
  return token == null ? null : userIdFromAccessToken(token);
});
