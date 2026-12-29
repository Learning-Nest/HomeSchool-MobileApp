import 'dart:convert';
import 'dart:io';

/// The scene examples shared with the other repos (api-contracts test vector `scene-practice.stored.json`), turned
/// into what the app receives: `config` flattened onto the step, without key or scoring.
Map<String, dynamic> wireDefinition() {
  final Map<String, dynamic> doc = jsonDecode(File('test/fixtures/scene_practice.json').readAsStringSync()) as Map<String, dynamic>;
  return <String, dynamic>{
    'title': doc['title'],
    'duration_min': doc['duration_min'],
    'steps': <Map<String, dynamic>>[
      for (final Map<String, dynamic> s in (doc['steps'] as List<dynamic>).cast<Map<String, dynamic>>())
        <String, dynamic>{
          'id': s['id'],
          'type': s['type'],
          'prompt': s['prompt'],
          ...s['config'] as Map<String, dynamic>,
        },
    ],
  };
}

/// A fresh, editable copy of one step of [wireDefinition].
Map<String, dynamic> wireStep(String id) =>
    (wireDefinition()['steps'] as List<Map<String, dynamic>>).firstWhere((Map<String, dynamic> s) => s['id'] == id);
