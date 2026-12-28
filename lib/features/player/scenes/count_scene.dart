import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/scene_widgets.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/strings.dart';

/// `count_and_tap`: tapping a picture numbers it, to help count; the child then says how many. The answer is the
/// number chosen, so tapping alone never answers.
class CountScene extends StatelessWidget {
  const CountScene({
    super.key,
    required this.scene,
    required this.answer,
    required this.tapped,
    required this.onAnswer,
    required this.onTapped,
  });

  final Scene scene;
  final num? answer;

  /// Which copies have been tapped, in order.
  final List<int> tapped;
  final ValueChanged<num> onAnswer;
  final ValueChanged<List<int>> onTapped;

  void _toggle(int i) {
    onTapped(tapped.contains(i) ? tapped.where((int t) => t != i).toList() : <int>[...tapped, i]);
  }

  @override
  Widget build(BuildContext context) {
    final SceneActor thing = scene.role('counted').single;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const KidHint(Str.sceneCountHint),
        const SizedBox(height: 12),
        SceneArrangement(
          layout: scene.layout,
          children: <Widget>[
            for (int i = 0; i < thing.count!; i++)
              SceneCard(
                key: Key('count-$i'),
                label: thing.label,
                image: thing.image,
                enter: scene.enter,
                motion: scene.onTap,
                width: 92,
                selected: tapped.contains(i),
                badge: tapped.contains(i) ? '${tapped.indexOf(i) + 1}' : null,
                onTap: () => _toggle(i),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const KidHint(Str.sceneHowMany),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (int n = 1; n <= kSceneMaxCount; n++)
              SceneCard(key: Key('number-$n'), label: '$n', width: 64, selected: answer == n, onTap: () => onAnswer(n)),
          ],
        ),
      ],
    );
  }
}
