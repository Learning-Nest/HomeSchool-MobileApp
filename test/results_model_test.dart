import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/features/results/results_widgets.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/models/results.dart';

const Map<String, dynamic> _activity = <String, dynamic>{
  'id': 'a1',
  'slug': 'phonics',
  'title': 'Phonics fun',
  'subject_code': 'ENG',
  'level_from': 'L1',
  'level_to': 'L2',
  'duration_min': 10,
  'version': 1,
};

void main() {
  group('Results models', () {
    test('ResultSummary reads buckets, range and pass marks', () {
      final ResultSummary s = ResultSummary.fromJson(<String, dynamic>{
        'group_by': 'subject_week',
        'range_start': '2026-09-07',
        'range_end': '2026-11-01',
        'pass_score': 0.6,
        'strong_score': 0.85,
        'buckets': <Map<String, dynamic>>[
          <String, dynamic>{
            'key': 'ENG|2026-10-26',
            'label': 'English',
            'subject_code': 'ENG',
            'week_start': '2026-10-26',
            'activities': 3,
            'attempts': 4,
            'scored_activities': 3,
            'avg_best_score': 0.72,
            'minutes': 35,
            'hints_used': 1,
            'waiting_review': 1,
            'needs_attention': 1,
            'trend': 'up',
          },
        ],
      });
      expect(s.group, 'subject_week');
      expect(s.buckets.single.weekStart, DateTime(2026, 10, 26));
      expect(s.buckets.single.avgBestScore, closeTo(0.72, 1e-9));
      expect(s.buckets.single.trend, 'up');
      expect(s.strongScore, 0.85);
    });

    test('every grouping has the API value the server expects', () {
      expect(
        ResultGroup.values.map((ResultGroup g) => g.apiValue).toList(),
        <String>['subject', 'subject_week', 'week', 'month', 'lesson', 'skill'],
      );
    });

    test('ResultActivity tells whether the child improved', () {
      final ResultActivity r = ResultActivity.fromJson(<String, dynamic>{
        'activity': _activity,
        'attempts': 2,
        'first_score': 0.4,
        'latest_score': 0.8,
        'best_score': 0.8,
        'last_done_at': '2026-10-30T09:00:00Z',
        'status': 'passed',
        'needs_attention': false,
        'last_session_id': 's2',
      });
      expect(r.improved, isTrue);
      expect(r.status, 'passed');
    });

    test('Attempt shows the reviewed score when a grown-up graded it', () {
      final Attempt a = Attempt.fromJson(<String, dynamic>{
        'session_id': 's1',
        'submitted_at': '2026-10-30T09:00:00Z',
        'score': 0.5,
        'reviewed_score': 0.7,
        'needs_review': <String>['st1'],
      });
      expect(a.shownScore, 0.7);
      expect(a.needsReview, <String>['st1']);
      final Attempt b = Attempt.fromJson(<String, dynamic>{
        'session_id': 's2',
        'submitted_at': '2026-10-30T09:00:00Z',
        'score': 0.5,
      });
      expect(b.shownScore, 0.5);
    });

    test('ExerciseResult keeps the correct answer only when the server sent it', () {
      final ExerciseResult parent = ExerciseResult.fromJson(<String, dynamic>{
        'id': 'e1',
        'type': 'single_choice',
        'scored': true,
        'score': 1.0,
        'correct': true,
        'answer': <String>['3'],
        'correct_answer': <String>['3'],
      });
      expect(parent.correct, isTrue);
      expect(parent.correctAnswer, <String>['3']);
      final ExerciseResult kid = ExerciseResult.fromJson(<String, dynamic>{
        'id': 'e1',
        'type': 'single_choice',
        'scored': true,
        'correct': false,
      });
      expect(kid.correctAnswer, isNull);
      expect(kid.correct, isFalse);
    });

    test('PracticeResult reads what was added and what was left out', () {
      final PracticeResult r = PracticeResult.fromJson(<String, dynamic>{
        'items': <Map<String, dynamic>>[],
        'skipped': <Map<String, dynamic>>[
          <String, dynamic>{'activity_id': 'a1', 'reason': 'cooldown'},
        ],
      });
      expect(r.items, isEmpty);
      expect(r.skipped.single.reason, 'cooldown');
    });
  });

  group('Results helpers', () {
    test('stars follow the pass and strong marks', () {
      expect(starsFor(null), 0);
      expect(starsFor(0.3), 1);
      expect(starsFor(0.6), 2);
      expect(starsFor(0.85), 3);
      expect(starsFor(0.7, pass: 0.8, strong: 0.95), 1);
    });

    test('a month row covers the whole month', () {
      final (DateTime, DateTime)? r = monthRange('2026-02');
      expect(r, isNotNull);
      expect(r!.$1, DateTime(2026, 2, 1));
      expect(r.$2, DateTime(2026, 2, 28));
      expect(monthRange('2026-13'), isNull);
      expect(monthRange(null), isNull);
    });
  });

  group('Daily release models', () {
    test('DailyStatus reads progress and the reason', () {
      final DailyStatus s = DailyStatus.fromJson(<String, dynamic>{
        'plan_mode': 'system',
        'reason': 'below_threshold',
        'progress': <String, dynamic>{
          'done': 2,
          'total': 5,
          'ratio': 0.4,
          'threshold': 0.7,
          'more_needed': 2,
          'open_items': 3,
        },
        'released': <Map<String, dynamic>>[],
      });
      expect(s.isSystem, isTrue);
      expect(s.reason, 'below_threshold');
      expect(s.progress.hasSet, isTrue);
      expect(s.progress.moreNeeded, 2);
    });

    test('a plan item knows it is practice', () {
      expect(
        PlanItem.fromJson(<String, dynamic>{
          'id': 'p1',
          'child_id': 'k1',
          'activity': _activity,
          'scheduled_date': '2026-11-04',
          'position': 0,
          'status': 'planned',
          'version': 1,
          'source': 'revision',
        }).isPractice,
        isTrue,
      );
    });

    test('a child draft sends the board and class on create and always on edit', () {
      const ChildDraft none = ChildDraft(displayName: 'A', avatar: 'star', interests: <String>[], goals: <String>[]);
      expect(none.toCreateJson().containsKey('board_code'), isFalse);
      expect(none.toPatchJson(2)['board_code'], isNull);
      expect(none.toPatchJson(2).containsKey('grade'), isTrue);
      const ChildDraft std = ChildDraft(
        displayName: 'A',
        avatar: 'star',
        interests: <String>[],
        goals: <String>[],
        boardCode: 'CBSE',
        grade: '3',
      );
      expect(std.toCreateJson()['board_code'], 'CBSE');
      expect(std.toCreateJson()['grade'], '3');
    });
  });
}
