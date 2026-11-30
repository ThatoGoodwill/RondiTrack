import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/data/database_provider.dart';
import '../../../core/network/client.dart';
import '../data/contribution_outbox.dart';
import '../data/contribution_repository.dart';

final contributionOutboxProvider = Provider<ContributionOutbox>((ref) =>
  ContributionOutbox(ref.watch(appDatabaseProvider), ref.watch(dioProvider)));

final apiContributionRepositoryProvider = Provider<ApiContributionRepository>(
  (ref) => ApiContributionRepository(ref.watch(dioProvider)),
);
