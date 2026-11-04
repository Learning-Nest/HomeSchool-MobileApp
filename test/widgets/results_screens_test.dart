import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/core/dates.dart';
import 'package:homeschooling/features/child_home/child_home_screen.dart';
import 'package:homeschooling/features/results/child_results_screen.dart';
import 'package:homeschooling/features/results/results_tab.dart';
import 'package:homeschooling/models/activity.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/models/textbooks.dart';
import 'package:homeschooling/state/child_mode_providers.dart';
import 'package:homeschooling/state/plan_providers.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/state/textbook_providers.dart';
import 'package:homeschooling/strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Child _kid = Child(
  id: 'k1',
  familyId: 'f1',
  displayName: 'Aarya',
  avatar: 'star',
  interests: <String>[],
  goals: <String>[],
  version: 1,
);

ActivitySummary _summary(String id, String title) => ActivitySummary(
      id: id,
      slug: id,
      title: title,
      subjectCode: 'ENG',
      levelFrom: 'L1',
      levelTo: 'L2',
      durationMin: 10,
      materials: const <String>[],
      interestTags: const <String>[],
      version: 1,
    );

ResultBucket _bucket(String key, String label, double? score, {String? trend}) => ResultBucket(
      key: key,
      label: label,
      subjectCode: key,
      activities: 3,
      attempts: 4,
      scoredActivities: 3,
      minutes: 35,
      hintsUsed: 0,
      waitingReview: 0,
      needsAttention: 1,
      avgBestScore: score,
      trend: trend,
    );

ResultSummary _summaryOf(ResultGroup g, List<ResultBucket> buckets) => ResultSummary(
      group: g.apiValue,
      rangeStart: DateTime(2026, 9, 7),
      rangeEnd: DateTime(2026, 11, 1),
      passScore: 0.6,
      strongScore: 0.85,
      buckets: buckets,
    );

class _FakeActiveChild extends ActiveChildNotifier {
  @override
  ActiveChildState build() => const ActiveChildState(mode: AppMode.child, child: _kid);
}

class _FakeToday extends TodayNotifier {
  _FakeToday(this.items);

  final List<PlanItem> items;

  @override
  TodayState build() => TodayState(childId: 'k1', items: items);

  @override
  Future<void> load(String childId, {AuthKind auth = AuthKind.parent}) async {}
}

class _FakeDaily extends DailyNotifier {
  _FakeDaily(this.status);

  final DailyStatus status;

  @override
  DailyState build() => DailyState(childId: 'k1', status: status);

  @override
  Future<void> sync(String childId, {AuthKind auth = AuthKind.child}) async {}
}

PlanItem _planItem(String id, String status, {String source = 'system', bool carryOver = false}) => PlanItem(
      id: id,
      childId: 'k1',
      activity: _summary('act-$id', 'Activity $id'),
      scheduledDate: dateOnly(DateTime.now()),
      position: 0,
      status: status,
      version: 1,
      source: source,
      carryOver: carryOver,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('Parent results view', () {
    final List<ResultGroup> asked = <ResultGroup>[];

    Future<void> pump(WidgetTester tester) async {
      asked.clear();
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            resultsSummaryProvider.overrideWith((Ref ref, SummaryQuery q) async {
              asked.add(q.group);
              if (q.group == ResultGroup.week) {
                return _summaryOf(ResultGroup.week, <ResultBucket>[
                  ResultBucket(
                    key: '2026-10-26',
                    label: 'Week',
                    weekStart: DateTime(2026, 10, 26),
                    activities: 2,
                    attempts: 2,
                    scoredActivities: 2,
                    minutes: 20,
                    hintsUsed: 0,
                    waitingReview: 0,
                    needsAttention: 0,
                    avgBestScore: 0.9,
                  ),
                ]);
              }
              return _summaryOf(q.group, <ResultBucket>[_bucket('ENG', 'English', 0.72, trend: 'up')]);
            }),
            resultsActivitiesProvider.overrideWith((Ref ref, ActivitiesQuery q) async => <ResultActivity>[
                  ResultActivity(
                    activity: _summary('a1', 'Phonics fun'),
                    attempts: 2,
                    lastDoneAt: DateTime.now(),
                    status: 'attempted',
                    needsAttention: true,
                    waitingReview: 0,
                    lastSessionId: 's1',
                    firstScore: 0.4,
                    latestScore: 0.5,
                    bestScore: 0.5,
                  ),
                ]),
          ],
          child: const MaterialApp(home: Scaffold(body: ResultsView(childId: 'k1'))),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shows the score, the trend and switches grouping', (WidgetTester tester) async {
      await pump(tester);
      expect(find.text('72%'), findsOneWidget);
      expect(find.text(Str.trendLabel('up')), findsOneWidget);
      expect(asked, <ResultGroup>[ResultGroup.subject]);

      await tester.tap(find.text(Str.resultsByWeek));
      await tester.pump();
      await tester.pump();
      expect(asked.last, ResultGroup.week);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text(Str.weekOf(weekRangeLabel(DateTime(2026, 10, 26)))), findsOneWidget);
    });

    testWidgets('a row opens its activities, which can be ticked for practice', (WidgetTester tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey<String>('result-bucket-ENG')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Phonics fun'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('practise-selected')), findsNothing);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(find.byKey(const ValueKey<String>('practise-selected')), findsOneWidget);
    });
  });

  group('Child results screen', () {
    testWidgets('shows stars, not percentages, and only subject and week', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            activeChildProvider.overrideWith(_FakeActiveChild.new),
            resultsSummaryProvider.overrideWith(
              (Ref ref, SummaryQuery q) async => _summaryOf(q.group, <ResultBucket>[_bucket('ENG', 'English', 0.9)]),
            ),
          ],
          child: const MaterialApp(home: ChildResultsScreen(childId: 'k1')),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('90%'), findsNothing);
      expect(find.byWidgetPredicate((Widget w) => w is Semantics && w.properties.label == Str.starsLabel(3)), findsOneWidget);
      expect(find.text(Str.resultsBySubjectWeek), findsNothing);
      expect(find.text(Str.resultsBySkill), findsNothing);
      expect(find.text(Str.resultsByWeek), findsOneWidget);
    });
  });

  group('Child home with LearnNest planning', () {
    DailyStatus status({String? reason, int done = 2, int total = 5, int more = 2}) => DailyStatus(
          planMode: 'system',
          reason: reason,
          progress: DailyProgress(
            done: done,
            total: total,
            ratio: total == 0 ? 0 : done / total,
            threshold: 0.7,
            moreNeeded: more,
            openItems: total - done,
          ),
        );

    Future<void> pump(WidgetTester tester, List<PlanItem> plan, DailyStatus s) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            activeChildProvider.overrideWith(_FakeActiveChild.new),
            todayProvider.overrideWith(() => _FakeToday(plan)),
            dailyProvider.overrideWith(() => _FakeDaily(s)),
            nextUpProvider.overrideWith((Ref ref, String childId) async => <NextUpItem>[]),
          ],
          child: const MaterialApp(home: ChildHomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shows how far through the set the child is and what unlocks more', (WidgetTester tester) async {
      await pump(tester, <PlanItem>[_planItem('p1', 'planned')], status());
      expect(find.byKey(const ValueKey<String>('daily-progress')), findsOneWidget);
      expect(find.text(Str.dailyProgress(2, 5)), findsOneWidget);
      expect(find.text(Str.dailyMoreNeeded(2)), findsOneWidget);
    });

    testWidgets('tags practice and carried-over activities', (WidgetTester tester) async {
      await pump(
        tester,
        <PlanItem>[
          _planItem('p1', 'planned', source: 'revision'),
          _planItem('p2', 'planned', carryOver: true),
        ],
        status(),
      );
      expect(find.byKey(const ValueKey<String>('practice-tag-p1')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('earlier-tag-p2')), findsOneWidget);
    });

    testWidgets('says why nothing new came when today is empty', (WidgetTester tester) async {
      await pump(tester, <PlanItem>[], status(reason: 'not_a_school_day', done: 0, total: 0, more: 0));
      expect(find.text(Str.dailyReason('not_a_school_day')), findsOneWidget);
    });

    testWidgets('has a My results button', (WidgetTester tester) async {
      await pump(tester, <PlanItem>[_planItem('p1', 'planned')], status());
      expect(find.byKey(const ValueKey<String>('child-results-button')), findsOneWidget);
    });
  });
}
