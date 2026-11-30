import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../home/presentation/providers.dart';
import '../data/create_stokvel_api.dart';

Future<String> createStokvel(WidgetRef ref, {
  required String name,
  required Cents contributionAmount,
  required String frequency,
  required int maxMembers,
}) async {
  final id = await ref.read(stokvelCreatorProvider).create(
    name: name, contributionCents: contributionAmount.value,
    frequency: frequency, maxMembers: maxMembers);
  ref.invalidate(memberHomeProvider);
  return id;
}
