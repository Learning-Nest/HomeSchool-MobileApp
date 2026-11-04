import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/results/results_widgets.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';

/// One finished try, exercise by exercise: what the child answered, whether it was right, the right answer, and
/// the grown-up's grading where there was any. The right answers only ever come to a parent.
class AttemptDetailScreen extends ConsumerWidget {
  const AttemptDetailScreen({super.key, required this.scope, required this.sessionId});

  final ResultsScope scope;
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AttemptDetailQuery query = AttemptDetailQuery(scope, sessionId);
    final AsyncValue<AttemptDetail> async = ref.watch(attemptDetailProvider(query));
    return Scaffold(
      appBar: AppBar(title: const Text(Str.resultsAttemptTitle)),
      body: async.when(
        loading: () => const LoadingView(),
        error: (Object e, StackTrace st) => ErrorView(
          message: errorTextFromAny(e),
          onRetry: () => ref.invalidate(attemptDetailProvider(query)),
        ),
        data: (AttemptDetail d) => ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text(d.activity.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                ScoreBadge(score: d.shownScore),
                if (d.reviewedScore != null && d.score != null)
                  Text('${Str.resultsAutoScore}: ${Str.scorePercent(d.score!)}', style: Theme.of(context).textTheme.bodySmall),
                if (d.reviewedScore != null)
                  Text(Str.resultsReviewedScore, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 12),
            for (final ExerciseResult e in d.exercises) _ExerciseCard(exercise: e),
          ],
        ),
      ),
    );
  }
}

String _show(Object? value) {
  if (value == null) return '—';
  if (value is List) {
    if (value.isNotEmpty && value.every((Object? e) => e is List)) {
      return value.map((Object? e) => (e! as List<Object?>).map(_show).join(' → ')).join('; ');
    }
    return value.map(_show).join(', ');
  }
  return value.toString();
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise});

  final ExerciseResult exercise;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool? correct = exercise.correct;
    return Card(
      key: ValueKey<String>('exercise-${exercise.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (exercise.prompt != null) Text(exercise.prompt!, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(child: Text('${Str.resultsChildAnswer}: ${_show(exercise.answer)}')),
                if (correct != null)
                  Chip(
                    label: Text(correct ? Str.resultsRight : Str.resultsWrong),
                    backgroundColor: correct ? theme.colorScheme.primaryContainer : theme.colorScheme.errorContainer,
                  ),
              ],
            ),
            if (correct == false && exercise.correctAnswer != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${Str.resultsCorrectAnswer}: ${_show(exercise.correctAnswer)}'),
              ),
            if (exercise.feedback != null)
              Padding(padding: const EdgeInsets.only(top: 6), child: Text(exercise.feedback!)),
            if (exercise.needsReview)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(Str.resultsGradeThis, style: TextStyle(color: theme.colorScheme.tertiary)),
              ),
            if (exercise.rating != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_ratingText(exercise.rating!)),
              ),
          ],
        ),
      ),
    );
  }

  String _ratingText(String rating) {
    switch (rating) {
      case 'independent':
        return Str.ratingIndependent;
      case 'with_help':
        return Str.ratingWithHelp;
      default:
        return Str.ratingTrying;
    }
  }
}
