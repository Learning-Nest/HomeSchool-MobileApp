import 'package:flutter/material.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/strings.dart';

/// 0 stars when nothing was scored; otherwise 1 (below the pass mark), 2 (passed) or 3 (strong).
int starsFor(double? score, {double pass = 0.6, double strong = 0.85}) {
  if (score == null) return 0;
  if (score >= strong) return 3;
  if (score >= pass) return 2;
  return 1;
}

/// "72%" or the "Not scored" text.
String scoreText(double? score) => score == null ? Str.resultsNoScore : Str.scorePercent(score);

/// Title of a bucket row, by how the results are grouped.
String bucketTitle(ResultGroup group, ResultBucket b) {
  switch (group) {
    case ResultGroup.week:
      return b.weekStart == null ? b.label : Str.weekOf(weekRangeLabel(b.weekStart!));
    case ResultGroup.month:
      return _monthTitle(b.month) ?? b.label;
    case ResultGroup.subject:
    case ResultGroup.subjectWeek:
    case ResultGroup.lesson:
    case ResultGroup.skill:
      return b.key == 'other' ? Str.resultsOther : b.label;
  }
}

String? bucketSubtitle(ResultGroup group, ResultBucket b) {
  if (group == ResultGroup.subjectWeek && b.weekStart != null) return Str.weekOf(weekRangeLabel(b.weekStart!));
  if (group == ResultGroup.lesson && b.bookCode != null && b.lessonPosition != null) {
    return '${b.bookCode} · ${Str.lessonNumber(b.lessonPosition!)}';
  }
  return null;
}

String? _monthTitle(String? ym) {
  if (ym == null) return null;
  final List<String> p = ym.split('-');
  if (p.length != 2) return null;
  final int? y = int.tryParse(p[0]);
  final int? m = int.tryParse(p[1]);
  if (y == null || m == null || m < 1 || m > 12) return null;
  return '${Str.monthsShort[m - 1]} $y';
}

/// First and last day of a `YYYY-MM` month, for the activity list behind a month row.
(DateTime, DateTime)? monthRange(String? ym) {
  if (ym == null) return null;
  final List<String> p = ym.split('-');
  if (p.length != 2) return null;
  final int? y = int.tryParse(p[0]);
  final int? m = int.tryParse(p[1]);
  if (y == null || m == null || m < 1 || m > 12) return null;
  return (DateTime(y, m, 1), DateTime(y, m + 1, 0));
}

/// Percent score with a colour band. Never the only signal: the number is always written out.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.score, this.pass = 0.6, this.strong = 0.85});

  final double? score;
  final double pass;
  final double strong;

  @override
  Widget build(BuildContext context) {
    final ColorScheme c = Theme.of(context).colorScheme;
    final double? s = score;
    final Color bg = s == null
        ? c.surfaceContainerHighest
        : s >= strong
            ? c.primaryContainer
            : s >= pass
                ? c.secondaryContainer
                : c.errorContainer;
    final Color fg = s == null
        ? c.onSurfaceVariant
        : s >= strong
            ? c.onPrimaryContainer
            : s >= pass
                ? c.onSecondaryContainer
                : c.onErrorContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(scoreText(s), style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
    );
  }
}

/// Arrow plus words for up / flat / down; nothing when there is nothing to compare with.
class TrendLabel extends StatelessWidget {
  const TrendLabel({super.key, required this.trend});

  final String? trend;

  @override
  Widget build(BuildContext context) {
    final String t = Str.trendLabel(trend);
    if (t.isEmpty) return const SizedBox.shrink();
    final IconData icon = trend == 'up'
        ? Icons.trending_up
        : trend == 'down'
            ? Icons.trending_down
            : Icons.trending_flat;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[Icon(icon, size: 16), const SizedBox(width: 4), Text(t, style: Theme.of(context).textTheme.bodySmall)],
    );
  }
}

/// Three stars, filled by [stars] (0..3). Reads out as "2 stars".
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 22});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: Str.starsLabel(stars),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < 3; i++)
            Icon(i < stars ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: const Color(0xFFFFB300)),
        ],
      ),
    );
  }
}

/// Short text for an activity's status.
String statusText(String status) {
  switch (status) {
    case 'passed':
      return Str.resultsPassed;
    case 'attempted':
      return Str.resultsAttempted;
    case 'waiting_review':
      return Str.resultsWaitingReview;
    default:
      return Str.resultsUnscored;
  }
}
