import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/scene_widgets.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// `sort_into_groups`: drag each thing into one of two groups, or tap it and then tap the group. Tap a placed
/// thing to take it out again.
class SortScene extends StatefulWidget {
  const SortScene({super.key, required this.scene, required this.options, required this.placed, required this.onChanged});

  final Scene scene;
  final List<Choice> options;

  /// Option id to bin id.
  final Map<String, String> placed;
  final ValueChanged<Map<String, String>> onChanged;

  @override
  State<SortScene> createState() => _SortSceneState();
}

class _SortSceneState extends State<SortScene> {
  String? _picked;

  void _place(String id, String? bin) {
    final Map<String, String> next = Map<String, String>.of(widget.placed);
    if (bin == null) {
      next.remove(id);
    } else {
      next[id] = bin;
    }
    setState(() => _picked = null);
    widget.onChanged(next);
  }

  Widget _card(Choice c, {required bool inBin}) {
    return SceneDraggable(
      data: c.id,
      child: SceneCard(
        key: Key('item-${c.id}'),
        label: c.label,
        image: widget.scene.actorFor('draggable', c.id)?.image ?? c.image,
        enter: inBin ? null : widget.scene.enter,
        motion: widget.scene.onTap,
        selected: _picked == c.id,
        onTap: () {
          if (inBin) {
            // With something in hand, a tap on a full group means "put it here", not "take this one out".
            final String? picked = _picked;
            if (picked != null) {
              _place(picked, widget.placed[c.id]);
            } else {
              _place(c.id, null);
            }
          } else {
            setState(() => _picked = _picked == c.id ? null : c.id);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const KidHint(Str.sceneSortHint),
        const SizedBox(height: 12),
        SceneArrangement(
          layout: null,
          children: <Widget>[
            for (final Choice c in widget.options)
              if (!widget.placed.containsKey(c.id)) _card(c, inBin: false),
          ],
        ),
        const SizedBox(height: 16),
        for (int i = 0; i < widget.scene.bins.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DragTarget<String>(
              onAcceptWithDetails: (DragTargetDetails<String> d) => _place(d.data, widget.scene.bins[i].id),
              builder: (BuildContext context, List<String?> over, List<dynamic> rejected) {
                final SceneBin bin = widget.scene.bins[i];
                return InkWell(
                  key: Key('bin-${bin.id}'),
                  onTap: _picked == null ? null : () => _place(_picked!, bin.id),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 120),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.tile(i).withValues(alpha: over.isEmpty ? 0.25 : 0.55),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.tile(i), width: 3),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(bin.label, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        SceneArrangement(
                          layout: null,
                          children: <Widget>[
                            for (final Choice c in widget.options)
                              if (widget.placed[c.id] == bin.id) _card(c, inBin: true),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
