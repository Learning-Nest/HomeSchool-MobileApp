import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/step_scroll.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/features/player/step_views/step_picture.dart';
import 'package:homeschooling/models/images.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// The one picture the questions are all about, or null when they have none or different ones. Such a picture is
/// shown large, once: a thumbnail beside a clue is too small to count things in.
ImageRef? sharedPicture(List<ImageRef?> clues) {
  final List<ImageRef> usable = <ImageRef>[for (final ImageRef? i in clues) if (i != null && i.usable) i];
  if (usable.isEmpty) return null;
  return usable.every((ImageRef i) => i.asset?.sha256 == usable.first.asset?.sha256) ? usable.first : null;
}

/// `word_search`: tap the first letter of a word and then its last letter. One grid answers several short-answer
/// steps; each word's clue is that step's own question.
class WordSearchScene extends StatefulWidget {
  const WordSearchScene({
    super.key,
    required this.scene,
    required this.clues,
    required this.answers,
    required this.onFound,
    required this.onHint,
  });

  final Scene scene;

  /// The short-answer steps by id.
  final Map<String, ShortTextStep> clues;
  final Map<String, dynamic> answers;
  final void Function(String stepId, String word) onFound;

  /// Called when the child asks to be shown where a word starts.
  final VoidCallback onHint;

  @override
  State<WordSearchScene> createState() => _WordSearchSceneState();
}

class _WordSearchSceneState extends State<WordSearchScene> {
  Cell? _start;
  Cell? _shown;
  bool _miss = false;

  bool _found(SceneWord w) {
    final Object? value = widget.answers[w.stepId];
    return value is String && value.isNotEmpty;
  }

  void _tap(Cell cell) {
    final Cell? start = _start;
    if (start == null || start == cell) {
      setState(() {
        _start = start == null ? cell : null;
        _miss = false;
      });
      return;
    }
    final SceneWord? word = widget.scene.wordBetween(
      start,
      cell,
      <String>{for (final SceneWord w in widget.scene.words) if (_found(w)) w.stepId},
    );
    setState(() {
      _start = null;
      _shown = null;
      _miss = word == null;
    });
    if (word != null) widget.onFound(word.stepId, word.word);
  }

  void _showMe() {
    for (final SceneWord w in widget.scene.words) {
      if (_found(w)) continue;
      final List<Cell> cells = w.cells(widget.scene.grid);
      setState(() => _shown = cells.first);
      widget.onHint();
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final List<List<String>> grid = widget.scene.grid;
    final Map<Cell, int> done = <Cell, int>{};
    for (int i = 0; i < widget.scene.words.length; i++) {
      final SceneWord w = widget.scene.words[i];
      if (!_found(w)) continue;
      for (final Cell c in w.cells(grid)) {
        done[c] = i;
      }
    }
    final bool all = widget.scene.words.every(_found);
    final ImageRef? shared = sharedPicture(<ImageRef?>[for (final SceneWord w in widget.scene.words) widget.clues[w.stepId]?.image]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const KidHint(Str.sceneWordSearchHint),
        const SizedBox(height: 12),
        if (shared != null) ...<Widget>[
          Center(key: const Key('shared-picture'), child: Alive(kind: AliveKind.float, amount: 0.5, child: StepPicture(image: shared, maxHeight: 180))),
          const SizedBox(height: 8),
        ],
        for (final SceneWord w in widget.scene.words)
          _Clue(word: w, step: widget.clues[w.stepId], found: _found(w), showPicture: shared == null),
        const SizedBox(height: 12),
        // Sized to sit on the screen whole. Nothing above it changes size when a word is found, so it never moves.
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final double side = fittedCell(box.maxWidth, StepViewport.of(context), grid.length, grid.first.length);
            return Column(
              children: <Widget>[
                for (int r = 0; r < grid.length; r++)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (int c = 0; c < grid[r].length; c++)
                        SizedBox(
                          width: side,
                          height: side,
                          child: Padding(
                            padding: const EdgeInsets.all(1.5),
                            child: Material(
                              color: done.containsKey((row: r, col: c))
                                  ? p.tile(done[(row: r, col: c)]!)
                                  : (_start == (row: r, col: c) || _shown == (row: r, col: c) ? p.accent : p.glass(context)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(color: kTileBorder, width: 2),
                              ),
                              child: InkWell(
                                key: Key('cell-$r-$c'),
                                onTap: () => _tap((row: r, col: c)),
                                child: Center(
                                  child: FittedBox(
                                    child: Text(
                                      grid[r][c],
                                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
        if (widget.scene.words.any(_found)) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            key: const Key('found-words'),
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              for (int i = 0; i < widget.scene.words.length; i++)
                if (_found(widget.scene.words[i]))
                  Chip(
                    backgroundColor: p.tile(i),
                    visualDensity: VisualDensity.compact,
                    label: Text(widget.scene.words[i].word, style: TextStyle(color: p.tileText, fontWeight: FontWeight.w800)),
                  ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        if (_miss) const KidHint(Str.sceneTryAgain),
        if (all) const KidHint(Str.sceneAllFound),
        if (!all)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('show-me'),
              onPressed: _showMe,
              icon: const Icon(Icons.search_rounded),
              label: const Text(Str.sceneShowMe),
            ),
          ),
      ],
    );
  }
}

class _Clue extends StatelessWidget {
  const _Clue({required this.word, required this.step, required this.found, this.showPicture = true});

  final SceneWord word;
  final ShortTextStep? step;
  final bool found;
  final bool showPicture;

  @override
  Widget build(BuildContext context) {
    final String prompt = step?.prompt.trim() ?? '';
    // Without a question of its own, the word itself is what to look for. A found word is listed under the grid
    // instead of being added here, so that this line never grows.
    final String text = prompt.isEmpty ? word.word : prompt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Icon(
            found ? Icons.check_circle_rounded : Icons.circle_outlined,
            semanticLabel: found ? Str.sceneFound : Str.sceneNotFound,
          ),
          const SizedBox(width: 8),
          if (showPicture && step?.image?.usable == true) ...<Widget>[
            SizedBox(width: 56, child: StepPicture(image: step!.image, maxHeight: 56, radius: 10, showAltWhenMissing: false)),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }
}
