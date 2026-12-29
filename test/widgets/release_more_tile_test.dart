import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/core/api_exception.dart';
import 'package:homeschooling/features/parent/release_more_tile.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/plan.dart';
import 'package:homeschooling/state/environment.dart';
import 'package:homeschooling/strings.dart';
import 'package:mocktail/mocktail.dart';

import '../support/mock_repositories.dart';

const Child _kid = Child(
  id: 'k1',
  familyId: 'f1',
  displayName: 'Aarya',
  avatar: 'star',
  interests: <String>[],
  goals: <String>[],
  version: 1,
);

DailyStatus _answer(String reason) => DailyStatus(
      planMode: 'system',
      reason: reason,
      progress: const DailyProgress(done: 0, total: 0, ratio: 1, threshold: 0.7, moreNeeded: 0, openItems: 0),
    );

void main() {
  late TestEnvironment env;
  const Key tile = ValueKey<String>('settings-release-more');

  setUp(() => env = TestEnvironment());

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[environmentProvider.overrideWithValue(env.build())],
          child: const MaterialApp(home: Scaffold(body: ReleaseMoreTile(child: _kid))),
        ),
      );

  bool on(WidgetTester tester) => tester.widget<SwitchListTile>(find.byKey(tile)).value;

  testWidgets('asks once, stays on while asking, then turns itself off', (WidgetTester tester) async {
    final Completer<DailyStatus> reply = Completer<DailyStatus>();
    when(() => env.planning.releaseMore('k1')).thenAnswer((_) => reply.future);
    await pump(tester);
    expect(on(tester), false);
    await tester.tap(find.byKey(tile));
    await tester.pump();
    expect(on(tester), true);
    await tester.tap(find.byKey(tile));
    reply.complete(_answer('released'));
    await tester.pumpAndSettle();
    expect(on(tester), false);
    expect(find.text(Str.releaseMoreDone(0, 'Aarya')), findsOneWidget);
    verify(() => env.planning.releaseMore('k1')).called(1);
  });

  testWidgets('says why nothing was released', (WidgetTester tester) async {
    when(() => env.planning.releaseMore('k1')).thenAnswer((_) async => _answer('no_content'));
    await pump(tester);
    await tester.tap(find.byKey(tile));
    await tester.pumpAndSettle();
    expect(find.text(Str.releaseMoreRefused('no_content', 'Aarya')), findsOneWidget);
  });

  testWidgets('a lost connection is not retried', (WidgetTester tester) async {
    when(() => env.planning.releaseMore('k1')).thenThrow(const NetworkException());
    await pump(tester);
    await tester.tap(find.byKey(tile));
    await tester.pumpAndSettle();
    expect(on(tester), false);
    expect(find.text(Str.releaseMoreFailed), findsOneWidget);
    verify(() => env.planning.releaseMore('k1')).called(1);
  });
}
