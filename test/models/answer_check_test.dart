import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/models/answer_check.dart';
import 'package:homeschooling/models/steps.dart';

import '../support/check_samples.dart';

AnswerCheck _check(String type) => AnswerCheck.tryParse(checkFor(type), type)!;

void main() {
  group('shared vectors', () {
    for (final Map<String, dynamic> c in checkCases()) {
      final String name = c['name'] as String;
      final String type = c['type'] as String;
      test('$name is readable', () {
        expect(AnswerCheck.tryParse(c['check'], type), isNotNull);
      });
      test('$name accepts every right answer, as the server does', () {
        final AnswerCheck check = AnswerCheck.tryParse(c['check'], type)!;
        for (final Object? answer in c['right'] as List<dynamic>) {
          expect(check.isRight(answer), isTrue, reason: '$answer');
        }
      });
      test('$name rejects every wrong answer', () {
        final AnswerCheck check = AnswerCheck.tryParse(c['check'], type)!;
        for (final Object? answer in c['wrong'] as List<dynamic>) {
          expect(check.isRight(answer), isFalse, reason: '$answer');
        }
      });
      test('$name rejects nothing-like answers', () {
        final AnswerCheck check = AnswerCheck.tryParse(c['check'], type)!;
        for (final Object? answer in <Object?>[null, true, <String>[], <String, String>{}, '']) {
          expect(check.isRight(answer), isFalse, reason: '$answer');
        }
      });
    }
  });

  group('unreadable checks are ignored', () {
    final Map<String, dynamic> good = checkFor('single_choice');
    final Map<String, Object?> bad = <String, Object?>{
      'missing': null,
      'not a map': 'x',
      'unknown version': <String, dynamic>{...good, 'v': 2},
      'no salt': <String, dynamic>{'v': 1, 'data': good['data']},
      'no data': <String, dynamic>{'v': 1, 'salt': good['salt']},
      'bad base64': <String, dynamic>{...good, 'data': '***'},
      'wrong salt': <String, dynamic>{...good, 'salt': 'other'},
      'empty data': <String, dynamic>{...good, 'data': ''},
    };
    bad.forEach((String name, Object? json) {
      test(name, () {
        expect(AnswerCheck.tryParse(json, 'single_choice'), isNull);
      });
    });
    test('a key of another step type', () {
      expect(AnswerCheck.tryParse(checkFor('numeric_input'), 'single_choice'), isNull);
    });
    test('a step type that is never checked', () {
      expect(AnswerCheck.tryParse(good, 'instruction'), isNull);
    });
  });

  group('tries', () {
    final AnswerCheck check = _check('single_choice');
    final Map<String, (List<Object?>, CheckStatus, bool)> cases = <String, (List<Object?>, CheckStatus, bool)>{
      'none': (<Object?>[], CheckStatus.open, false),
      'right first': (<Object?>['b'], CheckStatus.right, true),
      'one miss': (<Object?>['a'], CheckStatus.wrong, false),
      'two misses': (<Object?>['a', 'c'], CheckStatus.wrong, false),
      'three misses': (<Object?>['a', 'c', 'a'], CheckStatus.wrong, false),
      'right fourth': (<Object?>['a', 'c', 'a', 'b'], CheckStatus.right, true),
      'four misses': (<Object?>['a', 'c', 'a', 'c'], CheckStatus.revealed, true),
    };
    cases.forEach((String name, (List<Object?>, CheckStatus, bool) c) {
      test(name, () {
        expect(check.statusOf(c.$1), c.$2);
        expect(check.statusOf(c.$1).locked, c.$3);
      });
    });
    test('there are four tries', () {
      expect(kMaxTries, 4);
    });
  });

  group('the same answer again', () {
    test('choice order does not matter', () {
      expect(_check('multi_choice').same(<String>['a', 'b'], <String>['b', 'a']), isTrue);
      expect(_check('multi_choice').same(<String>['a'], <String>['b']), isFalse);
    });
    test('pair order does not matter', () {
      final AnswerCheck check = _check('match_pairs');
      final List<List<String>> one = <List<String>>[<String>['l1', 'r2'], <String>['l2', 'r1']];
      expect(check.same(one, one.reversed.toList()), isTrue);
      expect(check.same(one, <List<String>>[<String>['l1', 'r1'], <String>['l2', 'r2']]), isFalse);
    });
    test('sequence order matters', () {
      expect(_check('sequence_order').same(<String>['x', 'y'], <String>['y', 'x']), isFalse);
    });
    test('capitals and spaces do not matter in text', () {
      expect(_check('short_text').same('Dog', ' dog '), isTrue);
    });
    test('7, 7.0 and "7" are one number', () {
      expect(_check('numeric_input').same(7, 7.0), isTrue);
      expect(_check('numeric_input').same(7, '7'), isTrue);
      expect(_check('numeric_input').same(7, 8), isFalse);
    });
  });

  group('the right answer in words', () {
    final ActivityDefinition def = ActivityDefinition.fromJson(checkedDefinition());
    final Map<String, String> expected = <String, String>{
      'q1': 'Bee',
      'q2': 'Ant, Cow',
      'q3': '7',
      'q4': 'Cat',
      'q5': 'One → Two → Three',
      'q6': 'Dog → Bone\nCat → Fish',
    };
    expected.forEach((String id, String words) {
      test(id, () {
        expect(def.checks[id]!.describe(def.steps.firstWhere((ActivityStep s) => s.id == id)), words);
      });
    });
  });

  group('definition', () {
    test('every step with a check is listed', () {
      expect(ActivityDefinition.fromJson(checkedDefinition()).checks.keys, <String>['q1', 'q2', 'q3', 'q4', 'q5', 'q6']);
    });
    test('an older server sends none', () {
      final Map<String, dynamic> j = checkedDefinition();
      for (final Map<String, dynamic> s in j['steps'] as List<Map<String, dynamic>>) {
        s.remove('check');
      }
      expect(ActivityDefinition.fromJson(j).checks, isEmpty);
    });
    test('steps that are not maps are skipped', () {
      expect(parseAnswerChecks(<Object?>['x', null, <String, Object?>{'id': 1}]), isEmpty);
      expect(parseAnswerChecks(null), isEmpty);
    });
  });
}
