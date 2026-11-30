import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/layout/breakpoints.dart';
import 'stokvel_list_screen.dart';
import '../../../core/routing/routes.dart';
import '../../../core/widgets/failure_message.dart';
import '../../home/presentation/providers.dart';
import '../domain/actions.dart';
import '../domain/statuses.dart';
import '../../offline/presentation/pay_contribution_dialog.dart';
import '../../offline/presentation/payment_providers.dart';
import '../../offline/domain/payment_outcome.dart';
import 'create_cycle_dialog.dart';

class StokvelScreen extends StatelessWidget {
  const StokvelScreen({required this.initialId, super.key});
  final String initialId;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Stokvel detail')),
    body: LayoutBuilder(builder: (context, constraints) =>
      windowClass(constraints.maxWidth) == WindowClass.expanded
        ? Row(children: [
            SizedBox(width: 300, child: StokvelSelectionList(selectedId: initialId)),
            const VerticalDivider(width: 1),
            Expanded(child: StokvelDetailsBody(stokvelId: initialId)),
          ])
        : StokvelDetailsBody(stokvelId: initialId)));
}

class StokvelDetailsBody extends ConsumerWidget {
  const StokvelDetailsBody({required this.stokvelId, super.key});
  final String stokvelId;
  @override Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(stokvelDetailsProvider(stokvelId));
    final pending = ref.watch(pendingPaymentCountProvider(stokvelId)).value ?? 0;
    return details.when(
      loading: () => const Center(child: CircularProgressIndicator(key: Key('detail-loading'))),
      error: (e, _) => FailureMessage(error: e,
        retry: () => ref.invalidate(stokvelDetailsProvider(stokvelId))),
      data: (detail) {
        final entry = detail.home;
        final cycle = entry.currentCycle;
        final actions = permittedActions((entry.membership.role,
          cycle?.status ?? CycleStatus.unknown,
          detail.contributions.isEmpty ? ContributionStatus.notRecorded : ContributionStatus.recorded));
        return ListView(children: [
          ListTile(title: Text(entry.name),
            subtitle: Text('${entry.membership.role.label} · ${cycle?.status.label ?? 'No cycle'}')),
          if (cycle == null && (entry.membership.role == StokvelRole.admin ||
              entry.membership.role == StokvelRole.treasurer))
            ListTile(title: const Text('Open contribution cycle'),
              trailing: const Icon(Icons.add_circle_outline),
              onTap: () => showDialog<void>(context: context,
                builder: (_) => CreateCycleDialog(stokvelId: stokvelId))),
          ListTile(title: const Text('Paid this cycle'), subtitle: Text(cycle?.paidCents.formatZa() ?? '—')),
          ListTile(title: const Text('Still owed'), subtitle: Text(cycle?.owedCents.formatZa() ?? '—')),
          if (pending > 0) ListTile(
            title: Text('$pending pending contribution(s)'),
            subtitle: const Text('Not yet paid. Try again with the same payment key.'),
            trailing: const Icon(Icons.refresh),
            onTap: () async {
              final results = await retryPendingPayments(ref, stokvelId);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(results.any((result) =>
                  result.outcome == PaymentOutcome.paid)
                    ? 'Payment confirmed by the server.'
                    : 'Still pending. Try again when online.')));
            }),
          ListTile(title: const Text('All contributions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/stokvels/$stokvelId/contributions')),
          for (final item in detail.contributions)
            ListTile(title: const Text('Contribution'), subtitle: Text(item.amountCents.formatZa())),
          if (cycle != null) ListTile(
            title: const Text('View cycle'), trailing: const Icon(Icons.chevron_right),
            onTap: () => CycleDestination(stokvelId, cycle.id).go(context)),
          for (final action in actions)
            ListTile(onTap: action == StokvelAction.pay && cycle != null
              ? () => showDialog<void>(context: context, builder: (_) =>
                  PayContributionDialog(stokvelId: stokvelId, cycleId: cycle.id))
              : null,
              title: Text(switch (action) {
              StokvelAction.pay => 'Record contribution',
              StokvelAction.uploadProof => 'Upload proof (Week 11)',
              StokvelAction.confirmContribution => 'Confirm contributions (Week 11)',
              StokvelAction.closeCycle => 'Close cycle (Week 11)',
              StokvelAction.recordPayout => 'Record payout (Week 11)',
            })),
        ]);
      });
  }
}
