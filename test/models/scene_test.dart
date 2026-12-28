import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';

import '../support/scene_samples.dart';

const Map<String, SceneTemplate> _templates = <String, SceneTemplate>{
  'q1': SceneTemplate.countAndTap,
  'q2': SceneTemplate.tapToChoose,
  'q3': SceneTemplate.pickAll,
  'q4': SceneTemplate.sortIntoGroups,
  'q5': SceneTemplate.dragToTarget,
  'q6': SceneTemplate.wordSearch,
  'q8': SceneTemplate.putInOrder,
  'q9': SceneTemplate.storyMath,
};

Map<String, dynamic> _scene(Map<String, dynamic> step) => step['scene'] as Map<String, dynamic>;

List<Map<String, dynamic>> _actors(Map<String, dynamic> step) => (_scene(step)['actors'] as List<dynamic>).cast<Map<String, dynamic>>();

ActivityDefinition _definition([void Function(List<Map<String, dynamic>> steps)? change]) {
  final Map<String, dynamic> j = wireDefinition();
  change?.call((j['steps'] as List<dynamic>).cast<Map<String, dynamic>>());
  return ActivityDefinition.fromJson(j);
}

ActivityStep _parse(String id, [void Function(Map<String, dynamic> step)? change]) {
  final Map<String, dynamic> step = wireStep(id);
  change?.call(step);
  return ActivityStep.fromJson(step);
}

void main() {
  group('shared examples', () {
    for (final MapEntry<String, SceneTemplate> e in _templates.entries) {
      test('${e.key} has a ${e.value.wire} scene', () {
        expect(_definition().steps.firstWhere((ActivityStep s) => s.id == e.key).scene?.template, e.value);
      });

      test('${e.value.wire}: an unknown scene_version falls back to the ordinary step', () {
        expect(_parse(e.key, (Map<String, dynamic> s) => _scene(s)['scene_version'] = 2).scene, isNull);
      });

      test('${e.value.wire}: a missing scene_version falls back to the ordinary step', () {
        expect(_parse(e.key, (Map<String, dynamic> s) => _scene(s).remove('scene_version')).scene, isNull);
      });

      test('${e.value.wire}: an unknown template falls back to the ordinary step', () {
        expect(_parse(e.key, (Map<String, dynamic> s) => _scene(s)['template'] = 'juggle').scene, isNull);
      });

      test('${e.value.wire}: a scene on the wrong kind of step is ignored', () {
        final Map<String, dynamic> other = wireStep(e.key);
        other['type'] = 'reflection';
        expect(ActivityStep.fromJson(other).scene, isNull);
      });

      test('${e.value.wire}: without a scene the step is unchanged', () {
        final ActivityStep step = _parse(e.key, (Map<String, dynamic> s) => s.remove('scene'));
        expect(step.scene, isNull);
        expect(step.takesAnswer, isTrue);
      });
    }

    test('word-covered steps are not screens of their own', () {
      final ActivityDefinition def = _definition();
      expect(def.childSteps.map((ActivityStep s) => s.id), contains('q7'));
      expect(def.playSteps.map((ActivityStep s) => s.id), <String>['q1', 'q2', 'q3', 'q4', 'q5', 'q6', 'q8', 'q9']);
    });
  });

  group('malformed scenes never throw', () {
    for (final Object? bad in <Object?>[null, 'x', 5, <dynamic>[], <String, dynamic>{}]) {
      test('scene: $bad', () {
        expect(_parse('q2', (Map<String, dynamic> s) => s['scene'] = bad).scene, isNull);
      });
    }

    for (final String key in <String>['template', 'actors', 'layout', 'background', 'motions']) {
      test('wrong type for $key', () {
        expect(() => _parse('q2', (Map<String, dynamic> s) => _scene(s)[key] = 7), returnsNormally);
      });
    }

    test('an actor without a role', () {
      expect(_parse('q2', (Map<String, dynamic> s) => _actors(s).first.remove('role')).scene, isNull);
    });

    test('a word without a step id', () {
      expect(_parse('q6', (Map<String, dynamic> s) => ((_scene(s)['words'] as List<dynamic>).first as Map<String, dynamic>).remove('step_id')).scene, isNull);
    });
  });

  group('a scene must cover its step', () {
    for (final String id in <String>['q2', 'q3', 'q4', 'q5']) {
      test('$id: a missing actor', () {
        expect(_parse(id, (Map<String, dynamic> s) => _actors(s).removeLast()).scene, isNull);
      });

      test('$id: two actors for one item', () {
        expect(_parse(id, (Map<String, dynamic> s) => _actors(s)[1]['ref'] = _actors(s)[0]['ref']).scene, isNull);
      });

      test('$id: an actor for an item that does not exist', () {
        expect(_parse(id, (Map<String, dynamic> s) => _actors(s).first['ref'] = 'nope').scene, isNull);
      });

      test('$id: a decoration is allowed', () {
        expect(_parse(id, (Map<String, dynamic> s) => (_scene(s)['actors'] as List<dynamic>).add(<String, dynamic>{'id': 'd', 'role': 'decoration'})).scene,
            isNotNull);
      });
    }

    for (final int count in <int>[1, 2, 12]) {
      test('counting $count is drawn', () {
        expect(_parse('q1', (Map<String, dynamic> s) => _actors(s).first['count'] = count).scene, isNotNull);
      });
    }

    for (final Object? count in <Object?>[null, 0, -1, 13, 'five']) {
      test('counting $count is not', () {
        expect(_parse('q1', (Map<String, dynamic> s) => _actors(s).first['count'] = count).scene, isNull);
      });
    }

    test('sorting needs two different bins', () {
      expect(_parse('q4', (Map<String, dynamic> s) => (_scene(s)['bins'] as List<dynamic>).removeLast()).scene, isNull);
      expect(_parse('q4', (Map<String, dynamic> s) => ((_scene(s)['bins'] as List<dynamic>)[1] as Map<String, dynamic>)['id'] = 'yes').scene, isNull);
    });

    test('sorting needs a chosen bin that exists', () {
      expect(_parse('q4', (Map<String, dynamic> s) => _scene(s)['select_bin'] = 'maybe').scene, isNull);
      expect(_parse('q4', (Map<String, dynamic> s) => _scene(s).remove('select_bin')).scene, isNull);
    });
  });

  group('word search', () {
    List<List<dynamic>> cells(Map<String, dynamic> s) =>
        ((_scene(s)['grid'] as Map<String, dynamic>)['cells'] as List<dynamic>).cast<List<dynamic>>();
    Map<String, dynamic> word(Map<String, dynamic> s, int i) => (_scene(s)['words'] as List<dynamic>)[i] as Map<String, dynamic>;

    test('an uneven grid falls back', () {
      expect(_parse('q6', (Map<String, dynamic> s) => cells(s)[1].removeLast()).scene, isNull);
    });

    test('a word the grid does not spell falls back', () {
      expect(_parse('q6', (Map<String, dynamic> s) => cells(s)[0][0] = 'Z').scene, isNull);
    });

    for (final MapEntry<String, Object> bad in <String, Object>{'row': 9, 'col': -1, 'direction': 'up'}.entries) {
      test('a word with ${bad.key} ${bad.value} falls back', () {
        expect(_parse('q6', (Map<String, dynamic> s) => word(s, 0)[bad.key] = bad.value).scene, isNull);
      });
    }

    test('the same step twice falls back', () {
      expect(_parse('q6', (Map<String, dynamic> s) => word(s, 1)['step_id'] = 'q6').scene, isNull);
    });

    test('a word for a step the activity does not have shows the steps one by one', () {
      final ActivityDefinition def =
          _definition((List<Map<String, dynamic>> steps) => steps.removeWhere((Map<String, dynamic> s) => s['id'] == 'q7'));
      expect(def.steps.firstWhere((ActivityStep s) => s.id == 'q6').scene, isNull);
      expect(def.playSteps.map((ActivityStep s) => s.id), contains('q6'));
    });

    test('Hindi letters spell a word cell by cell', () {
      const SceneWord w = SceneWord(stepId: 's', word: 'गाय', row: 0, col: 0, direction: 'right');
      expect(w.cells(const <List<String>>[<String>['गा', 'य']]), <Cell>[(row: 0, col: 0), (row: 0, col: 1)]);
    });

    final Scene search = _parse('q6').scene!;

    test('both ends in either order find the word', () {
      expect(search.wordBetween((row: 0, col: 0), (row: 0, col: 2), <String>{})?.stepId, 'q6');
      expect(search.wordBetween((row: 0, col: 2), (row: 0, col: 0), <String>{})?.stepId, 'q6');
    });

    test('a diagonal word is found', () {
      expect(search.wordBetween((row: 0, col: 0), (row: 2, col: 2), <String>{})?.stepId, 'q7');
    });

    test('a found word is not found twice', () {
      expect(search.wordBetween((row: 0, col: 0), (row: 0, col: 2), <String>{'q6'}), isNull);
    });

    test('no other pair of squares finds anything', () {
      int found = 0;
      for (int a = 0; a < 16; a++) {
        for (int b = 0; b < 16; b++) {
          if (search.wordBetween((row: a ~/ 4, col: a % 4), (row: b ~/ 4, col: b % 4), <String>{}) != null) found++;
        }
      }
      expect(found, 4); // two words, each tapped from either end
    });
  });

  group('answers', () {
    test('sortAnswer lists the chosen bin in option order', () {
      expect(sortAnswer(<String>['a', 'b', 'c'], <String, String>{'c': 'yes', 'a': 'yes', 'b': 'no'}, 'yes'), <String>['a', 'c']);
    });

    test('sortAnswer is empty when nothing is in the chosen bin', () {
      expect(sortAnswer(<String>['a'], <String, String>{'a': 'no'}, 'yes'), <String>[]);
    });

    test('pairAnswer adds a pair', () {
      expect(pairAnswer(<List<String>>[], 'l1', 'r1'), <List<String>>[<String>['l1', 'r1']]);
    });

    test('pairAnswer uses each side once', () {
      final List<List<String>> before = <List<String>>[<String>['l1', 'r1'], <String>['l2', 'r2']];
      expect(pairAnswer(before, 'l1', 'r2'), <List<String>>[<String>['l1', 'r2']]);
      expect(before, hasLength(2));
    });

    bool answered(String id, Map<String, dynamic> answers, [Object? memory]) =>
        sceneAnswered(_parse(id).scene!, stepId: id, answers: answers, memory: memory);

    for (final String id in _templates.keys) {
      test('$id is not answered at the start', () => expect(answered(id, <String, dynamic>{}), isFalse));
    }

    test('counting and choosing', () {
      expect(answered('q1', <String, dynamic>{'q1': 5}), isTrue);
      expect(answered('q2', <String, dynamic>{'q2': 'a'}), isTrue);
      expect(answered('q2', <String, dynamic>{'q2': ''}), isFalse);
      expect(answered('q3', <String, dynamic>{'q3': <String>['a']}), isTrue);
      expect(answered('q3', <String, dynamic>{'q3': <String>[]}), isFalse);
    });

    test('matching needs every pair', () {
      expect(answered('q5', <String, dynamic>{'q5': <List<String>>[<String>['l1', 'r1']]}), isFalse);
      expect(answered('q5', <String, dynamic>{'q5': <List<String>>[<String>['l1', 'r1'], <String>['l2', 'r2']]}), isTrue);
    });

    test('sorting needs every item placed, even if the chosen group stays empty', () {
      final Map<String, dynamic> none = <String, dynamic>{'q4': <String>[]};
      expect(answered('q4', none, <String, String>{'a': 'no', 'b': 'no', 'c': 'no'}), isFalse);
      expect(answered('q4', none, <String, String>{'a': 'no', 'b': 'no', 'c': 'no', 'd': 'no'}), isTrue);
    });

    test('a word search needs every word', () {
      expect(answered('q6', <String, dynamic>{'q6': 'CAT'}), isFalse);
      expect(answered('q6', <String, dynamic>{'q6': 'CAT', 'q7': 'COW'}), isTrue);
    });
  });

  group('put in order', () {
    test('a missing card falls back to the ordinary step', () {
      expect(_parse('q8', (Map<String, dynamic> s) => _actors(s).removeLast()).scene, isNull);
    });

    test('two cards for one item fall back', () {
      expect(_parse('q8', (Map<String, dynamic> s) => _actors(s)[1]['ref'] = 'i1').scene, isNull);
    });

    test('the number line names its ends', () {
      expect(_parse('q8').scene!.line, (start: 'smallest', end: 'biggest'));
    });

    test('a half-written line is left out rather than breaking', () {
      final Scene scene = _parse('q8', (Map<String, dynamic> s) => _scene(s)['line'] = <String, dynamic>{'start': 'a'}).scene!;
      expect(scene.line, isNull);
    });

    test('is answered once every item has a place', () {
      expect(sceneAnswered(_parse('q8').scene!, stepId: 'q8', answers: <String, dynamic>{'q8': <String>['i1']}), isFalse);
      expect(sceneAnswered(_parse('q8').scene!, stepId: 'q8', answers: <String, dynamic>{'q8': <String>['i1', 'i2', 'i3']}), isTrue);
    });
  });

  group('story sums', () {
    Scene? story(Map<String, dynamic> story, List<int> counts) => _parse('q9', (Map<String, dynamic> s) {
          _scene(s)['story'] = story;
          _scene(s)['actors'] = <Map<String, dynamic>>[
            for (int i = 0; i < counts.length; i++)
              <String, dynamic>{'id': 'a$i', 'role': 'counted', 'label': 'egg', 'count': counts[i]},
          ];
        }).scene;

    List<int> shown(Scene? scene) => <int>[for (final SceneActor a in scene!.storyGroups) a.count!];

    test('adding shows each group', () {
      expect(shown(story(<String, dynamic>{'operation': 'add'}, <int>[3, 2])), <int>[3, 2]);
      expect(shown(story(<String, dynamic>{'operation': 'add'}, <int>[1, 1, 1])), <int>[1, 1, 1]);
    });

    test('taking away shows the starting group', () {
      expect(shown(story(<String, dynamic>{'operation': 'take_away', 'take': 2}, <int>[5])), <int>[5]);
      expect(shown(story(<String, dynamic>{'operation': 'take_away', 'take': 5}, <int>[5])), <int>[5]);
    });

    test('equal groups repeats the group', () {
      expect(shown(story(<String, dynamic>{'operation': 'equal_groups', 'groups': 3}, <int>[4])), <int>[4, 4, 4]);
    });

    for (final (Map<String, dynamic> what, List<int> counts) bad in <(Map<String, dynamic>, List<int>)>[
      (<String, dynamic>{'operation': 'add'}, <int>[3]),
      (<String, dynamic>{'operation': 'add'}, <int>[1, 1, 1, 1]),
      (<String, dynamic>{'operation': 'add'}, <int>[13, 1]),
      (<String, dynamic>{'operation': 'take_away'}, <int>[5]),
      (<String, dynamic>{'operation': 'take_away', 'take': 6}, <int>[5]),
      (<String, dynamic>{'operation': 'equal_groups', 'groups': 1}, <int>[5]),
      (<String, dynamic>{'operation': 'equal_groups', 'groups': 6}, <int>[5]),
      (<String, dynamic>{'operation': 'divide'}, <int>[4]),
    ]) {
      test('${bad.$1} of ${bad.$2} falls back to the ordinary step', () {
        expect(story(bad.$1, bad.$2), isNull);
      });
    }
  });

  group('pictures', () {
    test('actor and background pictures are read', () {
      final Scene scene = _parse('q1', (Map<String, dynamic> s) => _scene(s)['background'] = <String, dynamic>{
            'image': <String, dynamic>{'asset': 'bg', 'alt': 'a farm'},
          }).scene!;
      expect(scene.images.map((dynamic i) => i.alt), <String>['a farm', 'a red apple']);
    });

    test('a scene without pictures still works, with its labels', () {
      final Scene scene = _parse('q2').scene!;
      expect(scene.images, isEmpty);
      expect(scene.role('choice').map((SceneActor a) => a.label), <String>['apple', 'chair']);
    });
  });
}
