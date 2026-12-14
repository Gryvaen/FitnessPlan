import 'dart:ui' as ui;

import 'package:diet/ui/today/ink_set_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('brush tally layouts paint safely across targets and themes', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: Wrap(
              children: [
                for (final count in [-1, 0, 1, 2, 3, 6, 7, 8, 12, 30])
                  for (final completed in [0, count ~/ 2, count, count + 2])
                    InkSetProgress(
                      targetSets: count,
                      completedSets: completed,
                      enabled: completed != count,
                    ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      for (final element in find.byType(InkSetProgress).evaluate()) {
        expect(
          tester.getSize(find.byWidget(element.widget)),
          const Size(InkSetProgress.iconSize, InkSetProgress.iconSize),
        );
      }
    }
  });

  testWidgets('painting stays within the icon bounds', (tester) async {
    const key = ValueKey('bounds');
    for (final count in [1, 2, 3, 4, 5, 6, 7, 8, 12, 30]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: const SizedBox.square(dimension: 50),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          const AssetImage(InkSetProgress.assetPath),
          tester.element(find.byKey(key)),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: InkSetProgress(targetSets: count, completedSets: count),
            ),
          ),
        ),
      );
      await tester.pump();
      // Paint on a larger transparent canvas so overflow remains observable.
      final painter = tester
          .widget<CustomPaint>(
            find.descendant(
              of: find.byKey(key),
              matching: find.byType(CustomPaint),
            ),
          )
          .painter!;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..translate(10, 10);
      painter.paint(canvas, const Size(30, 30));
      final picture = recorder.endRecording();
      final image = (await tester.runAsync(() => picture.toImage(50, 50)))!;
      final pixels = (await tester.runAsync(() => image.toByteData()))!;
      var painted = 0;
      for (var y = 0; y < 50; y++) {
        for (var x = 0; x < 50; x++) {
          final alpha = pixels.getUint8((y * 50 + x) * 4 + 3);
          if (alpha == 0) continue;
          painted++;
          expect(x, inInclusiveRange(10, 39), reason: '$count sets: x=$x');
          expect(y, inInclusiveRange(10, 39), reason: '$count sets: y=$y');
        }
      }
      expect(painted, greaterThan(0));
      image.dispose();
      picture.dispose();
      if (count == 1) {
        // A single sword must retain the generated sprite's slender shape.
        // This catches independently stretching width/height back into a dagger.
        final detailRecorder = ui.PictureRecorder();
        painter.paint(Canvas(detailRecorder), const Size(300, 300));
        final detailPicture = detailRecorder.endRecording();
        final detail = (await tester.runAsync(
          () => detailPicture.toImage(300, 300),
        ))!;
        final data = (await tester.runAsync(() => detail.toByteData()))!;
        var left = 300, right = 0, top = 300, bottom = 0;
        for (var y = 0; y < 300; y++) {
          for (var x = 0; x < 300; x++) {
            if (data.getUint8((y * 300 + x) * 4 + 3) < 64) continue;
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
          }
        }
        expect(
          (bottom - top + 1) / (right - left + 1),
          inInclusiveRange(5.0, 6.5),
        );
        detail.dispose();
        detailPicture.dispose();
      }
    }
  });
}
