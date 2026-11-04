import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/features/common/child_themed.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/results/attempt_detail_screen.dart';
import 'package:homeschooling/features/results/practice_sheet.dart';
import 'package:homeschooling/features/results/results_widgets.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

/// Every try of one activity, newest first, with the first, latest and best score on top. This is where a child or
/// parent sees whether practising helped, and where an activity can go back into the plan.
class ActivityAttemptsScreen extends ConsumerWidget {
  const ActivityAttemptsScreen({
    super.key,
    required this.scope,
    required this.activityId,
    required this.title,
    this.kid = false,
  });

  final ResultsScope scope;
  final String activityId;
  final String title;
  final bool kid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AttemptsQuery query = AttemptsQuery(scope, activityId);
    final AsyncValue<ActivityAttempts> async = ref.watch(activityAttemptsProvider(query));
    final Widget scaffold = Scaffold(
      appBar: AppBar(title: Text(title)),
      body: async.when(
        loading: () => const LoadingView(),
        error: (Object e, StackTrace st) => ErrorView(
          message: errorTextFromAny(e),
          onRetry: () => ref.invalidate(activityAttemptsProvider(query)),
        ),
        data: (ActivityAttempts data) => ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _Scores(data: data, kid: kid),
            const SizedBox(height: 12),
            Text(Str.resultsAttemptsTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final Attempt a in data.attempts) _AttemptTile(scope: scope, attempt: a, kid: kid, title: title),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey<String>('practise-again'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () => openPracticeSheet(
                context,
                scope: scope,
                titles: <String, String>{activityId: title},
              ),
              icon: const Icon(Icons.replay_rounded),
              label: const Text(Str.practiceAgain),
            ),
          ],
        ),
      ),
    );
    return kid ? ChildThemed(child: scaffold) : scaffold;
  }
}

class _Scores extends StatelessWidget {
  const _Scores({required this.data, required this.kid});

  final ActivityAttempts data;
  final bool kid;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, double? score) => Expanded(
          child: Column(
            children: <Widget>[
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              kid ? StarRow(stars: starsFor(score)) : ScoreBadge(score: score),
            ],
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            cell(Str.resultsFirst, data.firstScore),
            cell(Str.resultsLatest, data.latestScore),
            cell(Str.resultsBest, data.bestScore),
          ],
        ),
      ),
    );
  }
}

class _AttemptTile extends StatelessWidget {
  const _AttemptTile({required this.scope, required this.attempt, required this.kid, required this.title});

  final ResultsScope scope;
  final Attempt attempt;
  final bool kid;
  final String title;

  @override
  Widget build(BuildContext context) {
    final DateTime day = dateOnly(attempt.submittedAt.toLocal());
    final List<String> details = <String>[
      Str.minutesLabel((attempt.durationSec / 60).ceil()),
      if (!kid && attempt.hintsUsed > 0) '${attempt.hintsUsed} hint${attempt.hintsUsed == 1 ? '' : 's'}',
      if (!kid && attempt.parentAssist) 'with a grown-up',
      if (!kid && attempt.needsReview.isNotEmpty) Str.resultsWaitingReview,
    ];
    return Card(
      child: ListTile(
        key: ValueKey<String>('attempt-${attempt.sessionId}'),
        title: Text(friendlyDate(day, dateOnly(DateTime.now()))),
        subtitle: Text(details.join(' · ')),
        trailing: kid ? StarRow(stars: starsFor(attempt.shownScore)) : ScoreBadge(score: attempt.shownScore),
        onTap: kid
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => AttemptDetailScreen(scope: scope, sessionId: attempt.sessionId),
                  ),
                ),
      ),
    );
  }
}
