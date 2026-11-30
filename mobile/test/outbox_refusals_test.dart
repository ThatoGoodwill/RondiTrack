import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/offline/data/payment_outbox.dart';
import 'package:ronditrack_mobile/features/offline/data/rondi_database.dart';
import 'package:ronditrack_mobile/features/offline/domain/payment_outcome.dart';

void main() {
  Future<(RondiDatabase, PaymentOutbox)> setup(int status,
      {String? retryAfter}) async {
    final db = RondiDatabase(NativeDatabase.memory());
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      handler.reject(DioException(requestOptions: options,
        response: Response<dynamic>(
          requestOptions: options, statusCode: status,
          headers: Headers.fromMap({
            if (retryAfter != null) 'retry-after': [retryAfter],
          }),
          data: {'detail': 'Action refused'})));
    }));
    return (db, PaymentOutbox(db, dio));
  }

  test('a 429 keeps the one key and tells the person the wait', () async {
    final (db, outbox) = await setup(429, retryAfter: '27');
    addTearDown(db.close);
    final payment = await outbox.enqueue(userId: 'member',
      stokvelId: 'stokvel', cycleId: 'cycle', amountCents: 1000);
    final result = await outbox.send(payment);
    expect(result.outcome, PaymentOutcome.waiting);
    expect(result.message, contains('27 seconds'));
    expect((await db.pendingFor('member')).single.idempotencyKey,
      payment.idempotencyKey);
  });

  test('409 refusal removes the item so it cannot pay again', () async {
    final (db, outbox) = await setup(409);
    addTearDown(db.close);
    final payment = await outbox.enqueue(userId: 'member',
      stokvelId: 'stokvel', cycleId: 'cycle', amountCents: 1000);
    final result = await outbox.send(payment);
    expect(result.outcome, PaymentOutcome.refused);
    expect(await db.pendingFor('member'), isEmpty);
  });
}
