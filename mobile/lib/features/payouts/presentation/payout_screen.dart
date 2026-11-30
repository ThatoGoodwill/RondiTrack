import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/rondi_theme.dart';
import '../../home/presentation/providers.dart';
import '../../../core/widgets/failure_message.dart';
import '../data/payout_write_repository.dart';
import '../../../core/network/failure.dart';
import '../../home/presentation/view_state.dart';
import '../../stokvel/domain/statuses.dart';
import '../domain/payout_models.dart';
import 'providers.dart';

class PayoutScreen extends ConsumerWidget {
  const PayoutScreen({required this.stokvelId, required this.cycleId, super.key});
  final String stokvelId;
  final String cycleId;
  @override Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(stokvelDetailsProvider(stokvelId));
    final payout = ref.watch(payoutOrderProvider((stokvelId, cycleId)));
    return Scaffold(appBar: AppBar(title: const Text('Rotation and payouts'),
      leading: BackButton(onPressed: () => CycleDestination(stokvelId, cycleId).go(context))),
      body: details.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => FailureMessage(error: e,
          retry: () => ref.invalidate(stokvelDetailsProvider(stokvelId))),
        data: (detail) {
          if (detail.home.currentCycle?.id != cycleId) return const Center(child: Text('Not found'));
          return switch (payoutViewState(payout)) {
            ViewLoading() => const Center(child: CircularProgressIndicator()),
            ViewEmpty() => const Center(child: Text('No payout order has been set for this cycle yet.')),
            ViewFailure() => FailureMessage(error: payout.error ?? const UnexpectedFailure(),
              retry: () => ref.invalidate(payoutOrderProvider((stokvelId, cycleId)))),
            ViewData(:final value) => ListView(children: [
              for (final e in value.entries) _PayoutTile(entry: e,
                isNext: value.nextMemberId == e.memberId),
              if ((detail.home.membership.role == StokvelRole.treasurer ||
                    detail.home.membership.role == StokvelRole.admin) &&
                  value.nextMemberId != null)
                ListTile(title: const Text('Record next payout'),
                  leading: const Icon(Icons.payments_outlined),
                  subtitle: const Text('API chooses the recipient and amount'),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Record the next payout?'),
                        content: const Text('The API will choose the next '
                          'eligible member. This action records real money.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dialog, false),
                            child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(dialog, true),
                            child: const Text('Confirm payout')),
                        ],
                      ),
                    );
                    if (confirm != true || !context.mounted) return;
                    try {
                      await ref.read(payoutWriteRepositoryProvider).processNext(
                        stokvelId, cycleId);
                      ref.invalidate(payoutOrderProvider((stokvelId, cycleId)));
                      // Refresh both the cycle detail and overall member balances.
                      // ignore: cascade_invocations
                      ref.invalidate(stokvelDetailsProvider(stokvelId));
                      ref.invalidate(memberHomeProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Payout recorded by API.')));
                      }
                    } on Object catch (error) {
                      if (context.mounted) {
                        final failure = error is Failure ? error :
                          const UnexpectedFailure();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(failure.message)));
                      }
                    }
                  }),
            ]),
          };
        }));
  }
}

class _PayoutTile extends StatelessWidget {
  const _PayoutTile({required this.entry, required this.isNext});
  final PayoutOrderEntry entry;
  final bool isNext;
  @override Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<RondiStatusColors>()!;
    final color = switch (entry.status) {
      PayoutStatus.paid => tokens.payoutPaid,
      PayoutStatus.next => tokens.payoutNext,
      PayoutStatus.waiting => tokens.payoutWaiting,
      PayoutStatus.unknown => tokens.unknown,
    };
    return ListTile(isThreeLine: true,
      title: Text('${entry.position}. ${entry.memberName}'),
      subtitle: Wrap(spacing: 8, runSpacing: 4, children: [
        Text(entry.amountCents.formatZa()),
        Text(entry.status.label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        if (isNext) const Text('NEXT RECIPIENT', style: TextStyle(fontWeight: FontWeight.bold)),
      ]));
  }
}
