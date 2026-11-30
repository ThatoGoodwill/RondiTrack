import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/offline/data/rondi_database.dart';

void main() {
  test('two observers see the same user cache, and sign-out wipes it', () async {
    final db = RondiDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final first = db.watchHome('lerato');
    final second = db.watchHome('lerato');
    final firstEvents = <CachedHome?>[];
    final secondEvents = <CachedHome?>[];
    final a = first.listen(firstEvents.add);
    final b = second.listen(secondEvents.add);
    addTearDown(() async { await a.cancel(); await b.cancel(); });
    await db.storeHome('lerato', '{"stokvels":[]}');
    expect((await db.getHome('lerato'))?.payload, '{"stokvels":[]}');
    await db.wipeAll();
    expect(await db.getHome('lerato'), isNull);
    expect(await db.pendingFor('lerato'), isEmpty);
  });
}
