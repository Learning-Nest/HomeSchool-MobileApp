import 'package:homeschooling/models/activity.dart';
import 'package:homeschooling/models/json.dart';
import 'package:homeschooling/models/plan.dart';

/// How the results can be grouped (`group_by` of GET /children/{id}/results/summary).
enum ResultGroup { subject, subjectWeek, week, month, lesson, skill }

extension ResultGroupApi on ResultGroup {
  String get apiValue {
    switch (this) {
      case ResultGroup.subject:
        return 'subject';
      case ResultGroup.subjectWeek:
        return 'subject_week';
      case ResultGroup.week:
        return 'week';
      case ResultGroup.month:
        return 'month';
      case ResultGroup.lesson:
        return 'lesson';
      case ResultGroup.skill:
        return 'skill';
    }
  }
}

/// One row of the summary: a subject, a week, a subject in one week, a month, a lesson or a skill.
class ResultBucket {
  const ResultBucket({
    required this.key,
    required this.label,
    required this.activities,
    required this.attempts,
    required this.scoredActivities,
    required this.minutes,
    required this.hintsUsed,
    required this.waitingReview,
    required this.needsAttention,
    this.subjectCode,
    this.weekStart,
    this.month,
    this.bookCode,
    this.lessonPosition,
    this.skillCode,
    this.avgBestScore,
    this.avgLatestScore,
    this.independentPct,
    this.previousScore,
    this.trend,
  });

  final String key;
  final String label;
  final String? subjectCode;
  final DateTime? weekStart;
  final String? month;
  final String? bookCode;
  final int? lessonPosition;
  final String? skillCode;

  /// Different activities finished in this bucket.
  final int activities;
  final int attempts;
  final int scoredActivities;

  /// Mean of each activity's best score (0..1). Practising again raises it. Null when nothing was scored.
  final double? avgBestScore;
  final double? avgLatestScore;
  final int minutes;
  final int? independentPct;
  final int hintsUsed;
  final int waitingReview;

  /// Activities whose best score is under the pass mark.
  final int needsAttention;
  final double? previousScore;

  /// up | flat | down | null
  final String? trend;

  factory ResultBucket.fromJson(Map<String, dynamic> j) => ResultBucket(
        key: reqString(j, 'key'),
        label: optString(j, 'label') ?? reqString(j, 'key'),
        subjectCode: optString(j, 'subject_code'),
        weekStart: optDate(j, 'week_start'),
        month: optString(j, 'month'),
        bookCode: optString(j, 'book_code'),
        lessonPosition: optInt(j, 'lesson_position'),
        skillCode: optString(j, 'skill_code'),
        activities: optInt(j, 'activities') ?? 0,
        attempts: optInt(j, 'attempts') ?? 0,
        scoredActivities: optInt(j, 'scored_activities') ?? 0,
        avgBestScore: optDouble(j, 'avg_best_score'),
        avgLatestScore: optDouble(j, 'avg_latest_score'),
        minutes: optInt(j, 'minutes') ?? 0,
        independentPct: optInt(j, 'independent_pct'),
        hintsUsed: optInt(j, 'hints_used') ?? 0,
        waitingReview: optInt(j, 'waiting_review') ?? 0,
        needsAttention: optInt(j, 'needs_attention') ?? 0,
        previousScore: optDouble(j, 'previous_score'),
        trend: optString(j, 'trend'),
      );
}

class ResultSummary {
  const ResultSummary({
    required this.group,
    required this.rangeStart,
    required this.rangeEnd,
    required this.passScore,
    required this.strongScore,
    required this.buckets,
  });

  final String group;
  final DateTime rangeStart;
  final DateTime rangeEnd;
  final double passScore;
  final double strongScore;
  final List<ResultBucket> buckets;

  factory ResultSummary.fromJson(Map<String, dynamic> j) => ResultSummary(
        group: optString(j, 'group_by') ?? 'subject',
        rangeStart: reqDate(j, 'range_start'),
        rangeEnd: reqDate(j, 'range_end'),
        passScore: optDouble(j, 'pass_score') ?? 0.6,
        strongScore: optDouble(j, 'strong_score') ?? 0.85,
        buckets: mapList<ResultBucket>(j['buckets'], ResultBucket.fromJson),
      );
}

/// One activity with its best, latest and first score.
class ResultActivity {
  const ResultActivity({
    required this.activity,
    required this.attempts,
    required this.lastDoneAt,
    required this.status,
    required this.needsAttention,
    required this.waitingReview,
    required this.lastSessionId,
    this.firstScore,
    this.latestScore,
    this.bestScore,
    this.bookCode,
    this.lessonPosition,
  });

  final ActivitySummary activity;
  final int attempts;
  final double? firstScore;
  final double? latestScore;
  final double? bestScore;
  final DateTime lastDoneAt;

  /// passed | attempted | unscored | waiting_review
  final String status;
  final bool needsAttention;
  final int waitingReview;
  final String? bookCode;
  final int? lessonPosition;
  final String lastSessionId;

  bool get improved => firstScore != null && bestScore != null && bestScore! > firstScore!;

  factory ResultActivity.fromJson(Map<String, dynamic> j) => ResultActivity(
        activity: ActivitySummary.fromJson(asJsonMap(j['activity'], 'activity')),
        attempts: optInt(j, 'attempts') ?? 0,
        firstScore: optDouble(j, 'first_score'),
        latestScore: optDouble(j, 'latest_score'),
        bestScore: optDouble(j, 'best_score'),
        lastDoneAt: reqDateTime(j, 'last_done_at'),
        status: optString(j, 'status') ?? 'unscored',
        needsAttention: boolOr(j, 'needs_attention'),
        waitingReview: optInt(j, 'waiting_review') ?? 0,
        bookCode: optString(j, 'book_code'),
        lessonPosition: optInt(j, 'lesson_position'),
        lastSessionId: reqString(j, 'last_session_id'),
      );
}

class Attempt {
  const Attempt({
    required this.sessionId,
    required this.submittedAt,
    required this.durationSec,
    required this.hintsUsed,
    required this.parentAssist,
    required this.needsReview,
    this.score,
    this.reviewedScore,
  });

  final String sessionId;
  final DateTime submittedAt;

  /// Auto-scored part only.
  final double? score;

  /// Auto scores and the parent's ratings together, once the parent has rated checklist steps.
  final double? reviewedScore;
  final int durationSec;
  final int hintsUsed;
  final bool parentAssist;
  final List<String> needsReview;

  /// The score to show: the reviewed one when there is one.
  double? get shownScore => reviewedScore ?? score;

  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(
        sessionId: reqString(j, 'session_id'),
        submittedAt: reqDateTime(j, 'submitted_at'),
        score: optDouble(j, 'score'),
        reviewedScore: optDouble(j, 'reviewed_score'),
        durationSec: optInt(j, 'duration_sec') ?? 0,
        hintsUsed: optInt(j, 'hints_used') ?? 0,
        parentAssist: boolOr(j, 'parent_assist'),
        needsReview: stringList(j, 'needs_review'),
      );
}

class ActivityAttempts {
  const ActivityAttempts({
    required this.activity,
    required this.attempts,
    this.firstScore,
    this.latestScore,
    this.bestScore,
  });

  final ActivitySummary activity;
  final double? firstScore;
  final double? latestScore;
  final double? bestScore;

  /// Newest first.
  final List<Attempt> attempts;

  factory ActivityAttempts.fromJson(Map<String, dynamic> j) => ActivityAttempts(
        activity: ActivitySummary.fromJson(asJsonMap(j['activity'], 'activity')),
        firstScore: optDouble(j, 'first_score'),
        latestScore: optDouble(j, 'latest_score'),
        bestScore: optDouble(j, 'best_score'),
        attempts: mapList<Attempt>(j['attempts'], Attempt.fromJson),
      );
}

class ExerciseResult {
  const ExerciseResult({
    required this.id,
    required this.type,
    required this.scored,
    required this.skills,
    required this.needsReview,
    this.prompt,
    this.score,
    this.correct,
    this.answer,
    this.correctAnswer,
    this.feedback,
    this.rating,
  });

  final String id;
  final String type;
  final String? prompt;
  final bool scored;
  final double? score;
  final bool? correct;
  final Object? answer;

  /// Sent to a parent only.
  final Object? correctAnswer;
  final String? feedback;
  final List<String> skills;
  final bool needsReview;

  /// trying | with_help | independent
  final String? rating;

  factory ExerciseResult.fromJson(Map<String, dynamic> j) => ExerciseResult(
        id: reqString(j, 'id'),
        type: reqString(j, 'type'),
        prompt: optString(j, 'prompt'),
        scored: boolOr(j, 'scored'),
        score: optDouble(j, 'score'),
        correct: j['correct'] is bool ? j['correct'] as bool : null,
        answer: j['answer'],
        correctAnswer: j['correct_answer'],
        feedback: optString(j, 'feedback'),
        skills: stringList(j, 'skills'),
        needsReview: boolOr(j, 'needs_review'),
        rating: optString(j, 'rating'),
      );
}

class AttemptDetail {
  const AttemptDetail({
    required this.sessionId,
    required this.activity,
    required this.durationSec,
    required this.hintsUsed,
    required this.parentAssist,
    required this.exercises,
    this.submittedAt,
    this.score,
    this.reviewedScore,
  });

  final String sessionId;
  final ActivitySummary activity;
  final DateTime? submittedAt;
  final double? score;
  final double? reviewedScore;
  final int durationSec;
  final int hintsUsed;
  final bool parentAssist;
  final List<ExerciseResult> exercises;

  double? get shownScore => reviewedScore ?? score;

  factory AttemptDetail.fromJson(Map<String, dynamic> j) => AttemptDetail(
        sessionId: reqString(j, 'session_id'),
        activity: ActivitySummary.fromJson(asJsonMap(j['activity'], 'activity')),
        submittedAt: optDateTime(j, 'submitted_at'),
        score: optDouble(j, 'score'),
        reviewedScore: optDouble(j, 'reviewed_score'),
        durationSec: optInt(j, 'duration_sec') ?? 0,
        hintsUsed: optInt(j, 'hints_used') ?? 0,
        parentAssist: boolOr(j, 'parent_assist'),
        exercises: mapList<ExerciseResult>(j['exercises'], ExerciseResult.fromJson),
      );
}

/// Why an activity could not be added to the plan again: not_published | not_allowed | already_open | cooldown |
/// cap_reached | daily_limit.
class PracticeSkip {
  const PracticeSkip({required this.activityId, required this.reason});

  final String activityId;
  final String reason;

  factory PracticeSkip.fromJson(Map<String, dynamic> j) =>
      PracticeSkip(activityId: reqString(j, 'activity_id'), reason: optString(j, 'reason') ?? 'not_allowed');
}

class PracticeResult {
  const PracticeResult({required this.items, required this.skipped});

  final List<PlanItem> items;
  final List<PracticeSkip> skipped;

  factory PracticeResult.fromJson(Map<String, dynamic> j) => PracticeResult(
        items: mapList<PlanItem>(j['items'], PlanItem.fromJson),
        skipped: mapList<PracticeSkip>(j['skipped'], PracticeSkip.fromJson),
      );
}

class PracticeSuggestion {
  const PracticeSuggestion({required this.activity, required this.reason, required this.openInPlan, this.bestScore});

  final ActivitySummary activity;

  /// below_pass_mark | weak_skill | same_lesson
  final String reason;
  final double? bestScore;
  final bool openInPlan;

  factory PracticeSuggestion.fromJson(Map<String, dynamic> j) => PracticeSuggestion(
        activity: ActivitySummary.fromJson(asJsonMap(j['activity'], 'activity')),
        reason: optString(j, 'reason') ?? 'below_pass_mark',
        bestScore: optDouble(j, 'best_score'),
        openInPlan: boolOr(j, 'open_in_plan'),
      );
}
