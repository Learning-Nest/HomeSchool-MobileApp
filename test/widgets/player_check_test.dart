import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/core/auth_tokens.dart';
import 'package:homeschooling/features/player/player_screen.dart';
import 'package:homeschooling/models/answer_check.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/state/environment.dart';
import 'package:homeschooling/state/session_player_providers.dart';
import 'package:homeschooling/strings.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/check_samples.dart';
import '../support/mock_repositories.dart';

class _Player extends PlayerNotifier {
  _Player(this.initial);

  final PlayerState initial;

  @override
  PlayerState? build() {
    super.build();
    return initial;
  }
}

PlayerState _state({int stepIndex = 0}) => PlayerState(
      activityId: 'a1',
      definition: ActivityDefinition.fromJson(checkedDefinition()),
      stepIndex: stepIndex,
      loading: false,
    );

void main() {
  setUpAll(() => registerFallbackValue(AuthKind.child));
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<ProviderContainer> pump(WidgetTester tester, {int stepIndex = 0}) async {
    tester.view.physicalSize = const Size(600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final TestEnvironment env = TestEnvironment();
    when(
      () => env.session.startSession(
        childId: any(named: 'childId'),
        activityId: any(named: 'activityId'),
        planItemId: any(named: 'planItemId'),
        clientOpId: any(named: 'clientOpId'),
        auth: any(named: 'auth'),
      ),
    ).thenAnswer((_) async => throw Exception('offline'));
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        environmentProvider.overrideWithValue(env.build()),
        playerProvider.overrideWith(() => _Player(_state(stepIndex: stepIndex))),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MaterialApp(home: PlayerScreen())),
    );
    await tester.pump();
    return container;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2)); // lets the autosave timer run out
    await tester.pump();
  }

  Future<void> answer(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await settle(tester);
  }

  Future<void> check(WidgetTester tester) async {
    await tester.tap(find.text(Str.checkCta));
    await settle(tester);
  }

  FilledButton button(WidgetTester tester, String label) =>
      tester.widget<FilledButton>(find.ancestor(of: find.text(label), matching: find.byType(FilledButton)));

  testWidgets('Check is off until there is an answer', (WidgetTester tester) async {
    await pump(tester);
    expect(button(tester, Str.checkCta).onPressed, isNull);
    expect(find.text(Str.next), findsNothing);
    await answer(tester, 'Ant');
    expect(button(tester, Str.checkCta).onPressed, isNotNull);
  });

  testWidgets('a right answer says so at once and offers Next', (WidgetTester tester) async {
    final ProviderContainer c = await pump(tester);
    await answer(tester, 'Bee');
    await check(tester);
    expect(find.text(Str.checkRight), findsOneWidget);
    expect(find.text(Str.next), findsOneWidget);
    expect(find.text(Str.checkCta), findsNothing);
    expect(c.read(playerProvider)!.tries['q1'], <Object?>['b']);
  });

  testWidgets('a wrong answer says so, and the same answer cannot be checked twice', (WidgetTester tester) async {
    final ProviderContainer c = await pump(tester);
    await answer(tester, 'Ant');
    await check(tester);
    expect(find.text(Str.checkWrong), findsOneWidget);
    expect(button(tester, Str.checkCta).onPressed, isNull);
    c.read(playerProvider.notifier).check('q1');
    expect(c.read(playerProvider)!.tries['q1'], hasLength(1));
  });

  testWidgets('changing the answer takes the message away and allows another try', (WidgetTester tester) async {
    await pump(tester);
    await answer(tester, 'Ant');
    await check(tester);
    await answer(tester, 'Cow');
    expect(find.text(Str.checkWrong), findsNothing);
    expect(button(tester, Str.checkCta).onPressed, isNotNull);
  });

  testWidgets('after four misses the right answer is shown and cannot be picked for marks', (WidgetTester tester) async {
    final ProviderContainer c = await pump(tester);
    for (final String label in <String>['Ant', 'Cow', 'Ant', 'Cow']) {
      await answer(tester, label);
      await check(tester);
    }
    expect(find.text('${Str.checkRevealed}\nBee'), findsOneWidget);
    expect(find.text(Str.next), findsOneWidget);
    await tester.tap(find.text('Bee'), warnIfMissed: false);
    await settle(tester);
    expect(c.read(playerProvider)!.answers['q1'], 'c');
    expect(c.read(playerProvider)!.statusOf('q1'), CheckStatus.revealed);
  });

  testWidgets('no score or percentage is shown to the child', (WidgetTester tester) async {
    await pump(tester);
    await answer(tester, 'Ant');
    await check(tester);
    expect(find.textContaining('%'), findsNothing);
  });

  group('player notifier', () {
    final Map<String, (Object, Object)> samples = <String, (Object, Object)>{
      'q1': ('a', 'b'),
      'q2': (<String>['a'], <String>['c', 'a']),
      'q3': (6, 7),
      'q4': ('dog', 'CAT'),
      'q5': (<String>['z', 'y', 'x'], <String>['x', 'y', 'z']),
      'q6': (<List<String>>[<String>['l1', 'r2']], <List<String>>[<String>['l2', 'r2'], <String>['l1', 'r1']]),
    };
    samples.forEach((String id, (Object, Object) s) {
      testWidgets('$id: miss, then right, then locked', (WidgetTester tester) async {
        final ProviderContainer c = await pump(tester);
        final PlayerNotifier n = c.read(playerProvider.notifier);
        n.setAnswer(id, s.$1);
        n.check(id);
        expect(c.read(playerProvider)!.statusOf(id), CheckStatus.wrong);
        n.setAnswer(id, s.$2);
        n.check(id);
        expect(c.read(playerProvider)!.statusOf(id), CheckStatus.right);
        n.setAnswer(id, s.$1);
        n.check(id);
        expect(c.read(playerProvider)!.answers[id], s.$2);
        expect(c.read(playerProvider)!.tries[id], <Object?>[s.$1, s.$2]);
        await settle(tester);
      });
    });

    testWidgets('checking without an answer costs nothing', (WidgetTester tester) async {
      final ProviderContainer c = await pump(tester);
      c.read(playerProvider.notifier).check('q1');
      c.read(playerProvider.notifier).check('nope');
      expect(c.read(playerProvider)!.tries, isEmpty);
    });

    testWidgets('a later change to the answer does not rewrite an earlier try', (WidgetTester tester) async {
      final ProviderContainer c = await pump(tester);
      final PlayerNotifier n = c.read(playerProvider.notifier);
      final List<String> picked = <String>['a'];
      n.setAnswer('q2', picked);
      n.check('q2');
      picked.add('b');
      expect(c.read(playerProvider)!.tries['q2'], <Object?>[<Object?>['a']]);
      await settle(tester);
    });
  });
}
