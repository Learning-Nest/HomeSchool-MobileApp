import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/core/retry.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/environment.dart';

/// Whose results and with which token: a parent screen uses the parent token, the child's own screen the child token.
class ResultsScope {
  const ResultsScope(this.childId, {this.auth = AuthKind.parent});

  final String childId;
  final AuthKind auth;

  @override
  bool operator ==(Object other) => other is ResultsScope && other.childId == childId && other.auth == auth;

  @override
  int get hashCode => Object.hash(childId, auth);
}

class SummaryQuery {
  const SummaryQuery(this.scope, this.group, {this.subject});

  final ResultsScope scope;
  final ResultGroup group;
  final String? subject;

  @override
  bool operator ==(Object other) =>
      other is SummaryQuery && other.scope == scope && other.group == group && other.subject == subject;

  @override
  int get hashCode => Object.hash(scope, group, subject);
}

/// Buckets for one grouping. Default range (last 8 weeks) is chosen by the server.
final resultsSummaryProvider = FutureProvider.autoDispose.family<ResultSummary, SummaryQuery>((Ref ref, SummaryQuery q) {
  return ref.watch(environmentProvider).progressRepository.resultsSummary(
        q.scope.childId,
        q.group,
        subject: q.subject,
        auth: q.scope.auth,
      );
});

class ActivitiesQuery {
  const ActivitiesQuery(
    this.scope, {
    this.subject,
    this.weekStart,
    this.from,
    this.to,
    this.book,
    this.lesson,
    this.attention = false,
  });

  final ResultsScope scope;
  final String? subject;
  final DateTime? weekStart;
  final DateTime? from;
  final DateTime? to;
  final String? book;
  final int? lesson;
  final bool attention;

  @override
  bool operator ==(Object other) =>
      other is ActivitiesQuery &&
      other.scope == scope &&
      other.subject == subject &&
      other.weekStart == weekStart &&
      other.from == from &&
      other.to == to &&
      other.book == book &&
      other.lesson == lesson &&
      other.attention == attention;

  @override
  int get hashCode => Object.hash(scope, subject, weekStart, from, to, book, lesson, attention);
}

final resultsActivitiesProvider =
    FutureProvider.autoDispose.family<List<ResultActivity>, ActivitiesQuery>((Ref ref, ActivitiesQuery q) {
  return ref.watch(environmentProvider).progressRepository.resultsActivities(
        q.scope.childId,
        subject: q.subject,
        weekStart: q.weekStart,
        from: q.from,
        to: q.to,
        book: q.book,
        lesson: q.lesson,
        attention: q.attention,
        auth: q.scope.auth,
      );
});

class AttemptsQuery {
  const AttemptsQuery(this.scope, this.activityId);

  final ResultsScope scope;
  final String activityId;

  @override
  bool operator ==(Object other) => other is AttemptsQuery && other.scope == scope && other.activityId == activityId;

  @override
  int get hashCode => Object.hash(scope, activityId);
}

final activityAttemptsProvider =
    FutureProvider.autoDispose.family<ActivityAttempts, AttemptsQuery>((Ref ref, AttemptsQuery q) {
  return ref
      .watch(environmentProvider)
      .progressRepository
      .activityAttempts(q.scope.childId, q.activityId, auth: q.scope.auth);
});

class AttemptDetailQuery {
  const AttemptDetailQuery(this.scope, this.sessionId);

  final ResultsScope scope;
  final String sessionId;

  @override
  bool operator ==(Object other) =>
      other is AttemptDetailQuery && other.scope == scope && other.sessionId == sessionId;

  @override
  int get hashCode => Object.hash(scope, sessionId);
}

final attemptDetailProvider =
    FutureProvider.autoDispose.family<AttemptDetail, AttemptDetailQuery>((Ref ref, AttemptDetailQuery q) {
  return ref.watch(environmentProvider).progressRepository.attemptDetail(q.scope.childId, q.sessionId, auth: q.scope.auth);
});

/// What is worth practising for this child, most useful first.
final practiceSuggestionsProvider =
    FutureProvider.autoDispose.family<List<PracticeSuggestion>, ResultsScope>((Ref ref, ResultsScope s) {
  return ref.watch(environmentProvider).planningRepository.practiceSuggestions(s.childId, auth: s.auth);
});

/// The daily release for the child on screen: asked to release when the app opens, and remembered so the screen can
/// show "x of y done". A failed sync is not an error for the child: Today simply shows what is already planned.
class DailyState {
  const DailyState({this.childId, this.status});

  final String? childId;
  final DailyStatus? status;

  bool get isSystem => status?.isSystem ?? false;
}

class DailyNotifier extends Notifier<DailyState> {
  @override
  DailyState build() => const DailyState();

  Future<void> sync(String childId, {AuthKind auth = AuthKind.child}) async {
    try {
      // Safe to repeat: the server releases at most one set a day.
      final DailyStatus status =
          await retryOnce(() => ref.read(environmentProvider).planningRepository.dailySync(childId, auth: auth));
      state = DailyState(childId: childId, status: status);
    } catch (_) {
      // Offline or an older server: keep the last known status and let Today load as before.
    }
  }

  /// Parent: pause the daily release until [until] (inclusive), or resume with null. False when it failed.
  Future<bool> pause(String childId, DateTime? until) async {
    try {
      final DailyStatus status = await ref.read(environmentProvider).planningRepository.pauseDaily(childId, until);
      state = DailyState(childId: childId, status: status);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Parent: one more set of activities now. Returns the server's answer, or null when it could not be asked.
  /// Not retried: a repeat would release a second set.
  Future<DailyStatus?> releaseMore(String childId) async {
    try {
      final DailyStatus status = await ref.read(environmentProvider).planningRepository.releaseMore(childId);
      state = DailyState(childId: childId, status: status);
      return status;
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshStatus(String childId, {AuthKind auth = AuthKind.parent}) async {
    try {
      final DailyStatus status = await ref.read(environmentProvider).planningRepository.dailyStatus(childId, auth: auth);
      state = DailyState(childId: childId, status: status);
    } catch (_) {
      // Same: the status is a nicety, not something to block a screen on.
    }
  }
}

final NotifierProvider<DailyNotifier, DailyState> dailyProvider = NotifierProvider<DailyNotifier, DailyState>(
  DailyNotifier.new,
);

/// Adds activities to the plan again for practice. Throws an `ApiException` on failure.
Future<PracticeResult> addPractice(
  AppEnvironment env,
  String childId,
  List<String> activityIds, {
  DateTime? date,
  AuthKind auth = AuthKind.parent,
}) {
  return env.planningRepository.practice(childId, activityIds, date: date, auth: auth);
}
