import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/client.dart';
import '../data/profile_repository.dart';

final memberProfileProvider = FutureProvider.autoDispose<MemberProfile>(
  (ref) => ProfileRepository(ref.watch(dioProvider)).load(),
);
