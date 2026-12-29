import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// How much height an exercise has on screen, so that pictures and grids can be sized to fit inside it.
class StepViewport extends InheritedWidget {
  const StepViewport({super.key, required this.height, required super.child});

  final double height;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StepViewport>()?.height ?? MediaQuery.sizeOf(context).height * 0.65;

  @override
  bool updateShouldNotify(StepViewport old) => old.height != height;
}

/// The picture height that lets [rows] cards sit one under another without scrolling. [overhead] is the room the
/// question and hint take, [chrome] what one card needs besides its picture.
double fittedPictureHeight(double viewport, int rows, {double overhead = 150, double chrome = 60}) {
  if (rows <= 0) return 108;
  return ((viewport - overhead) / rows - chrome).clamp(44.0, 108.0).toDouble();
}

/// The side of a square letter-grid cell: as wide as the width allows, but the whole grid takes no more than half
/// of the exercise area.
double fittedCell(double width, double viewport, int rows, int columns) {
  if (rows <= 0 || columns <= 0) return 0;
  return math.min(width / columns, math.max(34.0, viewport * 0.5 / rows));
}

/// The scrolling exercise area of the player. A child does not know to scroll, so while something is still hidden
/// below it shows a scroll bar and a "More below" label.
class StepScroll extends StatefulWidget {
  const StepScroll({super.key, required this.child, this.revealEnd = false});

  final Widget child;

  /// Set while the right/wrong banner is up. If the exercise fitted before the banner took its room, it is scrolled
  /// so that the bottom (the answer just given) is not left cut off.
  final bool revealEnd;

  @override
  State<StepScroll> createState() => _StepScrollState();
}

class _StepScrollState extends State<StepScroll> {
  final ScrollController _controller = ScrollController();
  bool _more = false;
  bool _fitted = true;

  @override
  void didUpdateWidget(StepScroll old) {
    super.didUpdateWidget(old);
    if (widget.revealEnd && !old.revealEnd && _fitted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_controller.hasClients) return;
        final double end = _controller.position.maxScrollExtent;
        if (end > 0) _controller.animateTo(end, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetrics m) {
    final bool more = m.extentAfter > 8;
    final bool fitted = m.maxScrollExtent <= 8;
    if (more == _more && fitted == _fitted) return false;
    // Metrics can change during layout, so the label is updated after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _more = more;
        _fitted = fitted;
      });
    });
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) => Stack(
        fit: StackFit.expand,
        children: <Widget>[
          NotificationListener<ScrollMetricsNotification>(
            onNotification: (ScrollMetricsNotification n) => _onMetrics(n.metrics),
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (ScrollUpdateNotification n) => _onMetrics(n.metrics),
              child: Scrollbar(
                controller: _controller,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _controller,
                  padding: const EdgeInsets.all(20),
                  child: StepViewport(height: box.maxHeight - 40, child: widget.child),
                ),
              ),
            ),
          ),
          if (_more)
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              // Only a sign: touches go through to whatever is underneath.
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    key: const ValueKey<String>('more-below'),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(color: p.tileText, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.keyboard_arrow_down_rounded, color: p.paper),
                        const SizedBox(width: 4),
                        Text(Str.moreBelow, style: TextStyle(color: p.paper, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
