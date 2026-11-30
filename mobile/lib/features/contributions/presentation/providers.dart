import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/data/database_provider.dart';
import '../../../core/network/client.dart';
import '../data/contribution_outbox.dart';

final contributionOutboxProvider = Provider<ContributionOutbox>((ref) =>
  ContributionOutbox(ref.watch(appDatabaseProvider), ref.watch(dioProvider)));

import '../data/contribution_repository.dart';

final apiContributionRepositoryProvider = Provider<ApiContributionRepository>(
  (ref) => ApiContributionRepository(ref.watch(dioProvider)),
);
