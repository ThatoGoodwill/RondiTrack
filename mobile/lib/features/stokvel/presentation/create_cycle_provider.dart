import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../home/presentation/providers.dart';
import '../data/create_cycle_api.dart';

Future<String> createCycle(WidgetRef ref, {
  required String stokvelId,
  required String label,
  required Cents target,
  String? endsOn,
}) async {
  final id = await ref.read(cycleCreatorProvider).create(
    stokvelId: stokvelId, label: label,
    targetCents: target.value, endsOn: endsOn);
  ref
    ..invalidate(memberHomeProvider)
    ..invalidate(stokvelDetailsProvider(stokvelId));
  return id;
}
