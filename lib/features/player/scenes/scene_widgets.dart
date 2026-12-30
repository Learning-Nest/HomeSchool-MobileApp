import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/features/player/step_views/step_picture.dart';
import 'package:homeschooling/models/images.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// One tappable thing in a scene: its picture, if it has one and it loads, and always its name.
class SceneCard extends StatefulWidget {
  const SceneCard({
    super.key,
    required this.label,
    this.image,
    this.onTap,
    this.selected = false,
    this.badge,
    this.enter,
    this.motion,
    this.width = 104,
    this.fill,
    this.pictureHeight,
  });

  final String label;
  final ImageRef? image;
  final VoidCallback? onTap;
  final bool selected;

  /// A small number on the corner: the count so far, or which pair this is.
  final String? badge;
  final String? enter;
  final String? motion;
  final double width;
  final Color? fill;

  /// Set to make the picture smaller than the card's width would, so that more cards fit on the screen.
  final double? pictureHeight;

  @override
  State<SceneCard> createState() => _SceneCardState();
}

class _SceneCardState extends State<SceneCard> {
  int _taps = 0;

  void _tap() {
    kidTapFeedback();
    setState(() => _taps++);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final bool still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final ImageRef? image = widget.image;
    Widget card = Material(
      color: widget.fill ?? (widget.selected ? p.accent : p.glass(context)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: widget.selected ? p.tileText : kTileBorder, width: widget.selected ? 5 : 3),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onTap: widget.onTap == null ? null : _tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            // The border is thicker when picked; less padding keeps the card the same size.
            padding: EdgeInsets.all(widget.selected ? 6 : 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (image?.usable == true) ...<Widget>[
                  Alive(kind: AliveKind.float, amount: 0.4, phase: (widget.label.hashCode.abs() % 100) / 100, child: StepPicture(image: image, maxHeight: widget.pictureHeight ?? widget.width - 24, radius: 12, showAltWhenMissing: false)),
                  const SizedBox(height: 4),
                ],
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final String? badge = widget.badge;
    if (badge != null) {
      card = Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          card,
          Positioned(
            top: 4,
            right: 4,
            child: CircleAvatar(
              radius: 13,
              backgroundColor: p.tileText,
              child: Text(badge, style: TextStyle(color: p.paper, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      );
    }
    card = SizedBox(width: widget.width, child: Semantics(button: widget.onTap != null, selected: widget.selected, child: card));
    if (still) return card;
    if (widget.motion != null && _taps > 0) {
      card = TweenAnimationBuilder<double>(
        key: ValueKey<int>(_taps),
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 350),
        child: card,
        builder: (BuildContext context, double t, Widget? child) {
          final double swing = math.sin(t * math.pi);
          return switch (widget.motion) {
            'bounce' => Transform.translate(offset: Offset(0, -10 * swing), child: child),
            'wiggle' => Transform.rotate(angle: 0.08 * math.sin(t * math.pi * 4), child: child),
            'pulse' => Transform.scale(scale: 1 + 0.08 * swing, child: child),
            _ => child!,
          };
        },
      );
    }
    if (widget.enter != 'pop_in') return card;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      child: card,
      builder: (BuildContext context, double scale, Widget? child) => Transform.scale(scale: scale, child: child),
    );
  }
}

/// Cards in an arrangement: "row" keeps one line while every card has room, "grid" keeps fixed columns, and
/// "scatter" lets them wrap, lined up: staggered cards looked broken. Nothing is ever pushed off the screen.
class SceneArrangement extends StatelessWidget {
  const SceneArrangement({super.key, required this.layout, required this.children});

  final String? layout;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (layout == 'grid') return _grid(children.length <= 4 ? 2 : 3);
    if (layout != 'row') return _wrap();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) =>
          children.length * 90 - 10 <= box.maxWidth ? _line(children, children.length) : _wrap(),
    );
  }

  Widget _line(List<Widget> cards, int columns) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int i = 0; i < columns; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: i < cards.length ? Center(child: cards[i]) : const SizedBox.shrink()),
          ],
        ],
      );

  Widget _grid(int columns) => Column(
        children: <Widget>[
          for (int i = 0; i < children.length; i += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _line(children.skip(i).take(columns).toList(), columns),
            ),
        ],
      );

  Widget _wrap() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: children,
    );
  }
}

/// A card that can be dragged or tapped. Where the drop is [sideways] the drag starts at once and up-and-down
/// swipes still scroll the page; otherwise it starts after a short hold.
class SceneDraggable extends StatelessWidget {
  const SceneDraggable({super.key, required this.data, required this.child, this.sideways = false});

  final String data;
  final Widget child;
  final bool sideways;

  @override
  Widget build(BuildContext context) {
    if (sideways) {
      return Draggable<String>(
        data: data,
        affinity: Axis.horizontal,
        feedback: Material(color: Colors.transparent, child: child),
        childWhenDragging: Opacity(opacity: 0.35, child: child),
        child: child,
      );
    }
    return LongPressDraggable<String>(
      data: data,
      delay: const Duration(milliseconds: 150),
      feedback: Material(color: Colors.transparent, child: child),
      childWhenDragging: Opacity(opacity: 0.35, child: child),
      child: child,
    );
  }
}
