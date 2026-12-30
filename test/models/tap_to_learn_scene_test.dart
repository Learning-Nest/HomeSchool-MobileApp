import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/features/player/scenes/scene_step_view.dart';
import 'package:homeschooling/models/scene.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/strings.dart';

Map<String, dynamic> _step({List<Map<String, dynamic>>? stickers, String type = 'instruction'}) => <String, dynamic>{
      'id': 'n1',
      'type': type,
      'text': 'Our neighbourhood has many helpers.',
      'scene': <String, dynamic>{
        'scene_version': 1,
        'template': 'tap_to_learn',
        'actors': stickers ??
            <Map<String, dynamic>>[
              <String, dynamic>{'id': 'hospital', 'role': 'sticker', 'label': 'Hospital', 'info': 'Doctors look after sick people here.', 'x': 0.2, 'y': 0.3},
              <String, dynamic>{'id': 'police', 'role': 'sticker', 'label': 'Police station', 'info': 'Police keep us safe.'},
              <String, dynamic>{'id': 'bank', 'role': 'sticker', 'label': 'Bank', 'info': 'People keep their money safe here.'},
            ],
      },
    };

class _Host extends StatefulWidget {
  const _Host(this.step);

  final ActivityStep step;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  Object? memory;

  @override
  Widget build(BuildContext context) => SceneStepView(
        step: widget.step,
        steps: <ActivityStep>[widget.step],
        answers: const <String, dynamic>{},
        memory: memory,
        onAnswer: (String id, Object? v) {},
        onMemory: (Object? m) => setState(() => memory = m),
        onHint: () {},
      );
}

void main() {
  test('an instruction step gets its tap_to_learn scene', () {
    final ActivityStep step = ActivityStep.fromJson(_step());
    expect(step.scene?.template, SceneTemplate.tapToLearn);
    expect(step.scene!.role('sticker'), hasLength(3));
    expect(step.scene!.role('sticker').first.info, 'Doctors look after sick people here.');
    expect(step.scene!.role('sticker').first.x, 0.2);
  });

  test('a sticker without information makes the scene fall back to the plain step', () {
    final ActivityStep step = ActivityStep.fromJson(_step(stickers: <Map<String, dynamic>>[
      <String, dynamic>{'id': 'a', 'role': 'sticker', 'label': 'A', 'info': 'Something.'},
      <String, dynamic>{'id': 'b', 'role': 'sticker', 'label': 'B'},
    ]));
    expect(step.scene, isNull);
  });

  test('on any other kind of step the scene is ignored', () {
    expect(ActivityStep.fromJson(_step(type: 'reflection')).scene, isNull);
  });

  test('one tap is enough to move on', () {
    final Scene scene = ActivityStep.fromJson(_step()).scene!;
    expect(sceneAnswered(scene, stepId: 'n1', answers: const <String, dynamic>{}, memory: null), isFalse);
    expect(sceneAnswered(scene, stepId: 'n1', answers: const <String, dynamic>{}, memory: <String>['bank']), isTrue);
  });

  testWidgets('asks the child to tap, then shows what was tapped', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final ActivityStep step = ActivityStep.fromJson(_step());
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: _Host(step)))));
    await tester.pumpAndSettle();
    expect(find.text(Str.sceneLearnHint), findsOneWidget);
    expect(find.text(Str.sceneLearnEmpty), findsOneWidget);

    await tester.tap(find.byKey(const Key('learn-hospital')));
    await tester.pumpAndSettle();
    expect(find.text('Doctors look after sick people here.'), findsOneWidget);
    expect(find.text(Str.sceneLearnFound(1, 3)), findsOneWidget);

    await tester.tap(find.byKey(const Key('learn-police')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-bank')));
    await tester.pumpAndSettle();
    expect(find.text(Str.sceneLearnAll), findsOneWidget);
  });
}
