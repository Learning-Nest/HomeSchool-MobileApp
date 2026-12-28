import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/scene_widgets.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';

/// `tap_to_choose` and `pick_all`: the options as things to tap.
class ChoiceScene extends StatelessWidget {
  const ChoiceScene({
    super.key,
    required this.scene,
    required this.options,
    required this.selected,
    required this.onTap,
    this.multi = false,
  });

  final Scene scene;
  final List<Choice> options;
  final Set<String> selected;
  final ValueChanged<String> onTap;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        KidHint(multi ? Str.multiChoiceHint : Str.sceneTapOneHint),
        const SizedBox(height: 12),
        SceneArrangement(
          layout: scene.layout,
          children: <Widget>[
            for (final Choice c in options)
              SceneCard(
                key: Key('choice-${c.id}'),
                label: c.label,
                image: scene.actorFor('choice', c.id)?.image ?? c.image,
                enter: scene.enter,
                motion: scene.onTap,
                width: 132,
                selected: selected.contains(c.id),
                onTap: () => onTap(c.id),
              ),
          ],
        ),
      ],
    );
  }
}
