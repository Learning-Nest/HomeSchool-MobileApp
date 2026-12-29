import 'dart:math';

import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/scenes/scene_widgets.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';

/// `put_in_order`: numbered boxes to fill. Tap a card to put it in the next empty box, or drag it onto any box.
/// Tap a filled box to take its card back. On a number line the boxes run between two named ends.
class OrderScene extends StatefulWidget {
  const OrderScene({super.key, required this.scene, required this.items, required this.slots, required this.onChanged});

  final Scene scene;

  /// The server sends these in the correct order, so they are shuffled for display.
  final List<Choice> items;

  /// The item id in each box, or null while the box is empty.
  final List<String?> slots;
  final ValueChanged<List<String?>> onChanged;

  @override
  State<OrderScene> createState() => _OrderSceneState();
}

class _OrderSceneState extends State<OrderScene> {
  late final List<Choice> _shown = _shuffled();

  List<Choice> _shuffled() {
    final List<Choice> out = List<Choice>.of(widget.items)..shuffle(Random());
    bool same = out.length > 1;
    for (int i = 0; same && i < out.length; i++) {
      same = out[i].id == widget.items[i].id;
    }
    // Never start with the answer on show.
    if (same) out.add(out.removeAt(0));
    return out;
  }

  /// Puts [id] in box [slot]. A card already there goes to where [id] came from, or back to the pile.
  void _place(String id, int slot) {
    final List<String?> next = List<String?>.of(widget.slots);
    final int from = next.indexOf(id);
    if (from == slot) return;
    if (from >= 0) next[from] = next[slot];
    next[slot] = id;
    widget.onChanged(next);
  }

  void _takeBack(int slot) => widget.onChanged(List<String?>.of(widget.slots)..[slot] = null);

  Widget _card(Choice c, {Key? key, VoidCallback? onTap, String? badge}) => SceneCard(
        key: key,
        label: c.label,
        image: widget.scene.actorFor('draggable', c.id)?.image ?? c.image,
        motion: widget.scene.onTap,
        width: 92,
        badge: badge,
        onTap: onTap,
      );

  Widget _slot(int i) {
    final String? id = widget.slots[i];
    final Choice? inside = id == null ? null : widget.items.firstWhere((Choice c) => c.id == id);
    return DragTarget<String>(
      key: Key('slot-$i'),
      onAcceptWithDetails: (DragTargetDetails<String> d) => _place(d.data, i),
      builder: (BuildContext context, List<String?> over, List<dynamic> rejected) {
        if (inside != null) {
          return SceneDraggable(
            data: inside.id,
            child: _card(inside, key: Key('placed-${inside.id}'), badge: '${i + 1}', onTap: () => _takeBack(i)),
          );
        }
        return Container(
          width: 92,
          height: 92,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kTileBorder, width: over.isNotEmpty ? 6 : 3),
          ),
          child: Text('${i + 1}', style: Theme.of(context).textTheme.headlineMedium),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final SceneLine? line = widget.scene.layout == 'number_line' ? widget.scene.line : null;
    final List<Choice> left = _shown.where((Choice c) => !widget.slots.contains(c.id)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const KidHint(Str.sceneOrderHint),
        const SizedBox(height: 12),
        if (widget.scene.layout == 'number_line') ...<Widget>[
          Row(
            children: <Widget>[
              if (line != null) Flexible(child: Text(line.start, style: Theme.of(context).textTheme.titleMedium)),
              const Expanded(flex: 2, child: Divider(thickness: 4, indent: 8)),
              const Icon(Icons.arrow_forward_rounded),
              const SizedBox(width: 8),
              if (line != null) Flexible(child: Text(line.end, style: Theme.of(context).textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[for (int i = 0; i < widget.slots.length; i++) _slot(i)],
        ),
        const SizedBox(height: 20),
        SceneArrangement(
          layout: widget.scene.layout,
          children: <Widget>[
            for (final Choice c in left)
              SceneDraggable(
                data: c.id,
                child: _card(
                  c,
                  key: Key('card-${c.id}'),
                  onTap: () {
                    final int slot = widget.slots.indexOf(null);
                    if (slot >= 0) _place(c.id, slot);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}
