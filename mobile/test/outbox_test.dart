import 'package:dio/dio.dart';
import 'package:ronditrack_mobile/features/offline/domain/payment_outcome.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/offline/data/payment_outbox.dart';
import 'package:ronditrack_mobile/features/offline/data/rondi_database.dart';

void main() {
  test('one tap makes one persistent key; retry uses exactly the same key',
      () async {
    final db = RondiDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    final usedKeys = <String>[];
    var calls = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls++;
      usedKeys.add(options.headers['Idempotency-Key'] as String);
      if (calls == 1) {
        handler.reject(DioException(requestOptions: options));
      } else {
        handler.resolve(Response<dynamic>(
          requestOptions: options, statusCode: 201));
      }
    }));
    final outbox = PaymentOutbox(db, dio);
    final first = await outbox.enqueue(userId: 'person',
      stokvelId: 'stokvel', cycleId: 'cycle', amountCents: 15050);
    final duplicate = await outbox.enqueue(userId: 'person',
      stokvelId: 'stokvel', cycleId: 'cycle', amountCents: 15050);
    expect(duplicate.id, first.id);
    expect(duplicate.idempotencyKey, first.idempotencyKey);
    expect((await outbox.send(first)).outcome, PaymentOutcome.pending);
    expect(await db.pendingFor('person'), hasLength(1));
    expect((await outbox.retryPending('person')).single.outcome,
      PaymentOutcome.paid);
    expect(usedKeys, [first.idempotencyKey, first.idempotencyKey]);
    expect(await db.pendingFor('person'), isEmpty);
  });
}
