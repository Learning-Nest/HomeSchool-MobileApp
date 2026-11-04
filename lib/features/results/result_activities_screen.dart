import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/features/common/child_themed.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/common/subject_emoji.dart';
import 'package:homeschooling/features/results/activity_attempts_screen.dart';
import 'package:homeschooling/features/results/practice_sheet.dart';
import 'package:homeschooling/features/results/results_widgets.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

/// The activities behind one row of the results (a subject, a week, a subject in a week, a month or a lesson), each
/// with its best score. Tick some and practise them again.
class ResultActivitiesScreen extends ConsumerStatefulWidget {
  const ResultActivitiesScreen({super.key, required this.title, required this.query, this.subtitle, this.kid = false});

  final String title;
  final String? subtitle;
  final ActivitiesQuery query;

  /// The child's own, simpler view: stars, no review details.
  final bool kid;

  @override
  ConsumerState<ResultActivitiesScreen> createState() => _ResultActivitiesScreenState();
}

class _ResultActivitiesScreenState extends ConsumerState<ResultActivitiesScreen> {
  final Set<String> _selected = <String>{};
  List<ResultActivity> _rows = const <ResultActivity>[];

  Future<void> _practise() async {
    final Map<String, String> titles = <String, String>{
      for (final ResultActivity r in _rows)
        if (_selected.contains(r.activity.id)) r.activity.id: r.activity.title,
    };
    if (titles.isEmpty) return;
    await openPracticeSheet(context, scope: widget.query.scope, titles: titles);
    if (mounted) setState(_selected.clear);
  }

  void _selectNeedsWork() {
    setState(() {
      _selected
        ..clear()
        ..addAll(_rows.where((ResultActivity r) => r.needsAttention).map((ResultActivity r) => r.activity.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<ResultActivity>> async = ref.watch(resultsActivitiesProvider(widget.query));
    async.whenData((List<ResultActivity> rows) => _rows = rows);
    final Widget scaffold = Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: widget.subtitle == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(24),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(widget.subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ),
              ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('select-needs-work'),
            icon: const Icon(Icons.flag_outlined),
            tooltip: Str.practiceNeedsAttention,
            onPressed: _rows.any((ResultActivity r) => r.needsAttention) ? _selectNeedsWork : null,
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (Object e, StackTrace st) => ErrorView(
          message: errorTextFromAny(e),
          onRetry: () => ref.invalidate(resultsActivitiesProvider(widget.query)),
        ),
        data: (List<ResultActivity> rows) {
          if (rows.isEmpty) return const EmptyView(message: Str.resultsNoActivities);
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(resultsActivitiesProvider(widget.query).future),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: rows.length,
              itemBuilder: (BuildContext context, int i) => _ActivityRow(
                row: rows[i],
                kid: widget.kid,
                selected: _selected.contains(rows[i].activity.id),
                onSelected: (bool on) => setState(() {
                  if (on) {
                    _selected.add(rows[i].activity.id);
                  } else {
                    _selected.remove(rows[i].activity.id);
                  }
                }),
                onOpen: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => ActivityAttemptsScreen(
                      scope: widget.query.scope,
                      activityId: rows[i].activity.id,
                      title: rows[i].activity.title,
                      kid: widget.kid,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: _selected.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  key: const ValueKey<String>('practise-selected'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: _practise,
                  icon: const Icon(Icons.replay_rounded),
                  label: Text('${Str.practiceSelected} (${_selected.length})'),
                ),
              ),
            ),
    );
    return widget.kid ? ChildThemed(child: scaffold) : scaffold;
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.row,
    required this.kid,
    required this.selected,
    required this.onSelected,
    required this.onOpen,
  });

  final ResultActivity row;
  final bool kid;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final String when = friendlyDate(dateOnly(row.lastDoneAt.toLocal()), dateOnly(DateTime.now()));
    final List<String> details = <String>[
      Str.attemptsCount(row.attempts),
      when,
      if (!kid) statusText(row.status),
    ];
    return Card(
      child: ListTile(
        key: ValueKey<String>('result-activity-${row.activity.id}'),
        leading: Checkbox(
          value: selected,
          onChanged: (bool? v) => onSelected(v ?? false),
        ),
        title: Text('${subjectEmoji(row.activity.subjectCode)} ${row.activity.title}'),
        subtitle: Text(details.join(' · ')),
        trailing: kid ? StarRow(stars: starsFor(row.bestScore)) : ScoreBadge(score: row.bestScore),
        onTap: onOpen,
      ),
    );
  }
}
