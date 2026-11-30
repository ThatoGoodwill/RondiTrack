import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/invite_repository.dart';

final invitePreviewProvider = FutureProvider.autoDispose.family<InvitePreview, String>(
  (ref, code) => ref.watch(inviteRepositoryProvider).preview(code));

Future<String> joinInvite(WidgetRef ref, String code) =>
    ref.read(inviteRepositoryProvider).join(code);
