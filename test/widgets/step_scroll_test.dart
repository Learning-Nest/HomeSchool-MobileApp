import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/features/player/scenes/word_search_scene.dart';
import 'package:homeschooling/features/player/step_scroll.dart';
import 'package:homeschooling/models/images.dart';

ImageRef _picture(String sha) => ImageRef(assetId: sha, asset: ImageAsset(id: sha, url: 'https://x/$sha', sha256: sha));

void main() {
  group('fittedPictureHeight', () {
    test('shrinks so that four rows fit, within limits', () {
      expect(fittedPictureHeight(800, 4), 102.5);
      expect(fittedPictureHeight(600, 4), 52.5);
      expect(fittedPictureHeight(2000, 4), 108);
      expect(fittedPictureHeight(200, 4), 44);
      expect(fittedPictureHeight(500, 0), 108);
    });
  });

  group('fittedCell', () {
    test('is limited by width on a tall screen and by height on a short one', () {
      expect(fittedCell(320, 900, 8, 8), 40);
      expect(fittedCell(320, 600, 8, 8), 37.5);
      expect(fittedCell(400, 300, 10, 10), 34);
      expect(fittedCell(400, 300, 0, 0), 0);
    });
  });

  group('sharedPicture', () {
    test('one picture used by every clue', () {
      expect(sharedPicture(<ImageRef?>[_picture('a'), null, _picture('a')])?.assetId, 'a');
    });

    test('different pictures, or none, share nothing', () {
      expect(sharedPicture(<ImageRef?>[_picture('a'), _picture('b')]), isNull);
      expect(sharedPicture(<ImageRef?>[null, const ImageRef(assetId: 'x', missing: true)]), isNull);
    });
  });

  group('StepScroll', () {
    Future<void> pump(WidgetTester tester, double contentHeight, {bool revealEnd = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(height: 400, child: StepScroll(revealEnd: revealEnd, child: SizedBox(height: contentHeight))),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('says there is more below only when something is hidden', (WidgetTester tester) async {
      await pump(tester, 100);
      expect(find.byKey(const ValueKey<String>('more-below')), findsNothing);
      await pump(tester, 900);
      expect(find.byKey(const ValueKey<String>('more-below')), findsOneWidget);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('more-below')), findsNothing);
    });
  });
}
