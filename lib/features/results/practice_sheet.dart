import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/api_exception.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/environment.dart';
import 'package:homeschooling/state/plan_providers.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

/// Asks which day, adds the activities to the plan as practice, and says what happened (what was added and why
/// anything was left out). A child practises today only; a parent can pick a day in the coming week.
Future<void> openPracticeSheet(
  BuildContext context, {
  required ResultsScope scope,
  required Map<String, String> titles,
}) async {
  final PracticeResult? result = await showModalBottomSheet<PracticeResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext ctx) => PracticeSheet(scope: scope, titles: titles),
  );
  if (result == null || !context.mounted) return;
  final List<String> notes = <String>[
    for (final PracticeSkip s in result.skipped) '${titles[s.activityId] ?? ''}: ${Str.practiceSkipReason(s.reason)}',
  ];
  final String message = result.items.isEmpty
      ? '${Str.practiceNothingToAdd} ${notes.join('; ')}'.trim()
      : '${Str.practiceAdded(result.items.length)}${notes.isEmpty ? '' : ' (${notes.join('; ')})'}';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class PracticeSheet extends ConsumerStatefulWidget {
  const PracticeSheet({super.key, required this.scope, required this.titles});

  final ResultsScope scope;

  /// Activity id to title, in the order they were chosen.
  final Map<String, String> titles;

  @override
  ConsumerState<PracticeSheet> createState() => _PracticeSheetState();
}

class _PracticeSheetState extends ConsumerState<PracticeSheet> {
  late DateTime _day;
  bool _busy = false;
  String? _error;

  bool get _isChild => widget.scope.auth == AuthKind.child;

  @override
  void initState() {
    super.initState();
    final DateTime today = dateOnly(DateTime.now());
    // An activity finished today cannot be queued for today again, so a grown-up starts from tomorrow.
    _day = _isChild ? today : addDays(today, 1);
  }

  Future<void> _add() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final PracticeResult result = await addPractice(
        ref.read(environmentProvider),
        widget.scope.childId,
        widget.titles.keys.toList(),
        date: _isChild ? null : _day,
        auth: widget.scope.auth,
      );
      if (result.items.isNotEmpty) {
        ref.invalidate(practiceSuggestionsProvider(widget.scope));
        await ref.read(todayProvider.notifier).load(widget.scope.childId, auth: widget.scope.auth);
      }
      if (mounted) Navigator.of(context).pop(result);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime today = dateOnly(DateTime.now());
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(Str.practiceTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            for (final String title in widget.titles.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: <Widget>[
                  const Icon(Icons.replay_rounded, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title)),
                ]),
              ),
            if (!_isChild) ...<Widget>[
              const SizedBox(height: 16),
              Text(Str.practiceWhen, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (int i = 0; i < 7; i++)
                    ChoiceChip(
                      label: Text(friendlyDate(addDays(today, i), today)),
                      selected: isSameDay(_day, addDays(today, i)),
                      onSelected: (bool _) => setState(() => _day = addDays(today, i)),
                    ),
                ],
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey<String>('practice-add'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: _busy ? null : _add,
                child: Text(_busy ? Str.loading : Str.practiceAddCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
