import 'package:homeschooling/models/answer_check.dart';
import 'package:homeschooling/models/images.dart';
import 'package:homeschooling/models/json.dart';
import 'package:homeschooling/models/scene.dart';

/// One option / item / pair member of a step: `{id, label, image?}`. The label is always there; the picture is
/// extra, so a picture that cannot be loaded never leaves the child without an answer to tap.
class Choice {
  const Choice(this.id, this.label, {this.image});

  final String id;
  final String label;
  final ImageRef? image;

  factory Choice.fromJson(Map<String, dynamic> j, [Map<String, ImageAsset> manifest = const <String, ImageAsset>{}]) =>
      Choice(reqString(j, 'id'), optString(j, 'label') ?? '', image: ImageRef.tryParse(j['image'], manifest));
}

List<Choice> _choices(Object? value, Map<String, ImageAsset> manifest) =>
    mapList<Choice>(value, (Map<String, dynamic> j) => Choice.fromJson(j, manifest));

/// A step of an activity definition (schemas/activity-content.schema.json). The server never sends a readable answer
/// key; [ActivityDefinition.checks] holds the scrambled one used for instant right or wrong.
sealed class ActivityStep {
  const ActivityStep({required this.id, required this.type, this.hint, this.image, this.scene});

  final String id;
  final String type;
  final String? hint;

  /// An optional picture that goes with the prompt.
  final ImageRef? image;

  /// How to show the step with things to tap and drag, when this app can; otherwise null.
  final Scene? scene;

  /// True when the child gives an answer that is sent to the server.
  bool get takesAnswer => false;

  /// False for steps that are never shown to the child (parent_checklist and unknown future types).
  bool get childVisible => true;

  /// [manifest] is the definition's `images` list by asset id; steps parsed without it simply have no pictures.
  factory ActivityStep.fromJson(Map<String, dynamic> j, [Map<String, ImageAsset> manifest = const <String, ImageAsset>{}]) {
    final String id = reqString(j, 'id');
    final String type = reqString(j, 'type');
    final String? hint = optString(j, 'hint');
    final ImageRef? image = ImageRef.tryParse(j['image'], manifest);
    final String prompt = optString(j, 'prompt') ?? '';
    final Scene? parsed = Scene.tryParse(j['scene'], manifest);
    // A scene that does not agree with its step is ignored, so the child gets the ordinary step.
    Scene? sceneFor({List<Choice> options = const <Choice>[], List<Choice> left = const <Choice>[], List<Choice> right = const <Choice>[], List<Choice> items = const <Choice>[]}) {
      if (parsed == null) return null;
      List<String> ids(List<Choice> list) => list.map((Choice c) => c.id).toList();
      return parsed.fits(type, stepId: id, optionIds: ids(options), leftIds: ids(left), rightIds: ids(right), itemIds: ids(items))
          ? parsed
          : null;
    }
    switch (type) {
      case 'instruction':
        return InstructionStep(id: id, hint: hint, image: image, scene: sceneFor(), text: optString(j, 'text') ?? '');
      case 'media_prompt':
        return MediaPromptStep(
            id: id, hint: hint, image: image, caption: optString(j, 'caption') ?? '', altText: optString(j, 'alt_text') ?? '');
      case 'single_choice':
        final List<Choice> options = _choices(j['options'], manifest);
        return SingleChoiceStep(
            id: id, hint: hint, image: image, scene: sceneFor(options: options), prompt: prompt, options: options);
      case 'multi_choice':
        final List<Choice> options = _choices(j['options'], manifest);
        return MultiChoiceStep(
            id: id, hint: hint, image: image, scene: sceneFor(options: options), prompt: prompt, options: options);
      case 'numeric_input':
        return NumericInputStep(id: id, hint: hint, image: image, scene: sceneFor(), prompt: prompt);
      case 'short_text':
        return ShortTextStep(
            id: id, hint: hint, image: image, scene: sceneFor(), prompt: prompt, maxLen: optInt(j, 'max_len') ?? 200);
      case 'sequence_order':
        final List<Choice> items = _choices(j['items'], manifest);
        return SequenceOrderStep(
            id: id, hint: hint, image: image, scene: sceneFor(items: items), prompt: prompt, items: items);
      case 'match_pairs':
        final List<Choice> left = _choices(j['left'], manifest);
        final List<Choice> right = _choices(j['right'], manifest);
        return MatchPairsStep(
            id: id, hint: hint, image: image, scene: sceneFor(left: left, right: right), prompt: prompt, left: left, right: right);
      case 'timer_task':
        return TimerTaskStep(
          id: id,
          hint: hint, image: image,
          prompt: prompt,
          durationSec: optInt(j, 'duration_sec') ?? 60,
          checklist: stringList(j, 'checklist'),
        );
      case 'reflection':
        return ReflectionStep(id: id, hint: hint, image: image, prompt: prompt, emojiOptions: stringList(j, 'emoji_options'));
      case 'audio_record':
      case 'photo_evidence':
        return CaptureStep(id: id, type: type, hint: hint, image: image, prompt: prompt, optional: boolOr(j, 'optional'));
      case 'parent_checklist':
        return ParentChecklistStep(
          id: id,
          hint: hint, image: image,
          prompt: prompt,
          skillCode: optString(j, 'skill_code') ?? '',
        );
      default:
        return UnknownStep(id: id, type: type);
    }
  }
}

final class InstructionStep extends ActivityStep {
  const InstructionStep({required super.id, super.hint, super.image, super.scene, required this.text}) : super(type: 'instruction');

  final String text;
}

final class MediaPromptStep extends ActivityStep {
  const MediaPromptStep({required super.id, super.hint, super.image, required this.caption, required this.altText}) : super(type: 'media_prompt');

  final String caption;
  final String altText;
}

final class SingleChoiceStep extends ActivityStep {
  const SingleChoiceStep({required super.id, super.hint, super.image, super.scene, required this.prompt, required this.options}) : super(type: 'single_choice');

  final String prompt;
  final List<Choice> options;

  @override
  bool get takesAnswer => true;
}

final class MultiChoiceStep extends ActivityStep {
  const MultiChoiceStep({required super.id, super.hint, super.image, super.scene, required this.prompt, required this.options}) : super(type: 'multi_choice');

  final String prompt;
  final List<Choice> options;

  @override
  bool get takesAnswer => true;
}

final class NumericInputStep extends ActivityStep {
  const NumericInputStep({required super.id, super.hint, super.image, super.scene, required this.prompt}) : super(type: 'numeric_input');

  final String prompt;

  @override
  bool get takesAnswer => true;
}

final class ShortTextStep extends ActivityStep {
  const ShortTextStep({required super.id, super.hint, super.image, super.scene, required this.prompt, required this.maxLen}) : super(type: 'short_text');

  final String prompt;
  final int maxLen;

  @override
  bool get takesAnswer => true;
}

final class SequenceOrderStep extends ActivityStep {
  const SequenceOrderStep({required super.id, super.hint, super.image, super.scene, required this.prompt, required this.items}) : super(type: 'sequence_order');

  final String prompt;

  /// Items as delivered by the server. The player shuffles them for display.
  final List<Choice> items;

  @override
  bool get takesAnswer => true;
}

final class MatchPairsStep extends ActivityStep {
  const MatchPairsStep({
    required super.id,
    super.hint,
    super.image,
    super.scene, required this.prompt,
    required this.left,
    required this.right,
  }) : super(type: 'match_pairs');

  final String prompt;
  final List<Choice> left;
  final List<Choice> right;

  @override
  bool get takesAnswer => true;
}

final class TimerTaskStep extends ActivityStep {
  const TimerTaskStep({
    required super.id,
    super.hint,
    super.image,
    required this.prompt,
    required this.durationSec,
    required this.checklist,
  }) : super(type: 'timer_task');

  final String prompt;
  final int durationSec;
  final List<String> checklist;

  @override
  bool get takesAnswer => true;
}

final class ReflectionStep extends ActivityStep {
  const ReflectionStep({required super.id, super.hint, super.image, required this.prompt, required this.emojiOptions}) : super(type: 'reflection');

  final String prompt;
  final List<String> emojiOptions;

  @override
  bool get takesAnswer => true;
}

/// audio_record and photo_evidence: MVP asks the child to do it with a grown-up (nothing is recorded by the app).
final class CaptureStep extends ActivityStep {
  const CaptureStep({
    required super.id,
    required super.type,
    super.hint,
    super.image,
    required this.prompt,
    required this.optional,
  });

  final String prompt;
  final bool optional;
}

final class ParentChecklistStep extends ActivityStep {
  const ParentChecklistStep({required super.id, super.hint, super.image, required this.prompt, required this.skillCode}) : super(type: 'parent_checklist');

  final String prompt;
  final String skillCode;

  @override
  bool get childVisible => false;
}

/// A step type this app version does not know: skipped in the child flow instead of crashing.
final class UnknownStep extends ActivityStep {
  const UnknownStep({required super.id, required super.type});

  @override
  bool get childVisible => false;
}

class ActivityDefinition {
  const ActivityDefinition({
    required this.slug,
    required this.title,
    required this.steps,
    this.summary,
    this.subject = '',
    this.durationMin = 0,
    this.materials = const <String>[],
    this.skills = const <String>[],
    this.images = const <String, ImageAsset>{},
    this.checks = const <String, AnswerCheck>{},
  });

  final String slug;
  final String title;
  final String? summary;
  final String subject;
  final int durationMin;
  final List<String> materials;
  final List<String> skills;
  final List<ActivityStep> steps;

  /// The `images` manifest by asset id: where to download every picture the steps use.
  final Map<String, ImageAsset> images;

  /// By step id, for the steps the child is told right or wrong about.
  final Map<String, AnswerCheck> checks;

  /// Steps the child sees, in order.
  List<ActivityStep> get childSteps => steps.where((ActivityStep s) => s.childVisible).toList();

  /// The screens of the player: [childSteps] without those whose answer is collected by another step's word search.
  List<ActivityStep> get playSteps {
    final Set<String> covered = <String>{
      for (final ActivityStep s in childSteps)
        if (s.scene?.template == SceneTemplate.wordSearch)
          for (final SceneWord w in s.scene!.words)
            if (w.stepId != s.id) w.stepId,
    };
    return childSteps.where((ActivityStep s) => !covered.contains(s.id)).toList();
  }

  /// Steps a parent rates after the session.
  List<ParentChecklistStep> get checklistSteps => steps.whereType<ParentChecklistStep>().toList();

  factory ActivityDefinition.fromJson(Map<String, dynamic> j) {
    final Map<String, ImageAsset> manifest = parseImageManifest(j['images']);
    return ActivityDefinition(
      slug: optString(j, 'slug') ?? '',
      title: optString(j, 'title') ?? '',
      summary: optString(j, 'summary'),
      subject: optString(j, 'subject') ?? '',
      durationMin: optInt(j, 'duration_min') ?? 0,
      materials: stringList(j, 'materials'),
      skills: stringList(j, 'skills'),
      steps: _usableWordSearches(mapList<ActivityStep>(j['steps'], (Map<String, dynamic> s) => ActivityStep.fromJson(s, manifest))),
      images: manifest,
      checks: parseAnswerChecks(j['steps']),
    );
  }

  /// Every distinct picture the child steps use, in the order they appear, that can actually be downloaded.
  List<ImageAsset> get childImages {
    final Map<String, ImageAsset> out = <String, ImageAsset>{};
    void add(ImageRef? ref) {
      final ImageAsset? asset = (ref == null || !ref.usable) ? null : ref.asset;
      if (asset != null) out[asset.id] = asset;
    }

    for (final ActivityStep step in childSteps) {
      add(step.image);
      step.scene?.images.forEach(add);
      final List<Choice> all = switch (step) {
        SingleChoiceStep s => s.options,
        MultiChoiceStep s => s.options,
        SequenceOrderStep s => s.items,
        MatchPairsStep s => <Choice>[...s.left, ...s.right],
        _ => const <Choice>[],
      };
      for (final Choice c in all) {
        add(c.image);
      }
    }
    return out.values.toList();
  }
}

/// A word search is kept only when every word belongs to a short-answer step of this activity that no other
/// search has taken; otherwise those steps are shown one by one.
List<ActivityStep> _usableWordSearches(List<ActivityStep> steps) {
  final Set<String> shortText = steps.whereType<ShortTextStep>().map((ShortTextStep s) => s.id).toSet();
  final Set<String> taken = <String>{};
  return <ActivityStep>[
    for (final ActivityStep step in steps)
      if (step is ShortTextStep && step.scene != null)
        if (!taken.contains(step.id) && step.scene!.words.every((SceneWord w) => shortText.contains(w.stepId) && !taken.contains(w.stepId)))
          _claim(step, taken)
        else
          ShortTextStep(id: step.id, hint: step.hint, image: step.image, prompt: step.prompt, maxLen: step.maxLen)
      else
        step,
  ];
}

ActivityStep _claim(ShortTextStep step, Set<String> taken) {
  taken.addAll(step.scene!.words.map((SceneWord w) => w.stepId));
  return step;
}
