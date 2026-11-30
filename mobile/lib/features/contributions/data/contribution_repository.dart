import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../../../core/network/data/concurrency.dart';
import '../../../core/network/data/wire_models.dart';
import '../../../core/network/failure_mapper.dart';
import '../../home/data/api_home_repository.dart';
import '../domain/contribution_page.dart';

class ApiContributionRepository {
  const ApiContributionRepository(this.dio);
  final Dio dio;

  Future<ContributionPage> page(String stokvelId, {
    ContributionFilters filters = const ContributionFilters(),
    String? pageToken,
  }) async {
    try {
      final params = <String, dynamic>{'pageSize': 20};
      if (pageToken != null) params['pageToken'] = pageToken;
      if (filters.cycleId != null) params['cycleId'] = filters.cycleId;
      if (filters.memberId != null) params['member'] = filters.memberId;
      if (filters.fromUtc != null) params['from'] = filters.fromUtc!.toIso8601String();
      if (filters.toUtc != null) params['to'] = filters.toUtc!.toIso8601String();
      // The API does not expose a contribution status field or status query filter.
      final response = await dio.get<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(stokvelId)}/contributions',
        queryParameters: params);
      final wire = ContributionPageWire.fromJson(
        Map<String, dynamic>.from(response.data as Map));
      return ContributionPage(
        wire.items.map(mapContributionWire).toList(growable: false),
        nextCursor(wire.nextPageToken));
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }
}

final apiContributionRepositoryProvider = Provider<ApiContributionRepository>(
  (ref) => ApiContributionRepository(ref.watch(dioProvider)),
);
