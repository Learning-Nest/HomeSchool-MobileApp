import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/features/player/read_aloud.dart';
import 'package:homeschooling/models/steps.dart';

import '../support/scene_samples.dart';

void main() {
  final ActivityDefinition def = ActivityDefinition.fromJson(wireDefinition());
  String read(String id) => readAloudText(def.steps.firstWhere((ActivityStep s) => s.id == id), def.steps);

  test('reads the question and then the choices', () {
    final SingleChoiceStep step = def.steps.firstWhere((ActivityStep s) => s.id == 'q2') as SingleChoiceStep;
    final String text = read('q2');
    expect(text, startsWith(step.prompt.replaceFirst(RegExp(r'[.?!]+$'), '')));
    expect(text, contains('apple. chair'));
  });

  test('a word search reads every clue', () {
    for (final ShortTextStep s in def.steps.whereType<ShortTextStep>()) {
      expect(read('q6'), contains(s.prompt.replaceFirst(RegExp(r'[.?!]+$'), '')));
    }
  });

  test('every screen of the examples has something to read', () {
    for (final ActivityStep s in def.playSteps) {
      expect(read(s.id), isNotEmpty, reason: s.id);
    }
  });

  test('Hindi is read with the Hindi voice', () {
    expect(speechLanguage('सेब कहाँ है'), 'hi-IN');
    expect(speechLanguage('Where is the apple'), 'en-IN');
  });
}
