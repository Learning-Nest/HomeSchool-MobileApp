import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/scene_widgets.dart';
import 'package:homeschooling/features/player/step_scroll.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// `drag_to_target`: drag a thing on the left onto its partner on the right, or tap one and then the other.
/// Tap either card of a finished pair to undo it.
class MatchScene extends StatefulWidget {
  const MatchScene({super.key, required this.scene, required this.step, required this.answer, required this.onChanged});

  final Scene scene;
  final MatchPairsStep step;
  final List<List<String>> answer;
  final ValueChanged<List<List<String>>> onChanged;

  @override
  State<MatchScene> createState() => _MatchSceneState();
}

class _MatchSceneState extends State<MatchScene> {
  String? _picked;

  int _pairAt(int side, String id) => widget.answer.indexWhere((List<String> p) => p[side] == id);

  void _undo(int pair) {
    setState(() => _picked = null);
    widget.onChanged(List<List<String>>.of(widget.answer)..removeAt(pair));
  }

  void _join(String left, String right) {
    setState(() => _picked = null);
    widget.onChanged(pairAnswer(widget.answer, left, right));
  }

  Widget _left(Choice c, double picture) {
    final int pair = _pairAt(0, c.id);
    return SceneDraggable(
      data: c.id,
      sideways: true,
      child: SceneCard(
        key: Key('left-${c.id}'),
        label: c.label,
        image: widget.scene.actorFor('draggable', c.id)?.image ?? c.image,
        enter: widget.scene.enter,
        motion: widget.scene.onTap,
        width: 132,
        pictureHeight: picture,
        selected: _picked == c.id,
        fill: pair >= 0 ? KidPalette.of(context).tile(pair) : null,
        badge: pair >= 0 ? '${pair + 1}' : null,
        onTap: () {
          if (pair >= 0) {
            _undo(pair);
          } else {
            setState(() => _picked = _picked == c.id ? null : c.id);
          }
        },
      ),
    );
  }

  Widget _right(Choice c, double picture) {
    final int pair = _pairAt(1, c.id);
    return DragTarget<String>(
      onAcceptWithDetails: (DragTargetDetails<String> d) => _join(d.data, c.id),
      builder: (BuildContext context, List<String?> over, List<dynamic> rejected) => SceneCard(
        key: Key('right-${c.id}'),
        label: c.label,
        image: widget.scene.actorFor('target', c.id)?.image ?? c.image,
        width: 132,
        pictureHeight: picture,
        selected: over.isNotEmpty,
        fill: pair >= 0 ? KidPalette.of(context).tile(pair) : null,
        badge: pair >= 0 ? '${pair + 1}' : null,
        onTap: () {
          if (pair >= 0) {
            _undo(pair);
          } else if (_picked != null) {
            _join(_picked!, c.id);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Small enough that every card is on screen together: a child does not look for a hidden one.
    final double picture = fittedPictureHeight(StepViewport.of(context), widget.step.left.length);
    Widget column(List<Widget> cards) => Column(
          children: <Widget>[for (final Widget w in cards) Padding(padding: const EdgeInsets.only(bottom: 10), child: w)],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const KidHint(Str.sceneMatchHint),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Half the width each, so the cards narrow on a small phone instead of overflowing.
            Expanded(child: column(<Widget>[for (final Choice c in widget.step.left) _left(c, picture)])),
            const SizedBox(width: 8),
            Expanded(child: column(<Widget>[for (final Choice c in widget.step.right) _right(c, picture)])),
          ],
        ),
      ],
    );
  }
}
