import 'package:flutter_riverpod/flutter_riverpod.dart';

class CacheHealth {
  const CacheHealth({this.lastUpdated, this.isStale = false});
  final DateTime? lastUpdated;
  final bool isStale;
}

class CacheHealthController extends Notifier<CacheHealth> {
  @override
  CacheHealth build() => const CacheHealth();
  void fresh() => state = const CacheHealth();
  void stale(DateTime updated) => state = CacheHealth(
    lastUpdated: updated.toUtc(), isStale: true);
}

final cacheHealthProvider = NotifierProvider<CacheHealthController, CacheHealth>(
  CacheHealthController.new,
);
