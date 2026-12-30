import 'package:homeschooling/models/images.dart';
import 'package:homeschooling/models/json.dart';

/// `scene` on a step (api-contracts/docs/activity-format-v2.md, "Interactive scenes"): how to show it with things
/// to tap and drag. The answer keeps the step's own format. Anything this version cannot draw parses to null, and
/// the ordinary step is shown instead, so a child can always finish.
enum SceneTemplate {
  countAndTap('count_and_tap'),
  tapToChoose('tap_to_choose'),
  pickAll('pick_all'),
  dragToTarget('drag_to_target'),
  sortIntoGroups('sort_into_groups'),
  putInOrder('put_in_order'),
  storyMath('story_math'),
  wordSearch('word_search'),
  tapToLearn('tap_to_learn');

  const SceneTemplate(this.wire);

  final String wire;
}

/// Most copies of one picture that fit on a screen.
const int kSceneMaxCount = 12;

/// Most stickers a tap_to_learn scene can hold.
const int kSceneMaxStickers = 8;

/// Most cards an ordering scene, and most pictures a story, can show.
const int kSceneMaxOrderItems = 8;
const int kSceneMaxStoryPictures = 24;

/// What a `story_math` scene does with its pictures: put groups together, take some away, or show equal groups.
class SceneStory {
  const SceneStory({required this.operation, this.take, this.groups});

  /// add, take_away or equal_groups.
  final String operation;
  final int? take;
  final int? groups;
}

/// What the two ends of a number line mean.
typedef SceneLine = ({String start, String end});

class SceneActor {
  const SceneActor({required this.id, required this.role, required this.label, this.ref, this.count, this.image, this.info, this.x, this.y});

  final String id;

  /// counted, choice, draggable, target or decoration.
  final String role;
  final String label;

  /// The option or pair-side id this actor stands for.
  final String? ref;
  final int? count;
  final ImageRef? image;

  /// What a tap_to_learn sticker tells the child.
  final String? info;

  /// Where a tap_to_learn sticker sits, as fractions (0 to 1) of the scene's width and height.
  final double? x;
  final double? y;
}

class SceneBin {
  const SceneBin(this.id, this.label);

  final String id;
  final String label;
}

/// A square of the word-search grid.
typedef Cell = ({int row, int col});

class SceneWord {
  const SceneWord({required this.stepId, required this.word, required this.row, required this.col, required this.direction});

  final String stepId;
  final String word;
  final int row;
  final int col;

  /// right, down or down_right.
  final String direction;

  int get _dRow => direction == 'right' ? 0 : 1;
  int get _dCol => direction == 'down' ? 0 : 1;

  /// The squares that spell the word, or empty when the grid does not spell it there.
  List<Cell> cells(List<List<String>> grid) {
    final String target = word.trim().toLowerCase();
    final List<Cell> out = <Cell>[];
    String built = '';
    int r = row;
    int c = col;
    while (r >= 0 && c >= 0 && r < grid.length && c < grid[r].length) {
      built += grid[r][c].trim().toLowerCase();
      out.add((row: r, col: c));
      if (built == target) return out;
      if (!target.startsWith(built)) break;
      r += _dRow;
      c += _dCol;
    }
    return const <Cell>[];
  }
}

class Scene {
  const Scene({
    required this.template,
    this.layout,
    this.background,
    this.actors = const <SceneActor>[],
    this.bins = const <SceneBin>[],
    this.selectBin,
    this.grid = const <List<String>>[],
    this.words = const <SceneWord>[],
    this.line,
    this.story,
    this.enter,
    this.onTap,
  });

  final SceneTemplate template;
  final String? layout;
  final ImageRef? background;
  final List<SceneActor> actors;
  final List<SceneBin> bins;

  /// The bin whose contents are the step's answer.
  final String? selectBin;
  final List<List<String>> grid;
  final List<SceneWord> words;
  final SceneLine? line;
  final SceneStory? story;

  /// Entrance animation: pop_in or none.
  final String? enter;

  /// Animation when a card is tapped: bounce, wiggle, pulse or none.
  final String? onTap;

  List<SceneActor> role(String name) => actors.where((SceneActor a) => a.role == name).toList();

  /// The actor that stands for [ref] in [roleName].
  SceneActor? actorFor(String roleName, String ref) {
    for (final SceneActor a in actors) {
      if (a.role == roleName && a.ref == ref) return a;
    }
    return null;
  }

  /// Every picture the scene uses.
  Iterable<ImageRef> get images sync* {
    if (background != null) yield background!;
    for (final SceneActor a in actors) {
      if (a.image != null) yield a.image!;
    }
  }

  static Scene? tryParse(Object? value, [Map<String, ImageAsset> manifest = const <String, ImageAsset>{}]) {
    if (value is! Map) return null;
    try {
      final Map<String, dynamic> j = asJsonMap(value);
      if (optInt(j, 'scene_version') != 1) return null;
      final String? name = optString(j, 'template');
      SceneTemplate? template;
      for (final SceneTemplate t in SceneTemplate.values) {
        if (t.wire == name) template = t;
      }
      if (template == null) return null;
      final Object? background = j['background'];
      final Object? motions = j['motions'];
      final Object? grid = j['grid'];
      final Object? cells = grid is Map ? grid['cells'] : null;
      final Object? line = j['line'];
      final Object? story = j['story'];
      return Scene(
        line: line is Map && line['start'] is String && line['end'] is String
            ? (start: line['start'] as String, end: line['end'] as String)
            : null,
        story: story is Map && story['operation'] is String
            ? SceneStory(
                operation: story['operation'] as String,
                take: story['take'] is int ? story['take'] as int : null,
                groups: story['groups'] is int ? story['groups'] as int : null,
              )
            : null,
        template: template,
        layout: optString(j, 'layout'),
        background: background is Map ? ImageRef.tryParse(background['image'], manifest) : null,
        actors: mapList<SceneActor>(
          j['actors'],
          (Map<String, dynamic> a) => SceneActor(
            id: reqString(a, 'id'),
            role: reqString(a, 'role'),
            label: optString(a, 'label') ?? '',
            ref: optString(a, 'ref'),
            count: optInt(a, 'count'),
            image: ImageRef.tryParse(a['image'], manifest),
            info: optString(a, 'info'),
            x: optDouble(a, 'x'),
            y: optDouble(a, 'y'),
          ),
        ),
        bins: mapList<SceneBin>(j['bins'], (Map<String, dynamic> b) => SceneBin(reqString(b, 'id'), optString(b, 'label') ?? '')),
        selectBin: optString(j, 'select_bin'),
        grid: cells is List
            ? <List<String>>[
                for (final Object? row in cells)
                  if (row is List) <String>[for (final Object? c in row) c is String ? c : ''],
              ]
            : const <List<String>>[],
        words: mapList<SceneWord>(
          j['words'],
          (Map<String, dynamic> w) => SceneWord(
            stepId: reqString(w, 'step_id'),
            word: reqString(w, 'word'),
            row: optInt(w, 'row') ?? -1,
            col: optInt(w, 'col') ?? -1,
            direction: reqString(w, 'direction'),
          ),
        ),
        enter: motions is Map && motions['enter'] is String ? motions['enter'] as String : null,
        onTap: motions is Map && motions['on_tap'] is String ? motions['on_tap'] as String : null,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// How many pictures each group of a story shows: one list entry per group on screen. Empty when the story
  /// cannot be drawn.
  List<SceneActor> get storyGroups {
    final SceneStory? s = story;
    final List<SceneActor> counted = role('counted');
    if (s == null || counted.any((SceneActor a) => (a.count ?? 0) < 1 || a.count! > kSceneMaxCount)) {
      return const <SceneActor>[];
    }
    final List<SceneActor> groups = switch (s.operation) {
      'add' when counted.length >= 2 && counted.length <= 3 => counted,
      'take_away' when counted.length == 1 && (s.take ?? 0) >= 1 && s.take! <= counted.single.count! => counted,
      'equal_groups' when counted.length == 1 && (s.groups ?? 0) >= 2 && s.groups! <= 6 =>
        List<SceneActor>.filled(s.groups!, counted.single),
      _ => const <SceneActor>[],
    };
    return storyPictures(groups) <= kSceneMaxStoryPictures ? groups : const <SceneActor>[];
  }

  static int storyPictures(List<SceneActor> groups) => groups.fold(0, (int n, SceneActor a) => n + a.count!);

  /// True when the scene agrees with its step, so that every answer the step allows can be given through it.
  bool fits(
    String stepType, {
    required String stepId,
    List<String> optionIds = const <String>[],
    List<String> leftIds = const <String>[],
    List<String> rightIds = const <String>[],
    List<String> itemIds = const <String>[],
  }) {
    bool covers(String roleName, List<String> ids) {
      final List<String?> refs = role(roleName).map((SceneActor a) => a.ref).toList();
      return ids.isNotEmpty && refs.length == ids.length && refs.toSet().length == ids.length && ids.every(refs.contains);
    }

    switch (template) {
      case SceneTemplate.countAndTap:
        final List<SceneActor> counted = role('counted');
        if (stepType != 'numeric_input' || counted.length != 1) return false;
        final int count = counted.single.count ?? 0;
        return count >= 1 && count <= kSceneMaxCount;
      case SceneTemplate.tapToChoose:
        return stepType == 'single_choice' && covers('choice', optionIds);
      case SceneTemplate.pickAll:
        return stepType == 'multi_choice' && covers('choice', optionIds);
      case SceneTemplate.sortIntoGroups:
        return stepType == 'multi_choice' &&
            covers('draggable', optionIds) &&
            bins.length == 2 &&
            bins[0].id != bins[1].id &&
            bins.any((SceneBin b) => b.id == selectBin);
      case SceneTemplate.dragToTarget:
        return stepType == 'match_pairs' && covers('draggable', leftIds) && covers('target', rightIds);
      case SceneTemplate.putInOrder:
        return stepType == 'sequence_order' && itemIds.length <= kSceneMaxOrderItems && covers('draggable', itemIds);
      case SceneTemplate.storyMath:
        return stepType == 'numeric_input' && storyGroups.isNotEmpty;
      case SceneTemplate.tapToLearn:
        final List<SceneActor> stickers = role('sticker');
        return stepType == 'instruction' &&
            stickers.length >= 2 &&
            stickers.length <= kSceneMaxStickers &&
            stickers.map((SceneActor a) => a.id).toSet().length == stickers.length &&
            stickers.every((SceneActor a) => a.label.trim().isNotEmpty && (a.info?.trim().isNotEmpty ?? false));
      case SceneTemplate.wordSearch:
        return stepType == 'short_text' &&
            grid.isNotEmpty &&
            grid.first.isNotEmpty &&
            grid.every((List<String> row) => row.length == grid.first.length) &&
            words.any((SceneWord w) => w.stepId == stepId) &&
            words.map((SceneWord w) => w.stepId).toSet().length == words.length &&
            words.every((SceneWord w) => w.cells(grid).isNotEmpty);
    }
  }

  /// The word, not yet found, that runs between two tapped squares (in either order).
  SceneWord? wordBetween(Cell a, Cell b, Set<String> foundStepIds) {
    final bool aFirst = a.row < b.row || (a.row == b.row && a.col <= b.col);
    final Cell start = aFirst ? a : b;
    final Cell end = aFirst ? b : a;
    final int dr = end.row - start.row;
    final int dc = end.col - start.col;
    final String direction;
    if (dr == 0 && dc > 0) {
      direction = 'right';
    } else if (dc == 0 && dr > 0) {
      direction = 'down';
    } else if (dr == dc && dr > 0) {
      direction = 'down_right';
    } else {
      return null;
    }
    // Any place in the grid that spells a hidden word counts, not only where the author put it.
    for (final SceneWord w in words) {
      if (foundStepIds.contains(w.stepId)) continue;
      final List<Cell> cells =
          SceneWord(stepId: w.stepId, word: w.word, row: start.row, col: start.col, direction: direction).cells(grid);
      if (cells.isNotEmpty && cells.last == end) return w;
    }
    return null;
  }
}

/// The multi_choice answer of a sorting scene: the items dropped in the chosen bin, in option order.
List<String> sortAnswer(List<String> optionIds, Map<String, String> placed, String selectBin) =>
    <String>[for (final String id in optionIds) if (placed[id] == selectBin) id];

/// The match_pairs answer after [left] is put on [right]: each side is used at most once.
List<List<String>> pairAnswer(List<List<String>> answer, String left, String right) => <List<String>>[
      for (final List<String> p in answer)
        if (p[0] != left && p[1] != right) p,
      <String>[left, right],
    ];

/// True once the child has done enough in [scene] to move on.
bool sceneAnswered(Scene scene, {required String stepId, required Map<String, dynamic> answers, Object? memory}) {
  final Object? value = answers[stepId];
  switch (scene.template) {
    case SceneTemplate.countAndTap:
      return value is num;
    case SceneTemplate.tapToChoose:
      return value is String && value.isNotEmpty;
    case SceneTemplate.pickAll:
      return value is List && value.isNotEmpty;
    case SceneTemplate.dragToTarget:
      return value is List && value.length == scene.role('draggable').length;
    case SceneTemplate.sortIntoGroups:
      // Every item has been put somewhere; the chosen group may rightly be empty.
      return value is List && memory is Map && scene.role('draggable').every((SceneActor a) => memory.containsKey(a.ref));
    case SceneTemplate.putInOrder:
      return value is List && value.length == scene.role('draggable').length;
    case SceneTemplate.storyMath:
      return value is num;
    case SceneTemplate.tapToLearn:
      // Nothing is answered; one tap is enough to move on.
      return memory is List && memory.isNotEmpty;
    case SceneTemplate.wordSearch:
      return scene.words.every((SceneWord w) {
        final Object? found = answers[w.stepId];
        return found is String && found.isNotEmpty;
      });
  }
}
