import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';

/// Reads text out with the phone's own voice, for children who cannot read it yet.
abstract class ReadAloud {
  Future<void> speak(String text);
  Future<void> stop();
}

/// Text-to-speech of the device. A phone without a voice stays silent rather than failing.
class DeviceReadAloud implements ReadAloud {
  FlutterTts? _tts;

  @override
  Future<void> speak(String text) async {
    try {
      final FlutterTts tts = _tts ??= FlutterTts();
      await tts.stop();
      await tts.setLanguage(speechLanguage(text));
      await tts.setSpeechRate(0.45);
      await tts.speak(text);
    } on Exception catch (e) {
      debugPrint('read aloud failed: $e');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts?.stop();
    } on Exception catch (e) {
      debugPrint('read aloud failed: $e');
    }
  }
}

final Provider<ReadAloud> readAloudProvider = Provider<ReadAloud>((Ref ref) => DeviceReadAloud());

/// Hindi for Devanagari text, otherwise Indian English.
String speechLanguage(String text) => RegExp(r'[\u0900-\u097F]').hasMatch(text) ? 'hi-IN' : 'en-IN';

/// The question and its choices. Items to order or match are read in a mixed order, so that listening does not
/// give the answer away.
String readAloudText(ActivityStep step, List<ActivityStep> steps) {
  List<String> labels(List<Choice> list, {bool mixed = false}) {
    final List<String> out = <String>[for (final Choice c in list) c.label];
    if (mixed) out.shuffle(Random());
    return out;
  }

  final List<String> parts = switch (step) {
    InstructionStep s when s.scene != null => <String>[s.text, Str.sceneLearnHint],
    InstructionStep s => <String>[s.text],
    MediaPromptStep s => <String>[s.caption],
    SingleChoiceStep s => <String>[s.prompt, ...labels(s.options)],
    MultiChoiceStep s => <String>[s.prompt, ...labels(s.options)],
    NumericInputStep s => <String>[s.prompt],
    // A word search has its clues instead of one question.
    ShortTextStep s when s.scene?.template == SceneTemplate.wordSearch => <String>[
        for (final SceneWord w in s.scene!.words)
          for (final ShortTextStep other in steps.whereType<ShortTextStep>())
            if (other.id == w.stepId) other.prompt,
      ],
    ShortTextStep s => <String>[s.prompt],
    SequenceOrderStep s => <String>[s.prompt, ...labels(s.items, mixed: true)],
    MatchPairsStep s => <String>[s.prompt, ...labels(s.left), ...labels(s.right, mixed: true)],
    TimerTaskStep s => <String>[s.prompt, ...s.checklist],
    ReflectionStep s => <String>[s.prompt],
    CaptureStep s => <String>[s.prompt],
    ParentChecklistStep() || UnknownStep() => const <String>[],
  };
  return <String>[
    for (final String p in parts)
      if (p.trim().isNotEmpty) p.trim().replaceFirst(RegExp(r'[.?!।:]+$'), ''),
  ].join('. ');
}

/// The speaker button of a step. Leaving the step stops the voice.
class ReadAloudButton extends ConsumerStatefulWidget {
  const ReadAloudButton({super.key, required this.text});

  final String text;

  @override
  ConsumerState<ReadAloudButton> createState() => _ReadAloudButtonState();
}

class _ReadAloudButtonState extends ConsumerState<ReadAloudButton> {
  /// Held from the start, because ref cannot be used while the button is being removed.
  late ReadAloud _reader;

  @override
  void initState() {
    super.initState();
    _reader = ref.read(readAloudProvider);
  }

  @override
  void dispose() {
    _reader.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.text.isEmpty) return const SizedBox.shrink();
    return IconButton(
      key: const ValueKey<String>('read-aloud'),
      icon: const Icon(Icons.volume_up_rounded, size: 30),
      tooltip: Str.readAloud,
      onPressed: () => _reader.speak(widget.text),
    );
  }
}
