import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/failure_mapper.dart';
import '../../home/domain/home_repository.dart';
import '../../home/domain/models.dart';
import '../../home/data/api_home_repository.dart';
import 'rondi_database.dart';

/// Reads the last member-scoped response first, refreshes it in the background,
/// and never mixes cache keys between members on a shared phone.
class CachedHomeRepository implements HomeRepository {
  CachedHomeRepository(this.remote, this.dio, this.db,
    this.ownerId, this.syncFailure);

  final ApiHomeRepository remote;
  final Dio dio;
  final RondiDatabase db;
  final String? Function() ownerId;
  final void Function(Failure?) syncFailure;
  DateTime? _lastAttempt;

  Future<List<HomeEntry>> _fetch(String owner) async {
    try {
      final response = await dio.get<dynamic>('/api/v1/me/home');
      final raw = Map<String, dynamic>.from(response.data as Map);
      final rows = (raw['stokvels'] as List)
          .map((item) => mapHomeEntry(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false);
      // The response must pass domain parsing before it replaces the cache.
      await db.storeHome(owner, jsonEncode(raw));
      syncFailure(null);
      return rows;
    } on Object catch (error) {
      final failure = mapFailure(error);
      syncFailure(failure);
      throw failure;
    }
  }

  List<HomeEntry> _decode(String json) {
    final raw = jsonDecode(json) as Map<String, dynamic>;
    return (raw['stokvels'] as List)
        .map((item) => mapHomeEntry(Map<String, dynamic>.from(item as Map)))
        .toList(growable: false);
  }

  @override
  Future<List<HomeEntry>> loadHome(String persona) async {
    final owner = ownerId();
    if (owner == null) throw const UnauthorisedFailure();
    final cached = await db.getHome(owner);
    if (cached != null) {
      final now = DateTime.now();
      if (_lastAttempt == null ||
          now.difference(_lastAttempt!) > const Duration(seconds: 30)) {
        _lastAttempt = now;
        unawaited(_fetch(owner).then<void>((_) {}, onError: (Object _) {}));
      }
      return _decode(cached.payload);
    }
    return _fetch(owner);
  }

  @override
  Future<StokvelDetails> loadDetail(String persona, String stokvelId) async {
    try {
      return await remote.loadDetail(persona, stokvelId);
    } on OfflineFailure {
      final owner = ownerId();
      final cached = owner == null ? null : await db.getHome(owner);
      if (cached == null) rethrow;
      for (final item in _decode(cached.payload)) {
        if (item.membership.stokvelId == stokvelId) {
          // Never fabricate cached contribution rows that weren't saved.
          return StokvelDetails(home: item, contributions: []);
        }
      }
      throw const NotFoundFailure();
    }
  }
}
