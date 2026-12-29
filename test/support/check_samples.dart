import 'dart:convert';
import 'dart:io';

/// The check examples shared with the backend (its test vector `check-vectors.json`).
List<Map<String, dynamic>> checkCases() =>
    ((jsonDecode(File('test/fixtures/check-vectors.json').readAsStringSync()) as Map<String, dynamic>)['cases']
            as List<dynamic>)
        .cast<Map<String, dynamic>>();

/// The `check` entry the server sends for the first case of [type].
Map<String, dynamic> checkFor(String type) =>
    checkCases().firstWhere((Map<String, dynamic> c) => c['type'] == type)['check'] as Map<String, dynamic>;

/// A small activity as the server sends it: one step of each kind of question, all with a check.
/// Right answers: q1 'b'; q2 {'a', 'c'}; q3 7; q4 'cat'; q5 x, y, z; q6 l1-r1 and l2-r2.
Map<String, dynamic> checkedDefinition() {
  Map<String, dynamic> option(String id, String label) => <String, dynamic>{'id': id, 'label': label};
  return <String, dynamic>{
    'slug': 'demo-activity',
    'title': 'Demo',
    'steps': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'q1',
        'type': 'single_choice',
        'prompt': 'Which one?',
        'options': <Object>[option('a', 'Ant'), option('b', 'Bee'), option('c', 'Cow')],
        'check': checkFor('single_choice'),
      },
      <String, dynamic>{
        'id': 'q2',
        'type': 'multi_choice',
        'prompt': 'Which two?',
        'options': <Object>[option('a', 'Ant'), option('b', 'Bee'), option('c', 'Cow')],
        'check': checkFor('multi_choice'),
      },
      <String, dynamic>{'id': 'q3', 'type': 'numeric_input', 'prompt': '3 + 4?', 'check': checkFor('numeric_input')},
      <String, dynamic>{'id': 'q4', 'type': 'short_text', 'prompt': 'Meow?', 'check': checkFor('short_text')},
      <String, dynamic>{
        'id': 'q5',
        'type': 'sequence_order',
        'prompt': 'Put in order',
        'items': <Object>[option('z', 'Three'), option('x', 'One'), option('y', 'Two')],
        'check': checkFor('sequence_order'),
      },
      <String, dynamic>{
        'id': 'q6',
        'type': 'match_pairs',
        'prompt': 'Match',
        'left': <Object>[option('l1', 'Dog'), option('l2', 'Cat')],
        'right': <Object>[option('r1', 'Bone'), option('r2', 'Fish')],
        'check': checkFor('match_pairs'),
      },
    ],
  };
}
