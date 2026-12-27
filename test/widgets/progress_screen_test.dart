import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/features/parent/progress_screen.dart';
import 'package:homeschooling/features/results/results_tab.dart';
import 'package:homeschooling/models/child.dart';
import 'package:homeschooling/models/results.dart';
import 'package:homeschooling/state/environment.dart';
import 'package:homeschooling/state/family_providers.dart';
import 'package:homeschooling/state/results_providers.dart';
import 'package:homeschooling/strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _OneChild extends FamilyNotifier {
  @override
  FamilyState build() => const FamilyState(children: <Child>[_kid]);
}

class _NoChild extends FamilyNotifier {
  @override
  FamilyState build() => const FamilyState(children: <Child>[]);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> pump(WidgetTester tester, FamilyNotifier Function() family) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          environmentProvider.overrideWithValue(TestEnvironment().build()),
          familyProvider.overrideWith(family),
          resultsSummaryProvider.overrideWith(
            (Ref ref, SummaryQuery q) async => ResultSummary(
              group: q.group.apiValue,
              rangeStart: DateTime(2026, 9, 7),
              rangeEnd: DateTime(2026, 11, 1),
              passScore: 0.6,
              strongScore: 0.85,
              buckets: const <ResultBucket>[],
            ),
          ),
        ],
        child: const MaterialApp(home: ProgressScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows results straight away, with no tabs', (WidgetTester tester) async {
    await pump(tester, _OneChild.new);
    expect(find.byType(ResultsView), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
  });

  testWidgets('has no skills tab, skills grouping or add-skills button', (WidgetTester tester) async {
    await pump(tester, _OneChild.new);
    expect(find.text(Str.resultsSkillsTab), findsNothing);
    expect(find.text(Str.resultsBySkill), findsNothing);
    expect(find.byTooltip(Str.addMoreSkills), findsNothing);
    expect(find.byIcon(Icons.playlist_add), findsNothing);
  });

  testWidgets('still offers the other groupings', (WidgetTester tester) async {
    await pump(tester, _OneChild.new);
    for (final String label in <String>[Str.resultsByWeek, Str.resultsByMonth, Str.resultsByLesson]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('shows the empty state when there are no results', (WidgetTester tester) async {
    await pump(tester, _OneChild.new);
    expect(find.text(Str.resultsEmpty), findsOneWidget);
  });

  testWidgets('shows a message when there is no child', (WidgetTester tester) async {
    await pump(tester, _NoChild.new);
    expect(find.text(Str.emptyGeneric), findsOneWidget);
    expect(find.byType(ResultsView), findsNothing);
  });
}
