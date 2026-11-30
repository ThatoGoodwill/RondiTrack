import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/failure.dart';
import '../../home/domain/models.dart';
import '../domain/sast_day.dart';
import 'contribution_list_providers.dart';

class ContributionsScreen extends ConsumerStatefulWidget {
  const ContributionsScreen({required this.stokvelId, super.key});
  final String stokvelId;

  @override
  ConsumerState<ContributionsScreen> createState() =>
      _ContributionsScreenState();
}

class _ContributionsScreenState extends ConsumerState<ContributionsScreen> {
  final _scroll = ScrollController();
  final _member = TextEditingController();
  final _cycle = TextEditingController();
  final _rows = <ContributionEntry>[];
  String? _next;
  DateTime? _day;
  bool _first = true;
  bool _loading = false;
  bool _ended = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeMore);
    unawaited(Future<void>.microtask(_load));
  }

  @override
  void dispose() {
    _scroll.dispose();
    _member.dispose();
    _cycle.dispose();
    super.dispose();
  }

  void _maybeMore() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 240 &&
        !_loading && !_ended) unawaited(_load());
  }

  void _reset() {
    ++_generation;
    setState(() {
      _next = null;
      _ended = false;
      _first = true;
      _loading = false;
      _error = null;
    });
    unawaited(_load(reset: true));
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    final generation = _generation;
    setState(() { _loading = true; _error = null; });
    final bounds = _day == null ? null :
        sastDayBounds(_day!.year, _day!.month, _day!.day);
    try {
      final result = await ref.read(contributionPageProvider((
        stokvelId: widget.stokvelId,
        cycleId: _cycle.text.trim().isEmpty ? null : _cycle.text.trim(),
        memberId: _member.text.trim().isEmpty ? null : _member.text.trim(),
        fromUtc: bounds?.startUtc,
        toUtc: bounds?.endUtc,
        pageToken: reset ? null : _next,
      )).future);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) _rows.clear();
        _rows.addAll(result.rows);
        _next = result.nextPageToken;
        _ended = _next == null;
        _first = false;
      });
    } on Object catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = error is Failure ? error.message : 'Could not load contributions.';
          _first = false;
        });
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Contributions')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8,
        runSpacing: 8, children: [
          SizedBox(width: 150, child: TextField(controller: _cycle,
            decoration: const InputDecoration(labelText: 'Cycle ID'))),
          SizedBox(width: 150, child: TextField(controller: _member,
            decoration: const InputDecoration(labelText: 'Member ID'))),
          OutlinedButton(onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(context: context,
              initialDate: _day ?? now, firstDate: DateTime(2020),
              lastDate: DateTime(2035));
            if (picked != null) setState(() => _day = picked);
          }, child: Text(_day == null ? 'Select SA day' :
            dateOnlySast(DateTime.utc(_day!.year, _day!.month, _day!.day)))),
          FilledButton(onPressed: _reset, child: const Text('Apply filters')),
          TextButton(onPressed: () {
            _cycle.clear(); _member.clear(); _day = null; _reset();
          }, child: const Text('Clear filters')),
        ])),
      Expanded(child: RefreshIndicator(onRefresh: () async => _reset(),
        child: _first && _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(controller: _scroll,
              itemCount: _rows.length + 1,
              itemBuilder: (context, index) {
                if (index < _rows.length) {
                  final row = _rows[index];
                  return ListTile(title: Text(row.amountCents.formatZa()),
                    subtitle: Text(dateOnlySast(row.recordedAtUtc)));
                }
                if (_error != null) return ListTile(
                  title: Text(_error!),
                  trailing: TextButton(onPressed: _load,
                    child: const Text('Try again')));
                if (_loading) return const ListTile(
                  title: Center(child: CircularProgressIndicator()));
                if (_rows.isEmpty) return const ListTile(
                  title: Text('No contributions for these filters.'));
                return ListTile(title: Text(_ended ?
                  'End of contributions' : 'Scroll to load more'));
              }))),
    ]),
  );
}
