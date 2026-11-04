import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/models/activity.dart';
import 'package:homeschooling/models/json.dart';

class PlanItem {
  const PlanItem({
    required this.id,
    required this.childId,
    required this.activity,
    required this.scheduledDate,
    required this.position,
    required this.status,
    required this.version,
    this.source = 'parent',
    this.releasedOn,
    this.bookCode,
    this.lessonPosition,
    this.lessonTitle,
    this.carryOver = false,
  });

  final String id;
  final String childId;
  final ActivitySummary activity;

  /// Calendar date in the family's time zone (date-only, local DateTime).
  final DateTime scheduledDate;
  final int position;

  /// planned | in_progress | completed | skipped
  final String status;
  final int version;

  /// parent (a parent planned it) | system (LearnNest released it) | revision (practice again).
  final String source;

  /// The day LearnNest released it (system items only).
  final DateTime? releasedOn;
  final String? bookCode;
  final int? lessonPosition;
  final String? lessonTitle;

  /// An open item from an earlier day that is still waiting in Today.
  final bool carryOver;

  bool get isPractice => source == 'revision';
  bool get isSystem => source == 'system';

  PlanItem copyWith({String? status, int? version}) => PlanItem(
        id: id,
        childId: childId,
        activity: activity,
        scheduledDate: scheduledDate,
        position: position,
        status: status ?? this.status,
        version: version ?? this.version,
        source: source,
        releasedOn: releasedOn,
        bookCode: bookCode,
        lessonPosition: lessonPosition,
        lessonTitle: lessonTitle,
        carryOver: carryOver,
      );

  bool get isCompleted => status == 'completed';
  bool get isSkipped => status == 'skipped';
  bool get isPlayable => status == 'planned' || status == 'in_progress';

  /// The server only removes planned or skipped items and refuses to change completed ones.
  bool get canDelete => status == 'planned' || status == 'skipped';
  bool get canEdit => !isCompleted;

  factory PlanItem.fromJson(Map<String, dynamic> j) => PlanItem(
        id: reqString(j, 'id'),
        childId: reqString(j, 'child_id'),
        activity: ActivitySummary.fromJson(asJsonMap(j['activity'], 'activity')),
        scheduledDate: reqDate(j, 'scheduled_date'),
        position: optInt(j, 'position') ?? 0,
        status: optString(j, 'status') ?? 'planned',
        version: optInt(j, 'version') ?? 1,
        source: optString(j, 'source') ?? 'parent',
        releasedOn: optDate(j, 'released_on'),
        bookCode: optString(j, 'book_code'),
        lessonPosition: optInt(j, 'lesson_position'),
        lessonTitle: optString(j, 'lesson_title'),
        carryOver: boolOr(j, 'carry_over'),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'child_id': childId,
        'activity': activity.toJson(),
        'scheduled_date': formatApiDate(scheduledDate),
        'position': position,
        'status': status,
        'version': version,
        'source': source,
        'released_on': releasedOn == null ? null : formatApiDate(releasedOn!),
        'book_code': bookCode,
        'lesson_position': lessonPosition,
        'lesson_title': lessonTitle,
        'carry_over': carryOver,
      };
}

class Plan {
  const Plan({required this.childId, required this.weekStart, required this.items});

  final String childId;
  final DateTime weekStart;
  final List<PlanItem> items;

  List<PlanItem> itemsOn(DateTime day) =>
      items.where((PlanItem i) => isSameDay(i.scheduledDate, day)).toList();

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
        childId: reqString(j, 'child_id'),
        weekStart: reqDate(j, 'week_start'),
        items: mapList<PlanItem>(j['items'], PlanItem.fromJson),
      );
}

/// How far a child is through the latest set LearnNest released, and what the next release needs.
class DailyProgress {
  const DailyProgress({
    required this.done,
    required this.total,
    required this.ratio,
    required this.threshold,
    required this.moreNeeded,
    required this.openItems,
    this.setReleasedOn,
  });

  final int done;
  final int total;
  final double ratio;

  /// Share of the set that must be finished before the next set (0..1).
  final double threshold;
  final int moreNeeded;
  final int openItems;
  final DateTime? setReleasedOn;

  bool get hasSet => total > 0;

  factory DailyProgress.fromJson(Map<String, dynamic> j) => DailyProgress(
        done: optInt(j, 'done') ?? 0,
        total: optInt(j, 'total') ?? 0,
        ratio: optDouble(j, 'ratio') ?? 0,
        threshold: optDouble(j, 'threshold') ?? 0.7,
        moreNeeded: optInt(j, 'more_needed') ?? 0,
        openItems: optInt(j, 'open_items') ?? 0,
        setReleasedOn: optDate(j, 'set_released_on'),
      );
}

/// Answer of POST /children/{id}/daily/sync and GET /children/{id}/daily/status.
class DailyStatus {
  const DailyStatus({
    required this.planMode,
    required this.progress,
    this.reason,
    this.pausedUntil,
    this.released = const <PlanItem>[],
  });

  /// parent | system
  final String planMode;

  /// released | already_released_today | below_threshold | too_many_open | no_content | paused | not_a_school_day |
  /// no_books | not_system_mode (null for a plain status read).
  final String? reason;
  final DateTime? pausedUntil;
  final DailyProgress progress;
  final List<PlanItem> released;

  bool get isSystem => planMode == 'system';

  factory DailyStatus.fromJson(Map<String, dynamic> j) => DailyStatus(
        planMode: optString(j, 'plan_mode') ?? 'parent',
        reason: optString(j, 'reason'),
        pausedUntil: optDate(j, 'paused_until'),
        progress: DailyProgress.fromJson(asJsonMap(j['progress'], 'progress')),
        released: mapList<PlanItem>(j['released'], PlanItem.fromJson),
      );
}
