import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/choice_scene.dart';
import 'package:homeschooling/features/player/scenes/count_scene.dart';
import 'package:homeschooling/features/player/scenes/explore_scene.dart';
import 'package:homeschooling/features/player/scenes/match_scene.dart';
import 'package:homeschooling/features/player/scenes/order_scene.dart';
import 'package:homeschooling/features/player/scenes/sort_scene.dart';
import 'package:homeschooling/features/player/scenes/story_scene.dart';
import 'package:homeschooling/features/player/scenes/word_search_scene.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/features/player/step_views/step_picture.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';

/// A step shown as its scene. It reads and writes the same answers as the ordinary step views.
class SceneStepView extends StatelessWidget {
  const SceneStepView({
    super.key,
    required this.step,
    required this.steps,
    required this.answers,
    required this.memory,
    required this.onAnswer,
    required this.onMemory,
    required this.onHint,
  });

  /// A step whose [ActivityStep.scene] is not null.
  final ActivityStep step;

  /// All steps of the activity: a word search takes its clues from others.
  final List<ActivityStep> steps;
  final Map<String, dynamic> answers;

  /// What the scene remembers that is not part of the answer (taps, placed cards).
  final Object? memory;
  final void Function(String stepId, Object? value) onAnswer;
  final ValueChanged<Object?> onMemory;
  final VoidCallback onHint;

  String get _prompt => switch (step) {
        InstructionStep s => s.text,
        SingleChoiceStep s => s.prompt,
        MultiChoiceStep s => s.prompt,
        NumericInputStep s => s.prompt,
        MatchPairsStep s => s.prompt,
        SequenceOrderStep s => s.prompt,
        // The word search shows every step's question as a clue, so it has no heading of its own.
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    final Scene scene = step.scene!;
    final Object? value = answers[step.id];
    final String prompt = _prompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (prompt.isNotEmpty) ...<Widget>[KidPrompt(prompt, image: step.image), const SizedBox(height: 8)],
        if (scene.background?.usable == true && scene.template != SceneTemplate.tapToLearn) ...<Widget>[
          Center(child: StepPicture(image: scene.background, maxHeight: 140, showAltWhenMissing: false)),
          const SizedBox(height: 8),
        ],
        _body(scene, value),
      ],
    );
  }

  Widget _body(Scene scene, Object? value) {
    final ActivityStep s = step;
    switch (scene.template) {
      case SceneTemplate.countAndTap:
        return CountScene(
          scene: scene,
          answer: value is num ? value : null,
          tapped: memory is List ? (memory! as List<Object?>).whereType<int>().toList() : const <int>[],
          onAnswer: (num n) => onAnswer(s.id, n),
          onTapped: onMemory,
        );
      case SceneTemplate.tapToChoose:
        return ChoiceScene(
          scene: scene,
          options: (s as SingleChoiceStep).options,
          selected: value is String ? <String>{value} : const <String>{},
          onTap: (String id) => onAnswer(s.id, id),
        );
      case SceneTemplate.pickAll:
        final List<String> picked = value is List ? value.whereType<String>().toList() : const <String>[];
        return ChoiceScene(
          scene: scene,
          options: (s as MultiChoiceStep).options,
          selected: picked.toSet(),
          multi: true,
          onTap: (String id) =>
              onAnswer(s.id, picked.contains(id) ? picked.where((String p) => p != id).toList() : <String>[...picked, id]),
        );
      case SceneTemplate.sortIntoGroups:
        final List<Choice> options = (s as MultiChoiceStep).options;
        return SortScene(
          scene: scene,
          options: options,
          placed: memory is Map ? Map<String, String>.from(memory! as Map<Object?, Object?>) : const <String, String>{},
          onChanged: (Map<String, String> placed) {
            onMemory(placed);
            onAnswer(s.id, sortAnswer(options.map((Choice c) => c.id).toList(), placed, scene.selectBin!));
          },
        );
      case SceneTemplate.dragToTarget:
        return MatchScene(
          scene: scene,
          step: s as MatchPairsStep,
          answer: value is List
              ? value.map((Object? e) => (e! as List<Object?>).cast<String>()).toList()
              : const <List<String>>[],
          onChanged: (List<List<String>> pairs) => onAnswer(s.id, pairs),
        );
      case SceneTemplate.putInOrder:
        final List<Choice> items = (s as SequenceOrderStep).items;
        return OrderScene(
          scene: scene,
          items: items,
          slots: memory is List
              ? (memory! as List<Object?>).map((Object? e) => e as String?).toList()
              : value is List && value.length == items.length
                  ? value.cast<String?>().toList()
                  : List<String?>.filled(items.length, null),
          onChanged: (List<String?> slots) {
            onMemory(slots);
            // Only a finished order is an answer.
            onAnswer(s.id, slots.contains(null) ? null : slots.cast<String>().toList());
          },
        );
      case SceneTemplate.storyMath:
        return StoryScene(
          scene: scene,
          answer: value is num ? value : null,
          tapped: memory is List ? (memory! as List<Object?>).whereType<int>().toList() : const <int>[],
          onAnswer: (num n) => onAnswer(s.id, n),
          onTapped: onMemory,
        );
      case SceneTemplate.tapToLearn:
        return ExploreScene(
          scene: scene,
          tapped: memory is List ? (memory! as List<Object?>).whereType<String>().toList() : const <String>[],
          onTapped: onMemory,
        );
      case SceneTemplate.wordSearch:
        return WordSearchScene(
          scene: scene,
          clues: <String, ShortTextStep>{for (final ShortTextStep t in steps.whereType<ShortTextStep>()) t.id: t},
          answers: answers,
          onFound: onAnswer,
          onHint: onHint,
        );
    }
  }
}
