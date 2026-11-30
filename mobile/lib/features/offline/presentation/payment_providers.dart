import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../home/presentation/providers.dart';
import '../data/payment_outbox.dart';
import '../domain/payment_outcome.dart';

Future<PaymentResult> submitPayment(WidgetRef ref, {
  required String stokvelId,
  required String cycleId,
  required Cents amount,
}) async {
  final owner = ref.read(currentUserIdProvider);
  if (owner == null) {
    throw StateError('Sign in again to record a contribution.');
  }
  final outbox = ref.read(paymentOutboxProvider);
  final payment = await outbox.enqueue(
    userId: owner, stokvelId: stokvelId,
    cycleId: cycleId, amountCents: amount.value);
  final result = await outbox.send(payment);
  if (result.outcome == PaymentOutcome.paid) {
    ref.invalidate(memberHomeProvider);
    // Refresh separate member-scoped providers after confirmation.
    // ignore: cascade_invocations
    ref.invalidate(stokvelDetailsProvider(stokvelId));
  }
  return result;
}

final pendingPaymentCountProvider =
    FutureProvider.autoDispose.family<int, String>((ref, stokvelId) async {
  final owner = ref.watch(currentUserIdProvider);
  if (owner == null) return 0;
  final all = await ref.watch(paymentOutboxProvider).db.pendingFor(owner);
  return all.where((item) => item.stokvelId == stokvelId).length;
});

Future<List<PaymentResult>> retryPendingPayments(WidgetRef ref,
    String stokvelId) async {
  final owner = ref.read(currentUserIdProvider);
  if (owner == null) return const <PaymentResult>[];
  final outcome = await ref.read(paymentOutboxProvider).retryPending(owner);
  ref
    ..invalidate(pendingPaymentCountProvider(stokvelId))
    ..invalidate(stokvelDetailsProvider(stokvelId))
    ..invalidate(memberHomeProvider);
  return outcome;
}
