import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/core/api_exception.dart';
import 'package:homeschooling/core/retry.dart';
import 'package:homeschooling/models/activity.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/models/today.dart';

PlanItem _item(String id, String status) => PlanItem(
      id: id,
      childId: 'k1',
      activity: ActivitySummary(
        id: 'a-$id',
        slug: id,
        title: id,
        subjectCode: 'SCI',
        levelFrom: 'L3',
        levelTo: 'L3',
        durationMin: 10,
        materials: const <String>[],
        interestTags: const <String>[],
        version: 1,
      ),
      scheduledDate: DateTime(2026, 12, 28),
      position: 0,
      status: status,
      version: 1,
    );

DailyProgress _server(int done, int total, {int moreNeeded = 0}) => DailyProgress(
      done: done,
      total: total,
      ratio: total == 0 ? 1 : done / total,
      threshold: 0.7,
      moreNeeded: moreNeeded,
      openItems: 0,
    );

void main() {
  group('todayProgress', () {
    test('an empty list shows the server count, so a finished set stays on screen', () {
      final TodayProgress p = todayProgress(const <PlanItem>[], _server(2, 2));
      expect(<int>[p.done, p.total], <int>[2, 2]);
      expect(p.allDone, true);
    });

    test('never all done while the list still has something to do', () {
      final List<PlanItem> list = <PlanItem>[_item('1', 'planned'), _item('2', 'planned'), _item('3', 'in_progress')];
      final TodayProgress p = todayProgress(list, _server(2, 2));
      expect(<int>[p.done, p.total], <int>[2, 5]);
      expect(p.allDone, false);
    });

    test('a set larger than the list keeps the server count', () {
      final TodayProgress p = todayProgress(<PlanItem>[_item('1', 'planned')], _server(2, 5, moreNeeded: 2));
      expect(<int>[p.done, p.total, p.moreNeeded], <int>[2, 5, 1 + 1]);
    });

    test('moves at once when an activity is finished before the server has heard', () {
      final List<PlanItem> list = <PlanItem>[_item('1', 'completed'), _item('2', 'completed')];
      final TodayProgress p = todayProgress(list, _server(0, 2, moreNeeded: 2));
      expect(<int>[p.done, p.total, p.moreNeeded], <int>[2, 2, 0]);
      expect(p.allDone, true);
    });

    test('no set, no card', () {
      expect(todayProgress(<PlanItem>[_item('1', 'planned')], _server(0, 0)).hasSet, false);
    });

    test('the bar stays between empty and full', () {
      expect(todayProgress(const <PlanItem>[], _server(0, 0)).ratio, 0);
      expect(todayProgress(const <PlanItem>[], _server(2, 4)).ratio, 0.5);
    });
  });

  group('retryOnce', () {
    Future<String> run(List<Object> outcomes, List<int> calls) => retryOnce<String>(() async {
          final Object next = outcomes[calls.length];
          calls.add(calls.length);
          if (next is ApiException) throw next;
          return next as String;
        }, delay: Duration.zero);

    test('a lost connection is tried a second time', () async {
      final List<int> calls = <int>[];
      expect(await run(<Object>[const NetworkException(), 'ok'], calls), 'ok');
      expect(calls.length, 2);
    });

    test('a server that is still waking is tried a second time', () async {
      final List<int> calls = <int>[];
      expect(await run(<Object>[const ServerException('internal_error', '', status: 503), 'ok'], calls), 'ok');
    });

    test('a second failure is thrown, with no third try', () async {
      final List<int> calls = <int>[];
      await expectLater(run(<Object>[const NetworkException(), const NetworkException(), 'ok'], calls),
          throwsA(isA<NetworkException>()));
      expect(calls.length, 2);
    });

    test('a refusal is not repeated', () async {
      final List<int> calls = <int>[];
      await expectLater(run(<Object>[const ServerException('forbidden', '', status: 403), 'ok'], calls),
          throwsA(isA<ServerException>()));
      expect(calls.length, 1);
    });
  });
}
