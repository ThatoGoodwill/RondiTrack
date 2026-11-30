import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/offline/data/payment_outbox.dart';
import 'package:ronditrack_mobile/features/offline/data/rondi_database.dart';

void main() {
  test('outbox key survives closing and reopening a physical database', () async {
    final folder = await Directory.systemTemp.createTemp('rondi-outbox-');
    addTearDown(() async {
      if (folder.existsSync()) await folder.delete(recursive: true);
    });
    final dbFile = File('${folder.path}/ronditrack.sqlite');
    final first = RondiDatabase(NativeDatabase(dbFile));
    final outbox = PaymentOutbox(first,
      Dio(BaseOptions(baseUrl: 'https://example.invalid')));
    final intent = await outbox.enqueue(userId: 'user-one',
      stokvelId: 'stokvel-one', cycleId: 'cycle-one', amountCents: 50000);
    final key = intent.idempotencyKey;
    await first.close();

    final reopened = RondiDatabase(NativeDatabase(dbFile));
    final existing = await reopened.pendingFor('user-one');
    expect(existing, hasLength(1));
    expect(existing.single.idempotencyKey, key);
    expect(existing.single.amountCents, 50000);
    await reopened.close();
  });
}
