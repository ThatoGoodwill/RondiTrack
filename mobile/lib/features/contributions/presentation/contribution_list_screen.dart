import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/dates/sa_days.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/failure.dart';
import '../data/contribution_repository.dart';
import '../domain/contribution_page.dart';
import '../../home/domain/models.dart';

class ContributionListScreen extends ConsumerStatefulWidget {
  const ContributionListScreen({required this.stokvelId, super.key});
  final String stokvelId;
  @override
  ConsumerState<ContributionListScreen> createState() =>
      _ContributionListScreenState();
}

class _ContributionListScreenState extends ConsumerState<ContributionListScreen> {
  List<ContributionEntry> rows = [];
  String? next;
  ContributionFilters filters = const ContributionFilters();
  Object? failure;
  bool loading = false;
  bool hasLoaded = false;
  int generation = 0;
  final cycle = TextEditingController();
  final member = TextEditingController();
  final day = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(Future<void>.microtask(() => load(reset: true)));
  }

  @override
  void dispose() {
    cycle.dispose(); member.dispose(); day.dispose(); super.dispose();
  }

  Future<void> load({bool reset = false}) async {
    if (loading && !reset) return;
    final requestId = ++generation;
    setState(() { loading = true; failure = null; });
    try {
      final page = await ref.read(apiContributionRepositoryProvider)
        .page(widget.stokvelId, filters: filters,
          pageToken: reset ? null : next);
      if (!mounted || requestId != generation) return;
      setState(() {
        rows = reset ? page.items : [...rows, ...page.items];
        next = page.nextPageToken;
        hasLoaded = true;
      });
    } on Object catch (error) {
      if (mounted && requestId == generation) setState(() => failure = error);
    } finally {
      if (mounted && requestId == generation) setState(() => loading = false);
    }
  }

  void apply() {
    final parts = day.text.trim().split('-');
    DateTime? start;
    DateTime? end;
    if (parts.length == 3) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final dayOfMonth = int.tryParse(parts[2]);
      if (year != null && month != null && dayOfMonth != null) {
        final bounds = southAfricanDay(year, month, dayOfMonth);
        start = bounds.startUtc; end = bounds.endUtc;
      }
    }
    setState(() => filters = ContributionFilters(
      cycleId: cycle.text.trim().isEmpty ? null : cycle.text.trim(),
      memberId: member.text.trim().isEmpty ? null : member.text.trim(),
      fromUtc: start, toUtc: end));
    unawaited(load(reset: true));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Contributions')),
    body: Column(children: [
      ExpansionTile(title: const Text('Filter contributions'),
        children: [
          TextField(controller: cycle,
            decoration: const InputDecoration(labelText: 'Cycle ID')),
          TextField(controller: member,
            decoration: const InputDecoration(labelText: 'Member ID')),
          TextField(controller: day,
            decoration: const InputDecoration(
              labelText: 'SA date (YYYY-MM-DD)')),
          const Text('All recorded contributions (no server status filter).'),
          Row(children: [
            TextButton(onPressed: apply, child: const Text('Apply filters')),
            TextButton(onPressed: () {
              cycle.clear(); member.clear(); day.clear(); apply();
            }, child: const Text('Clear filters')),
          ]),
        ]),
      Expanded(child: RefreshIndicator(
        onRefresh: () => load(reset: true),
        child: ListView(children: [
          if (loading && !hasLoaded) const ListTile(
            title: Text('Loading contributions…')),
          if (rows.isEmpty && hasLoaded && failure == null)
            ListTile(title: Text(filters.isActive
              ? 'Nothing matches these filters' : 'No contributions yet')),
          for (final entry in rows)
            ListTile(
              title: Text(entry.amountCents.formatZa()),
              subtitle: Text(entry.recordedAtUtc.toIso8601String())),
          if (failure case final error?)
            ListTile(title: Text(error is Failure
              ? error.message : 'Could not load contributions'),
              trailing: TextButton(onPressed: () => load(reset: rows.isEmpty),
                child: const Text('Try again'))),
          if (loading && hasLoaded) const ListTile(
            title: Text('Loading more…')),
          if (!loading && next != null) ListTile(
            title: const Text('Load more'),
            onTap: load),
          if (hasLoaded && next == null && rows.isNotEmpty)
            const ListTile(title: Text('End of contributions')),
        ]),
      )),
    ]),
  );
}
