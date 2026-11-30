import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../data/contribution_paging_repository.dart';
import '../domain/contribution_page.dart';

final contributionPagingRepositoryProvider =
    Provider<ContributionPagingRepository>((ref) =>
      ContributionPagingRepository(ref.watch(dioProvider)));

typedef ContributionQuery = ({
  String stokvelId,
  String? cycleId,
  String? memberId,
  DateTime? fromUtc,
  DateTime? toUtc,
  String? pageToken
});

final contributionPageProvider =
    FutureProvider.autoDispose.family<ContributionPage, ContributionQuery>(
  (ref, query) => ref.watch(contributionPagingRepositoryProvider).load(
    stokvelId: query.stokvelId,
    cycleId: query.cycleId,
    memberId: query.memberId,
    fromUtc: query.fromUtc,
    toUtc: query.toUtc,
    pageToken: query.pageToken));
