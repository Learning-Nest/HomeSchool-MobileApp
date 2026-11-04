import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/features/common/chip_picker.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/common/subject_emoji.dart';
import 'package:homeschooling/features/results/result_activities_screen.dart';
import 'package:homeschooling/features/results/results_widgets.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

String _groupLabel(ResultGroup g) {
  switch (g) {
    case ResultGroup.subject:
      return Str.resultsBySubject;
    case ResultGroup.subjectWeek:
      return Str.resultsBySubjectWeek;
    case ResultGroup.week:
      return Str.resultsByWeek;
    case ResultGroup.month:
      return Str.resultsByMonth;
    case ResultGroup.lesson:
      return Str.resultsByLesson;
    case ResultGroup.skill:
      return Str.resultsBySkill;
  }
}

/// How a child did, grouped for reading (subject, subject + week, week, month, lesson, skill). Each row opens the
/// activities behind it, where they can be practised again. Used by the parent's Results tab and, with [kid], by the
/// child's own "My results" screen (stars instead of percentages, fewer groupings).
class ResultsView extends ConsumerStatefulWidget {
  const ResultsView({
    super.key,
    required this.childId,
    this.auth = AuthKind.parent,
    this.kid = false,
    this.groups = const <ResultGroup>[
      ResultGroup.subject,
      ResultGroup.subjectWeek,
      ResultGroup.week,
      ResultGroup.month,
      ResultGroup.lesson,
      ResultGroup.skill,
    ],
  });

  final String childId;
  final AuthKind auth;
  final bool kid;
  final List<ResultGroup> groups;

  @override
  ConsumerState<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends ConsumerState<ResultsView> {
  late ResultGroup _group = widget.groups.first;

  ResultsScope get _scope => ResultsScope(widget.childId, auth: widget.auth);

  ActivitiesQuery? _queryFor(ResultBucket b) {
    switch (_group) {
      case ResultGroup.subject:
        return ActivitiesQuery(_scope, subject: b.subjectCode ?? b.key);
      case ResultGroup.subjectWeek:
        return ActivitiesQuery(_scope, subject: b.subjectCode, weekStart: b.weekStart);
      case ResultGroup.week:
        return ActivitiesQuery(_scope, weekStart: b.weekStart);
      case ResultGroup.month:
        final (DateTime, DateTime)? r = monthRange(b.month);
        return r == null ? null : ActivitiesQuery(_scope, from: r.$1, to: r.$2);
      case ResultGroup.lesson:
        if (b.bookCode == null || b.lessonPosition == null) return null;
        return ActivitiesQuery(_scope, book: b.bookCode, lesson: b.lessonPosition);
      case ResultGroup.skill:
        return null;
    }
  }

  void _open(ResultBucket b, ResultSummary summary) {
    final ActivitiesQuery? q = _queryFor(b);
    if (q == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => ResultActivitiesScreen(
          title: bucketTitle(_group, b),
          subtitle: bucketSubtitle(_group, b),
          query: q,
          kid: widget.kid,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SummaryQuery query = SummaryQuery(_scope, _group);
    final AsyncValue<ResultSummary> async = ref.watch(resultsSummaryProvider(query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.groups.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(Str.resultsViewBy, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                SingleChoiceChips(
                  options: <ChipOption>[
                    for (final ResultGroup g in widget.groups) ChipOption(g.apiValue, _groupLabel(g)),
                  ],
                  selected: _group.apiValue,
                  // A chip cannot be un-selected: tapping the chosen one keeps it.
                  onChanged: (String? v) {
                    if (v == null) return;
                    setState(() => _group = widget.groups.firstWhere((ResultGroup g) => g.apiValue == v));
                  },
                ),
              ],
            ),
          ),
        Expanded(
          child: async.when(
            loading: () => const LoadingView(),
            error: (Object e, StackTrace st) => ErrorView(
              message: errorTextFromAny(e),
              onRetry: () => ref.invalidate(resultsSummaryProvider(query)),
            ),
            data: (ResultSummary s) {
              if (s.buckets.isEmpty) {
                return EmptyView(
                  message: widget.kid ? Str.resultsEmptyKid : Str.resultsEmpty,
                  icon: Icons.insights_outlined,
                );
              }
              return RefreshIndicator(
                onRefresh: () async => ref.refresh(resultsSummaryProvider(query).future),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: s.buckets.length + 1,
                  itemBuilder: (BuildContext context, int i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(Str.resultsLast8Weeks, style: Theme.of(context).textTheme.bodySmall),
                      );
                    }
                    final ResultBucket b = s.buckets[i - 1];
                    return _BucketCard(
                      key: ValueKey<String>('result-bucket-${b.key}'),
                      bucket: b,
                      group: _group,
                      kid: widget.kid,
                      pass: s.passScore,
                      strong: s.strongScore,
                      onTap: _queryFor(b) == null ? null : () => _open(b, s),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BucketCard extends StatelessWidget {
  const _BucketCard({
    super.key,
    required this.bucket,
    required this.group,
    required this.kid,
    required this.pass,
    required this.strong,
    required this.onTap,
  });

  final ResultBucket bucket;
  final ResultGroup group;
  final bool kid;
  final double pass;
  final double strong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ResultBucket b = bucket;
    final String? subtitle = bucketSubtitle(group, b);
    final bool showEmoji = group == ResultGroup.subject || group == ResultGroup.subjectWeek;
    final String title = bucketTitle(group, b);
    final List<String> facts = <String>[
      Str.activitiesCount(b.activities),
      if (!kid) Str.minutesLabel(b.minutes),
      if (!kid && b.needsAttention > 0) '${b.needsAttention} ${Str.resultsNeedsAttention.toLowerCase()}',
      if (!kid && b.waitingReview > 0) '${b.waitingReview} ${Str.resultsWaitingReview.toLowerCase()}',
    ];
    return Card(
      child: ListTile(
        onTap: onTap,
        isThreeLine: subtitle != null,
        title: Text(showEmoji ? '${subjectEmoji(b.subjectCode ?? b.key)} $title' : title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (subtitle != null) Text(subtitle),
            Text(facts.join(' · ')),
            if (!kid) TrendLabel(trend: b.trend),
          ],
        ),
        trailing: kid
            ? StarRow(stars: starsFor(b.avgBestScore, pass: pass, strong: strong))
            : ScoreBadge(score: b.avgBestScore, pass: pass, strong: strong),
      ),
    );
  }
}
