import 'package:homeschooling/core/api_client.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/models/progress.dart';
import 'package:homeschooling/models/results.dart';

class PlanningRepository {
  PlanningRepository(this._api);

  final ApiClient _api;

  /// [anyDayInWeek] can be any date: the API snaps to Monday.
  Future<Plan> plan(String childId, DateTime anyDayInWeek, {AuthKind auth = AuthKind.parent}) async {
    final Object? data = await _api.get(
      '/v1/children/$childId/plan',
      query: <String, dynamic>{'week_start': formatApiDate(weekStartOf(anyDayInWeek))},
      auth: auth,
    );
    return parseObject(data, Plan.fromJson);
  }

  Future<List<PlanItem>> today(String childId, {AuthKind auth = AuthKind.parent}) async {
    final Object? data = await _api.get('/v1/children/$childId/today', auth: auth);
    return parseList(data, PlanItem.fromJson);
  }

  Future<PlanItem> addItem({required String childId, required String activityId, required DateTime date}) async {
    final Object? data = await _api.post(
      '/v1/children/$childId/plan/items',
      body: <String, dynamic>{'activity_id': activityId, 'scheduled_date': formatApiDate(date)},
    );
    return parseObject(data, PlanItem.fromJson);
  }

  /// Version-safe: sends the version that was read. A 409 `conflict` means the item changed elsewhere.
  Future<PlanItem> updateItem(PlanItem item, {DateTime? scheduledDate, String? status}) async {
    final Map<String, dynamic> body = <String, dynamic>{'version': item.version};
    if (scheduledDate != null) body['scheduled_date'] = formatApiDate(scheduledDate);
    if (status != null) body['status'] = status;
    final Object? data = await _api.patch('/v1/plan-items/${item.id}', body: body);
    return parseObject(data, PlanItem.fromJson);
  }

  Future<void> deleteItem(String itemId) async {
    await _api.delete('/v1/plan-items/$itemId');
  }

  Future<List<Recommendation>> recommendations(String childId, {int limit = 5, int? maxMinutes}) async {
    final Object? data = await _api.get(
      '/v1/children/$childId/recommendations',
      query: <String, dynamic>{'limit': limit, 'max_minutes': maxMinutes},
    );
    return parseList(data, Recommendation.fromJson);
  }

  /// Child or parent: asks LearnNest to release today's activities when the rules allow. Safe to call often; at most
  /// one set is released a day. `reason` says what happened and `progress` how far the child is through the last set.
  Future<DailyStatus> dailySync(String childId, {AuthKind auth = AuthKind.parent}) async {
    final Object? data = await _api.post('/v1/children/$childId/daily/sync', auth: auth);
    return parseObject(data, DailyStatus.fromJson);
  }

  Future<DailyStatus> dailyStatus(String childId, {AuthKind auth = AuthKind.parent}) async {
    final Object? data = await _api.get('/v1/children/$childId/daily/status', auth: auth);
    return parseObject(data, DailyStatus.fromJson);
  }

  /// Parent: pauses the daily release up to and including [until]; null resumes it.
  Future<DailyStatus> pauseDaily(String childId, DateTime? until) async {
    final Object? data = await _api.put(
      '/v1/children/$childId/daily/pause',
      body: <String, dynamic>{'paused_until': until == null ? null : formatApiDate(until)},
    );
    return parseObject(data, DailyStatus.fromJson);
  }

  /// Parent: releases one more set of activities now. Every call releases another, so it must not be retried.
  Future<DailyStatus> releaseMore(String childId) async {
    final Object? data = await _api.post('/v1/children/$childId/daily/release-more');
    return parseObject(data, DailyStatus.fromJson);
  }

  /// Puts finished (or related) activities back into the plan to practise. A child may add for today only.
  Future<PracticeResult> practice(
    String childId,
    List<String> activityIds, {
    DateTime? date,
    AuthKind auth = AuthKind.parent,
  }) async {
    final Object? data = await _api.post(
      '/v1/children/$childId/practice',
      body: <String, dynamic>{
        'activity_ids': activityIds,
        if (date != null) 'scheduled_date': formatApiDate(date),
      },
      auth: auth,
    );
    return parseObject(data, PracticeResult.fromJson);
  }

  Future<List<PracticeSuggestion>> practiceSuggestions(
    String childId, {
    int limit = 10,
    AuthKind auth = AuthKind.parent,
  }) async {
    final Object? data = await _api.get(
      '/v1/children/$childId/practice/suggestions',
      query: <String, dynamic>{'limit': limit},
      auth: auth,
    );
    return parseList(data, PracticeSuggestion.fromJson);
  }
}
