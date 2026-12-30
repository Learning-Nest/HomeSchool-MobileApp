import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/features/player/step_views/step_picture.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// `tap_to_learn`: a picture (a neighbourhood, say) with stickers on it. Tapping a sticker shows what it is below.
/// Nothing is answered; the child can move on after the first tap, and a counter shows how many are found.
class ExploreScene extends StatelessWidget {
  const ExploreScene({super.key, required this.scene, required this.tapped, required this.onTapped});

  final Scene scene;

  /// Sticker ids in the order they were tapped; the last one is on show.
  final List<String> tapped;
  final ValueChanged<List<String>> onTapped;

  void _tap(String id) {
    kidTapFeedback();
    onTapped(<String>[...tapped.where((String t) => t != id), id]);
  }

  @override
  Widget build(BuildContext context) {
    final List<SceneActor> stickers = scene.role('sticker');
    final String? currentId = tapped.isEmpty ? null : tapped.last;
    SceneActor? current;
    for (final SceneActor a in stickers) {
      if (a.id == currentId) current = a;
    }
    final int found = stickers.where((SceneActor a) => tapped.contains(a.id)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _TapPrompt(found: found, total: stickers.length),
        const SizedBox(height: 12),
        _Stage(scene: scene, stickers: stickers, tapped: tapped, currentId: currentId, onTap: _tap),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: current == null
              ? const _InfoEmpty(key: ValueKey<String>('learn-empty'))
              : _InfoCard(key: ValueKey<String>('learn-info-${current.id}'), actor: current),
        ),
      ],
    );
  }
}

/// The line that asks the child to tap, with a hand that points and a count of what is found.
class _TapPrompt extends StatelessWidget {
  const _TapPrompt({required this.found, required this.total});

  final int found;
  final int total;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final bool all = total > 0 && found >= total;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey<String>('learn-prompt'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: <Widget>[
            ExcludeSemantics(
              child: Alive(
                kind: AliveKind.bounce,
                amount: 0.6,
                period: const Duration(milliseconds: 1400),
                child: Text(all ? '\u{1F389}' : '\u{1F446}', style: const TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                all ? Str.sceneLearnAll : Str.sceneLearnHint,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Str.sceneLearnFound(found, total),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.scene,
    required this.stickers,
    required this.tapped,
    required this.currentId,
    required this.onTap,
  });

  final Scene scene;
  final List<SceneActor> stickers;
  final List<String> tapped;
  final String? currentId;
  final ValueChanged<String> onTap;

  /// Where the middle of sticker [i] goes, as fractions of the stage. Stickers the author did not place are
  /// spread evenly.
  (double, double) _spot(int i) {
    final SceneActor a = stickers[i];
    if (a.x != null && a.y != null) return (a.x!.clamp(0.0, 1.0), a.y!.clamp(0.0, 1.0));
    final int n = stickers.length;
    final int cols = n <= 4 ? 2 : 3;
    final int rows = (n / cols).ceil();
    return (((i % cols) + 0.5) / cols, ((i ~/ cols) + 0.5) / rows);
  }

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final double ratio = math.min(math.max(scene.background?.asset?.aspectRatio ?? 4 / 3, 0.8), 2.0);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double w = constraints.maxWidth;
        final double h = w / ratio;
        final double size = math.min(math.max(w * 0.24, 64.0), 96.0);
        return Container(
          key: const ValueKey<String>('learn-stage'),
          height: h,
          decoration: BoxDecoration(
            color: p.glass(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kTileBorder, width: 3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              children: <Widget>[
                if (scene.background?.usable == true)
                  Positioned.fill(
                    child: Center(
                      child: StepPicture(image: scene.background, maxHeight: h, radius: 0, showAltWhenMissing: false),
                    ),
                  ),
                for (int i = 0; i < stickers.length; i++)
                  Positioned(
                    left: (_spot(i).$1 * w - size / 2).clamp(0.0, math.max(0.0, w - size)),
                    top: (_spot(i).$2 * h - size / 2).clamp(0.0, math.max(0.0, h - size)),
                    width: size,
                    height: size,
                    child: _Sticker(
                      key: Key('learn-${stickers[i].id}'),
                      actor: stickers[i],
                      visited: tapped.contains(stickers[i].id),
                      selected: stickers[i].id == currentId,
                      phase: i / math.max(1, stickers.length),
                      onTap: () => onTap(stickers[i].id),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({
    super.key,
    required this.actor,
    required this.visited,
    required this.selected,
    required this.phase,
    required this.onTap,
  });

  final SceneActor actor;
  final bool visited;
  final bool selected;
  final double phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final bool hasPicture = actor.image?.usable == true;
    return Semantics(
      button: true,
      selected: selected,
      label: actor.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.15 : 1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          // Stickers not yet tapped pulse, to say "tap me"; tapped ones just float.
          child: Alive(
            kind: visited ? AliveKind.float : AliveKind.pulse,
            phase: phase,
            amount: visited ? 0.4 : 1.2,
            period: const Duration(milliseconds: 1800),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: selected ? p.accent : Colors.white.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? p.tileText : Colors.white, width: selected ? 4 : 3),
                    ),
                    child: Center(
                      child: hasPicture
                          ? StepPicture(image: actor.image, maxHeight: 80, radius: 8, showAltWhenMissing: false)
                          : FittedBox(
                              child: Text(
                                actor.label,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: p.tileText, fontWeight: FontWeight.w800),
                              ),
                            ),
                    ),
                  ),
                ),
                if (visited)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: const Color(0xFF1B7F3A),
                      child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoEmpty extends StatelessWidget {
  const _InfoEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.glass(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kTileBorder, width: 3),
      ),
      child: OnPaper(
        child: Text(
          Str.sceneLearnEmpty,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({super.key, required this.actor});

  final SceneActor actor;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.accent, width: 4),
      ),
      child: OnPaper(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (actor.image?.usable == true) ...<Widget>[
              SizedBox(
                width: 88,
                child: StepPicture(image: actor.image, maxHeight: 88, radius: 12, showAltWhenMissing: false),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(actor.label, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(actor.info ?? '', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
