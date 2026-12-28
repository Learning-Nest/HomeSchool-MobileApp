import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/scene_widgets.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/strings.dart';

/// `story_math`: the sum acted out. The child puts groups together, takes some away or counts equal groups, then
/// says how many. The answer is the number chosen, so playing with the pictures never answers.
class StoryScene extends StatelessWidget {
  const StoryScene({
    super.key,
    required this.scene,
    required this.answer,
    required this.tapped,
    required this.onAnswer,
    required this.onTapped,
  });

  final Scene scene;
  final num? answer;

  /// Which pictures have been tapped (group * 100 + place), in order.
  final List<int> tapped;
  final ValueChanged<num> onAnswer;
  final ValueChanged<List<int>> onTapped;

  bool get _takingAway => scene.story!.operation == 'take_away';

  void _toggle(int id) {
    if (tapped.contains(id)) {
      onTapped(tapped.where((int t) => t != id).toList());
    } else if (!_takingAway || tapped.length < scene.story!.take!) {
      onTapped(<int>[...tapped, id]);
    }
  }

  Widget _picture(SceneActor thing, int group, int i) {
    final int id = group * 100 + i;
    final bool on = tapped.contains(id);
    final Widget card = SceneCard(
      key: Key('story-$group-$i'),
      label: thing.label,
      image: thing.image,
      enter: scene.enter,
      motion: scene.onTap,
      width: 80,
      selected: on && !_takingAway,
      badge: on && !_takingAway ? '${tapped.indexOf(id) + 1}' : null,
      onTap: () => _toggle(id),
    );
    // Something taken away fades but stays, so it can be put back.
    return AnimatedOpacity(
      key: Key('fade-$group-$i'),
      opacity: on && _takingAway ? 0.2 : 1,
      duration: const Duration(milliseconds: 250),
      child: card,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<SceneActor> groups = scene.storyGroups;
    final int most = Scene.storyPictures(groups);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        KidHint(
          switch (scene.story!.operation) {
            'take_away' => Str.sceneStoryTakeHint(scene.story!.take!),
            'equal_groups' => Str.sceneStoryGroupsHint,
            _ => Str.sceneStoryAddHint,
          },
        ),
        const SizedBox(height: 12),
        for (int g = 0; g < groups.length; g++)
          Container(
            key: Key('group-$g'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: kTileBorder, width: 3),
            ),
            child: SceneArrangement(
              layout: scene.layout,
              children: <Widget>[for (int i = 0; i < groups[g].count!; i++) _picture(groups[g], g, i)],
            ),
          ),
        const SizedBox(height: 12),
        const KidHint(Str.sceneHowMany),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (int n = 0; n <= most; n++)
              SceneCard(key: Key('number-$n'), label: '$n', width: 64, selected: answer == n, onTap: () => onAnswer(n)),
          ],
        ),
      ],
    );
  }
}
