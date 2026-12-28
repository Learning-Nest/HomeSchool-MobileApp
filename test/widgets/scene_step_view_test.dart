import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/features/player/scenes/scene_step_view.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';

import '../support/scene_samples.dart';

/// Holds answers and scene memory the way the player does.
class _Host extends StatefulWidget {
  const _Host({required this.step, required this.steps, required this.answers, required this.onHint});

  final ActivityStep step;
  final List<ActivityStep> steps;
  final Map<String, dynamic> answers;
  final VoidCallback onHint;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  Object? _memory;

  @override
  Widget build(BuildContext context) {
    return SceneStepView(
      step: widget.step,
      steps: widget.steps,
      answers: Map<String, dynamic>.of(widget.answers),
      memory: _memory,
      onAnswer: (String id, Object? v) => setState(() => widget.answers[id] = v),
      onMemory: (Object? m) => setState(() => _memory = m),
      onHint: widget.onHint,
    );
  }
}

void main() {
  final ActivityDefinition def = ActivityDefinition.fromJson(wireDefinition());

  Future<Map<String, dynamic>> pump(WidgetTester tester, String id, {VoidCallback? onHint}) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final Map<String, dynamic> answers = <String, dynamic>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: _Host(
              step: def.steps.firstWhere((ActivityStep s) => s.id == id),
              steps: def.steps,
              answers: answers,
              onHint: onHint ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return answers;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> drag(WidgetTester tester, String from, String to) async {
    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.byKey(Key(from))));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.moveTo(tester.getCenter(find.byKey(Key(to))));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group('count_and_tap', () {
    testWidgets('shows one picture per thing to count', (WidgetTester tester) async {
      await pump(tester, 'q1');
      for (int i = 0; i < 5; i++) {
        expect(find.byKey(Key('count-$i')), findsOneWidget);
      }
      expect(find.byKey(const Key('count-5')), findsNothing);
      expect(find.text('apple'), findsNWidgets(5));
    });

    testWidgets('tapping pictures numbers them but does not answer', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q1');
      await tap(tester, 'count-3');
      await tap(tester, 'count-0');
      expect(find.descendant(of: find.byKey(const Key('count-3')), matching: find.text('1')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('count-0')), matching: find.text('2')), findsOneWidget);
      expect(answers, isEmpty);
    });

    testWidgets('tapping again takes the number off', (WidgetTester tester) async {
      await pump(tester, 'q1');
      await tap(tester, 'count-2');
      await tap(tester, 'count-2');
      expect(find.descendant(of: find.byKey(const Key('count-2')), matching: find.byType(CircleAvatar)), findsNothing);
    });

    testWidgets('the number chosen is the answer', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q1');
      await tap(tester, 'number-5');
      expect(answers['q1'], 5);
      await tap(tester, 'number-12');
      expect(answers['q1'], 12);
    });
  });

  group('choosing', () {
    testWidgets('one choice replaces the other', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q2');
      await tap(tester, 'choice-b');
      expect(answers['q2'], 'b');
      await tap(tester, 'choice-a');
      expect(answers['q2'], 'a');
    });

    testWidgets('pick all toggles each one', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q3');
      await tap(tester, 'choice-a');
      await tap(tester, 'choice-c');
      expect(answers['q3'], <String>['a', 'c']);
      await tap(tester, 'choice-a');
      expect(answers['q3'], <String>['c']);
    });
  });

  group('sort_into_groups', () {
    testWidgets('tap an item, then a group', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q4');
      await tap(tester, 'item-a');
      await tap(tester, 'bin-yes');
      await tap(tester, 'item-c');
      await tap(tester, 'bin-no');
      expect(answers['q4'], <String>['a']);
      expect(find.descendant(of: find.byKey(const Key('bin-yes')), matching: find.text('milk')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('bin-no')), matching: find.text('cotton')), findsOneWidget);
    });

    testWidgets('drag an item into a group', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q4');
      await drag(tester, 'item-b', 'bin-yes');
      expect(answers['q4'], <String>['b']);
    });

    testWidgets('tapping a placed item takes it out', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q4');
      await tap(tester, 'item-a');
      await tap(tester, 'bin-yes');
      await tap(tester, 'item-a');
      expect(answers['q4'], <String>[]);
      expect(find.descendant(of: find.byKey(const Key('bin-yes')), matching: find.text('milk')), findsNothing);
    });

    testWidgets('with an item picked, tapping something in a group puts the picked one there too', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q4');
      await tap(tester, 'item-a');
      await tap(tester, 'bin-yes');
      await tap(tester, 'item-b');
      await tap(tester, 'item-a');
      expect(answers['q4'], <String>['a', 'b']);
    });

    testWidgets('a group does nothing when no item is picked', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q4');
      await tap(tester, 'bin-yes');
      expect(answers, isEmpty);
    });
  });

  group('drag_to_target', () {
    testWidgets('tap one side, then the other', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q5');
      await tap(tester, 'left-l1');
      await tap(tester, 'right-r2');
      expect(answers['q5'], <List<String>>[<String>['l1', 'r2']]);
    });

    testWidgets('drag onto the partner', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q5');
      await drag(tester, 'left-l2', 'right-r2');
      expect(answers['q5'], <List<String>>[<String>['l2', 'r2']]);
    });

    testWidgets('tapping a finished pair undoes it, from either side', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q5');
      await tap(tester, 'left-l1');
      await tap(tester, 'right-r1');
      await tap(tester, 'left-l1');
      expect(answers['q5'], <List<String>>[]);
      await tap(tester, 'left-l1');
      await tap(tester, 'right-r1');
      await tap(tester, 'right-r1');
      expect(answers['q5'], <List<String>>[]);
    });

    testWidgets('a partner does nothing when nothing is picked', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q5');
      await tap(tester, 'right-r1');
      expect(answers, isEmpty);
    });
  });

  group('word_search', () {
    testWidgets('shows each step question as a clue', (WidgetTester tester) async {
      await pump(tester, 'q6');
      expect(find.text('Find the words.'), findsOneWidget);
      expect(find.text('Find the animal that gives milk.'), findsOneWidget);
    });

    testWidgets('first and last letter answer that word\'s step', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q6');
      await tap(tester, 'cell-0-0');
      await tap(tester, 'cell-0-2');
      expect(answers, <String, dynamic>{'q6': 'CAT'});
      await tap(tester, 'cell-2-2');
      await tap(tester, 'cell-0-0');
      expect(answers['q7'], 'COW');
      expect(find.text(Str.sceneAllFound), findsOneWidget);
      expect(find.byKey(const Key('show-me')), findsNothing);
    });

    testWidgets('a wrong pair says try again', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q6');
      await tap(tester, 'cell-3-0');
      await tap(tester, 'cell-3-3');
      expect(find.text(Str.sceneTryAgain), findsOneWidget);
      expect(answers, isEmpty);
    });

    testWidgets('tapping the same square twice clears it', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q6');
      await tap(tester, 'cell-0-0');
      await tap(tester, 'cell-0-0');
      await tap(tester, 'cell-0-2');
      expect(answers, isEmpty);
      expect(find.text(Str.sceneTryAgain), findsNothing);
    });

    testWidgets('show me counts as a hint', (WidgetTester tester) async {
      int hints = 0;
      await pump(tester, 'q6', onHint: () => hints++);
      await tap(tester, 'show-me');
      expect(hints, 1);
    });
  });

  for (final String id in <String>['q1', 'q2', 'q3', 'q4', 'q5', 'q6']) {
    testWidgets('$id fits a small phone without overflowing', (WidgetTester tester) async {
      await pump(tester, id);
      tester.view.physicalSize = const Size(560, 3600);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('animations are skipped when the device asks for none', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: _Host(step: def.steps.first, steps: def.steps, answers: <String, dynamic>{}, onHint: () {}),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
  });

  group('put_in_order', () {
    testWidgets('tapping cards fills the boxes and answers when all are placed', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q8');
      await tap(tester, 'card-i2');
      await tap(tester, 'card-i1');
      expect(answers['q8'], isNull);
      await tap(tester, 'card-i3');
      expect(answers['q8'], <String>['i2', 'i1', 'i3']);
    });

    testWidgets('tapping a filled box takes the card back', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q8');
      for (final String id in <String>['i1', 'i2', 'i3']) {
        await tap(tester, 'card-$id');
      }
      await tap(tester, 'placed-i2');
      expect(answers['q8'], isNull);
      expect(find.byKey(const Key('card-i2')), findsOneWidget);
    });

    testWidgets('a card can be dragged into any box', (WidgetTester tester) async {
      await pump(tester, 'q8');
      await drag(tester, 'card-i3', 'slot-2');
      expect(find.byKey(const Key('placed-i3')), findsOneWidget);
    });

    testWidgets('names both ends of the number line', (WidgetTester tester) async {
      await pump(tester, 'q8');
      expect(find.text('smallest'), findsOneWidget);
      expect(find.text('biggest'), findsOneWidget);
    });
  });

  group('story_math', () {
    testWidgets('shows both groups and numbers up to all the pictures', (WidgetTester tester) async {
      await pump(tester, 'q9');
      expect(find.byKey(const Key('group-0')), findsOneWidget);
      expect(find.byKey(const Key('group-1')), findsOneWidget);
      expect(find.byKey(const Key('number-5')), findsOneWidget);
      expect(find.byKey(const Key('number-6')), findsNothing);
    });

    testWidgets('gathering pictures does not answer; choosing the number does', (WidgetTester tester) async {
      final Map<String, dynamic> answers = await pump(tester, 'q9');
      await tap(tester, 'story-0-0');
      await tap(tester, 'story-1-0');
      expect(answers, isEmpty);
      await tap(tester, 'number-5');
      expect(answers['q9'], 5);
    });
  });
}
