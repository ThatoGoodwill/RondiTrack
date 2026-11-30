import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/network/failure.dart';
import 'package:ronditrack_mobile/core/data/app_database.dart';
import 'package:ronditrack_mobile/features/contributions/data/contribution_outbox.dart';

const stokvel = '11111111-1111-4111-8111-111111111111';
const cycle = '22222222-2222-4222-8222-222222222222';

Dio scriptedDio({required Future<Response<dynamic>> Function(RequestOptions) onPost}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) async {
    if (request.path == '/api/v1/me') {
      handler.resolve(Response<dynamic>(requestOptions: request,
        statusCode: 200, data: {'id': '33333333-3333-4333-8333-333333333333'}));
      return;
    }
    try {
      handler.resolve(await onPost(request));
    } on DioException catch (e) {
      handler.reject(e);
    }
  }));
  return dio;
}

void main() {
  test('two taps for the same pending cycle preserve one key', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async =>
      Response<dynamic>(requestOptions: request, statusCode: 201)));
    final first = await outbox.queue(stokvelId: stokvel, cycleId: cycle,
      amountCents: 45000);
    final second = await outbox.queue(stokvelId: stokvel, cycleId: cycle,
      amountCents: 45000);
    expect(first, second);
    expect(await outbox.pendingCount(), 1);
  });

  test('a changed amount must not inherit an old pending payment', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async =>
      Response<dynamic>(requestOptions: request, statusCode: 201)));
    await outbox.queue(stokvelId: stokvel, cycleId: cycle, amountCents: 10000);
    await expectLater(
      outbox.queue(stokvelId: stokvel, cycleId: cycle, amountCents: 25000),
      throwsA(isA<RuleFailure>()),
    );
    expect(await outbox.pendingCount(), 1);
  });

  test('offline then retry sends exactly the same persisted key', () async {
    var failed = true;
    final sent = <String>[];
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async {
      sent.add(request.headers['Idempotency-Key'] as String);
      if (failed) {
        throw DioException(requestOptions: request,
          type: DioExceptionType.connectionError);
      }
      return Response<dynamic>(requestOptions: request, statusCode: 201);
    }));
    final key = await outbox.queue(stokvelId: stokvel, cycleId: cycle,
      amountCents: 45000);
    await outbox.sendPending();
    expect(await outbox.pendingCount(), 1);
    expect(await outbox.isPending(key), isTrue);
    failed = false;
    await outbox.sendPending();
    expect(sent, [key, key]);
    expect(await outbox.pendingCount(), 0);
    expect(await outbox.isPending(key), isFalse);
  });

  test('two concurrent sync calls cannot submit the same payment twice', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    var requests = 0;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async {
      requests++;
      started.complete();
      await release.future;
      return Response<dynamic>(requestOptions: request, statusCode: 201);
    }));
    await outbox.queue(stokvelId: stokvel, cycleId: cycle, amountCents: 25000);
    final first = outbox.sendPending();
    await started.future;
    final second = outbox.sendPending();
    release.complete();
    await Future.wait([first, second]);
    expect(requests, 1);
    expect(await outbox.pendingCount(), 0);
  });

  test('429 retains the same key and waits as directed by API', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var calls = 0;
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async {
      calls++;
      throw DioException(requestOptions: request,
        response: Response<dynamic>(requestOptions: request,
          statusCode: 429,
          headers: Headers.fromMap({'retry-after':['20']})));
    }));
    await outbox.queue(stokvelId: stokvel, cycleId: cycle,
      amountCents: 25000);
    await outbox.sendPending();
    await outbox.sendPending();
    expect(calls, 1);
    expect(await outbox.pendingCount(), 1);
  });

  test('409 keeps an unconfirmed payment for human review', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async {
      throw DioException(requestOptions: request,
        response: Response<dynamic>(requestOptions: request,
          statusCode: 409));
    }));
    await outbox.queue(stokvelId: stokvel, cycleId: cycle, amountCents: 100);
    await expectLater(outbox.sendPending(), throwsA(isA<ConflictFailure>()));
    expect(await outbox.pendingCount(), 1);
  });

  test('outbox survives database close and reopen with the same key', () async {
    final directory = await Directory.systemTemp.createTemp('rondi-outbox-');
    addTearDown(() => directory.delete(recursive: true));
    final path = File('${directory.path}/outbox.sqlite');
    final dio = scriptedDio(onPost: (request) async =>
      Response<dynamic>(requestOptions: request, statusCode: 201));
    final firstDb = AppDatabase(NativeDatabase(path));
    final original = await ContributionOutbox(firstDb, dio).queue(
      stokvelId: stokvel, cycleId: cycle, amountCents: 35000);
    await firstDb.close();
    final secondDb = AppDatabase(NativeDatabase(path));
    addTearDown(secondDb.close);
    final rows = await secondDb.select(secondDb.pendingContributions).get();
    expect(rows.single.key, original);
  });

  test('shared-phone sign-out wipe clears cache and pending money', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final outbox = ContributionOutbox(db, scriptedDio(onPost: (request) async =>
      Response<dynamic>(requestOptions: request, statusCode: 201)));
    await outbox.queue(stokvelId: stokvel, cycleId: cycle, amountCents: 1000);
    await db.wipeMemberData();
    expect(await outbox.pendingCount(), 0);
    expect(await db.select(db.homeSnapshots).get(), isEmpty);
  });
}
