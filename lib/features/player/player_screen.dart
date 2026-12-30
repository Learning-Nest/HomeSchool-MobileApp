import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:homeschooling/features/common/child_themed.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/features/player/answer_feedback.dart';
import 'package:homeschooling/features/player/read_aloud.dart';
import 'package:homeschooling/features/player/scenes/scene_step_view.dart';
import 'package:homeschooling/features/player/step_scroll.dart';
import 'package:homeschooling/features/player/step_views/capture_step_view.dart';
import 'package:homeschooling/features/player/step_views/instruction_step_view.dart';
import 'package:homeschooling/features/player/step_views/kid_widgets.dart';
import 'package:homeschooling/features/player/step_views/match_pairs_step_view.dart';
import 'package:homeschooling/features/player/step_views/media_prompt_step_view.dart';
import 'package:homeschooling/features/player/step_views/multi_choice_step_view.dart';
import 'package:homeschooling/features/player/step_views/numeric_input_step_view.dart';
import 'package:homeschooling/features/player/step_views/reflection_step_view.dart';
import 'package:homeschooling/features/player/step_views/sequence_order_step_view.dart';
import 'package:homeschooling/features/player/step_views/short_text_step_view.dart';
import 'package:homeschooling/features/player/step_views/single_choice_step_view.dart';
import 'package:homeschooling/features/player/step_views/timer_task_step_view.dart';
import 'package:homeschooling/models/answer_check.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/state/session_player_providers.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// True once [step] has whatever the server needs to score it (steps that take no answer are always "ready").
bool _isAnswered(ActivityStep step, Map<String, dynamic> answers, Map<String, Object?> memory) {
  if (step.scene != null) {
    return sceneAnswered(step.scene!, stepId: step.id, answers: answers, memory: memory[step.id]);
  }
  if (!step.takesAnswer) return true;
  final Object? value = answers[step.id];
  return switch (step) {
    MultiChoiceStep() => value is List && value.isNotEmpty,
    SequenceOrderStep s => value is List && value.length == s.items.length,
    MatchPairsStep s => value is List && value.length == s.left.length,
    TimerTaskStep() => value == true,
    _ => value != null && value != '',
  };
}

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  Future<bool> _confirmExit(BuildContext context) async {
    final bool? leave = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text(Str.playerExitTitle),
        content: const Text(Str.playerExitBody),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text(Str.cancel)),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text(Str.playerExitCta)),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerState? state = ref.watch(playerProvider);

    if (state == null || state.loading) {
      return const ChildThemed(child: Scaffold(body: LoadingView()));
    }
    if (state.error != null && state.definition == null) {
      return ChildThemed(
        child: Scaffold(
          appBar: AppBar(),
          body: ErrorView.fromException(state.error!, onRetry: () => context.pop()),
        ),
      );
    }
    if (state.submitted) {
      return ChildThemed(child: _CompletionView(state: state));
    }

    final List<ActivityStep> steps = state.childSteps;
    if (steps.isEmpty) {
      return ChildThemed(
        child: Scaffold(
          appBar: AppBar(),
          body: const EmptyView(message: Str.emptyGeneric),
        ),
      );
    }
    final ActivityStep step = steps[state.stepIndex.clamp(0, steps.length - 1)];
    final bool isLast = state.stepIndex >= steps.length - 1;
    final bool answered = _isAnswered(step, state.answers, state.sceneMemory);
    // A word search shows by itself when a word is right, so it has no Check button.
    final AnswerCheck? check =
        step.scene?.template == SceneTemplate.wordSearch ? null : state.definition?.checks[step.id];
    final List<Object?> tries = state.tries[step.id] ?? const <Object?>[];
    final CheckStatus status = check?.statusOf(tries) ?? CheckStatus.open;
    final bool needsCheck = check != null && !status.locked;
    final bool unchanged = tries.isNotEmpty && (check?.same(tries.last, state.answers[step.id]) ?? false);
    // "Try again" goes away as soon as the child changes the answer.
    final bool showFeedback = check != null && (status.locked || (status == CheckStatus.wrong && unchanged));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        final bool leave = await _confirmExit(context);
        if (leave && context.mounted) {
          ref.read(playerProvider.notifier).close();
          context.pop();
        }
      },
      child: ChildThemed(
        child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, size: 30),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          titleSpacing: 0,
          title: _StepProgress(current: state.stepIndex, total: steps.length),
          actions: <Widget>[
            ReadAloudButton(
              key: ValueKey<String>('read-${step.id}'),
              text: readAloudText(step, state.definition?.steps ?? const <ActivityStep>[]),
            ),
            if (step.hint != null)
              IconButton(
                icon: const Icon(Icons.lightbulb_outline),
                tooltip: Str.hintButton,
                onPressed: () => _showHint(context, ref, step.hint!),
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: KidPalette.of(context).paper,
                    child: StepScroll(
                      // A new step starts at the top again.
                      key: ValueKey<String>('scroll-${step.id}'),
                      revealEnd: showFeedback,
                      child: AbsorbPointer(
                        absorbing: status.locked,
                        child: OnPaper(child: _stepBody(context, ref, step, state)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (showFeedback)
                  AnswerFeedback(
                    status: status,
                    answer: status == CheckStatus.revealed ? check.describe(step) : '',
                  ),
                CheckboxListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  controlAffinity: ListTileControlAffinity.leading,
                  value: state.parentAssist,
                  title: Text(Str.grownUpHelped, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  onChanged: (bool? v) => ref.read(playerProvider.notifier).setParentAssist(v ?? false),
                ),
                Row(
                  children: <Widget>[
                    if (state.stepIndex > 0) ...<Widget>[
                      OutlinedButton.icon(
                        onPressed: () => ref.read(playerProvider.notifier).previousStep(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text(Str.back),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: needsCheck
                          ? FilledButton(
                              key: const ValueKey<String>('check-answer'),
                              onPressed: !answered || unchanged
                                  ? null
                                  : () {
                                      FocusManager.instance.primaryFocus?.unfocus();
                                      ref.read(playerProvider.notifier).check(step.id);
                                    },
                              child: const Text(Str.checkCta),
                            )
                          : FilledButton(
                              onPressed: !answered && !status.locked
                                  ? null
                                  : () {
                                      if (isLast) {
                                        ref.read(playerProvider.notifier).finish();
                                      } else {
                                        ref.read(playerProvider.notifier).nextStep();
                                      }
                                    },
                              child: state.submitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.5),
                                    )
                                  : Text(isLast ? Str.playerSubmit : Str.next),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  void _showHint(BuildContext context, WidgetRef ref, String hint) {
    ref.read(playerProvider.notifier).useHint();
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text(Str.hintButton),
        content: Text(hint),
        actions: <Widget>[TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text(Str.ok))],
      ),
    );
  }

  Widget _stepBody(BuildContext context, WidgetRef ref, ActivityStep step, PlayerState state) {
    final notifier = ref.read(playerProvider.notifier);
    final Object? value = state.answers[step.id];
    if (step.scene != null) {
      return StepEntrance(key: ValueKey<String>('enter-${step.id}'), child: SceneStepView(
        key: ValueKey<String>(step.id),
        step: step,
        steps: state.definition?.steps ?? const <ActivityStep>[],
        answers: state.answers,
        memory: state.sceneMemory[step.id],
        onAnswer: notifier.setAnswer,
        onMemory: (Object? m) => notifier.setSceneMemory(step.id, m),
        onHint: notifier.useHint,
      ));
    }
    // Keyed by step id so a view's own state (shuffled order, typed digits) never leaks into the next step.
    return KeyedSubtree(key: ValueKey<String>(step.id), child: StepEntrance(child: _stepView(notifier, step, value)));
  }

  Widget _stepView(PlayerNotifier notifier, ActivityStep step, Object? value) {
    return switch (step) {
      InstructionStep s => InstructionStepView(step: s),
      MediaPromptStep s => MediaPromptStepView(step: s),
      SingleChoiceStep s => SingleChoiceStepView(
          step: s,
          answer: value as String?,
          onChanged: (String v) => notifier.setAnswer(s.id, v),
        ),
      MultiChoiceStep s => MultiChoiceStepView(
          step: s,
          answer: (value as List?)?.cast<String>() ?? const <String>[],
          onChanged: (List<String> v) => notifier.setAnswer(s.id, v),
        ),
      NumericInputStep s => NumericInputStepView(
          step: s,
          answer: value as num?,
          onChanged: (num? v) => notifier.setAnswer(s.id, v),
        ),
      ShortTextStep s => ShortTextStepView(
          step: s,
          answer: value as String?,
          onChanged: (String v) => notifier.setAnswer(s.id, v),
        ),
      SequenceOrderStep s => SequenceOrderStepView(
          step: s,
          answer: (value as List?)?.cast<String>(),
          onChanged: (List<String> v) => notifier.setAnswer(s.id, v),
        ),
      MatchPairsStep s => MatchPairsStepView(
          step: s,
          answer: value == null ? const <List<String>>[] : (value as List).map((Object? e) => (e as List).cast<String>()).toList(),
          onChanged: (List<List<String>> v) => notifier.setAnswer(s.id, v),
        ),
      TimerTaskStep s => TimerTaskStepView(
          step: s,
          done: value == true,
          onChanged: (bool v) => notifier.setAnswer(s.id, v),
        ),
      ReflectionStep s => ReflectionStepView(
          step: s,
          answer: value as String?,
          onChanged: (String v) => notifier.setAnswer(s.id, v),
        ),
      CaptureStep s => CaptureStepView(
          step: s,
          onDone: () => notifier.nextStep(),
          onSkip: () => notifier.nextStep(),
        ),
      ParentChecklistStep() || UnknownStep() => const SizedBox.shrink(),
    };
  }
}

/// A track that fills as steps are done, with the theme's mascot riding at the front.
class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final Color off = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.18);
    final double done = ((current + 1) / total).clamp(0.0, 1.0);
    const double rider = 40;
    const Duration speed = Duration(milliseconds: 350);
    return Semantics(
      label: '${Str.stepOfLabel} ${current + 1}/$total',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final double left = (width * done - rider / 2).clamp(0.0, math.max(0.0, width - rider));
            return SizedBox(
              height: 48,
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 19,
                    height: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: off, borderRadius: BorderRadius.circular(5)),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: speed,
                    left: 0,
                    top: 19,
                    height: 10,
                    width: width * done,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: p.strong, borderRadius: BorderRadius.circular(5)),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: speed,
                    left: left,
                    top: 0,
                    width: rider,
                    height: 48,
                    child: Center(
                      // The rocket emoji points up and to the right; turn it to point along the track.
                      child: Transform.rotate(
                        angle: p.mascot == '🚀' ? math.pi / 4 : 0,
                        child: Alive(
                          kind: aliveKindForMascot(p.mascot),
                          amount: 0.6,
                          child: Text(p.mascot, style: const TextStyle(fontSize: 28)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CompletionView extends ConsumerWidget {
  const _CompletionView({required this.state});

  final PlayerState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double? score = state.result?.score;
    final KidPalette p = KidPalette.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (score != null) ...<Widget>[
                  _Stars(score: score),
                  const SizedBox(height: 16),
                ],
                Alive(
                  kind: aliveKindForMascot(p.mascot),
                  period: const Duration(milliseconds: 2600),
                  amount: 1.4,
                  child: Text(p.mascot, style: const TextStyle(fontSize: 140)),
                ),
                const SizedBox(height: 16),
                Text(
                  p.cheer,
                  textAlign: TextAlign.center,
                  style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (score == null && state.queuedOffline) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(Str.resultStarsSoon, textAlign: TextAlign.center, style: text.titleMedium),
                ],
                if (state.result != null && state.result!.needsReview.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  const Text(Str.resultReviewPending, textAlign: TextAlign.center),
                ],
                if (state.queuedOffline) ...<Widget>[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.cloud_off, size: 18, color: Theme.of(context).colorScheme.outline),
                      const SizedBox(width: 8),
                      Flexible(child: Text(Str.playerOfflineQueued, style: text.bodySmall)),
                    ],
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      ref.read(playerProvider.notifier).close();
                      context.pop();
                    },
                    child: const Text(Str.done),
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

/// Three stars that pop in, the middle one biggest; how many are lit follows the score. Never shows a
/// percentage to a child.
class _Stars extends StatelessWidget {
  const _Stars({required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    final int lit = score >= 0.8 ? 3 : (score >= 0.5 ? 2 : 1);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    // Amber is too faint on the light backdrops, so those get a deeper gold.
    final Color gold = scheme.brightness == Brightness.dark ? Colors.amber : const Color(0xFFC77700);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.3, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (BuildContext context, double scale, Widget? child) => Transform.scale(scale: scale, child: child),
      child: Row(
        key: const ValueKey<String>('result-stars'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int i = 0; i < 3; i++)
            Alive(
              kind: AliveKind.pulse,
              phase: i * 0.3,
              amount: i < lit ? 1 : 0,
              child: Icon(
              i < lit ? Icons.star_rounded : Icons.star_outline_rounded,
              size: i == 1 ? 108 : 76,
              color: i < lit ? gold : scheme.onSurface.withValues(alpha: 0.4),
            )),
        ],
      ),
    );
  }
}
