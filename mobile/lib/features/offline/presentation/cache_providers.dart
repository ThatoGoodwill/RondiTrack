import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/token_claims.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/session.dart';
import '../data/rondi_database.dart';

class HomeSyncFailure extends Notifier<Failure?> {
  @override
  Failure? build() => null;
  void set(Failure? error) => state = error;
}
final homeSyncFailureProvider =
    NotifierProvider<HomeSyncFailure, Failure?>(HomeSyncFailure.new);

final cachedHomeAgeProvider = StreamProvider.autoDispose<Duration?>((ref) {
  final token = ref.watch(accessSessionProvider)?.token;
  final owner = token == null ? null : userIdFromAccessToken(token);
  if (owner == null) return Stream<Duration?>.value(null);
  return ref.watch(rondiDatabaseProvider).watchHome(owner)
    .map((row) => row == null ? null :
        DateTime.now().toUtc().difference(row.refreshedAt.toUtc()));
});
