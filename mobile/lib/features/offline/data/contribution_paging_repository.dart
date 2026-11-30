import 'package:dio/dio.dart';
import '../../../core/network/data/concurrency.dart';
import '../../../core/network/data/wire_models.dart';
import '../../../core/network/failure_mapper.dart';
import '../../home/data/api_home_repository.dart';
import '../domain/contribution_page.dart';

class ContributionPagingRepository {
  const ContributionPagingRepository(this.dio);
  final Dio dio;

  Future<ContributionPage> load({
    required String stokvelId,
    String? cycleId,
    String? memberId,
    DateTime? fromUtc,
    DateTime? toUtc,
    String? pageToken,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        '/api/v1/stokvels/${Uri.encodeComponent(stokvelId)}/contributions',
        queryParameters: {
          'pageSize': 20,
          'sort': 'RecordedAt_desc',
          if (cycleId != null && cycleId.isNotEmpty) 'cycleId': cycleId,
          if (memberId != null && memberId.isNotEmpty) 'member': memberId,
          if (fromUtc != null) 'from': fromUtc.toIso8601String(),
          if (toUtc != null) 'to': toUtc.toIso8601String(),
          if (pageToken != null) 'pageToken': pageToken,
        },
      );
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
