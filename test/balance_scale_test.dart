import 'dart:math' as math;

import 'package:diet/domain/maintain_balance.dart';
import 'package:diet/ui/pet/balance_scale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _scaleApp(
  double target, {
  bool reducedMotion = false,
  VoidCallback? onSwing,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion),
    child: Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          height: 300 / kBalanceScaleAspect,
          child: BalanceScale(tiltRadians: target, onSwing: onSwing),
        ),
      ),
    ),
  ),
);

double _beamAngle(WidgetTester tester) {
  final beam = find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == kBalanceBeamAsset,
  );
  final transform = tester
      .widget<Transform>(
        find.ancestor(of: beam, matching: find.byType(Transform)).first,
      )
      .transform;
  return math.atan2(transform.entry(1, 0), transform.entry(0, 0));
}

GestureDetector _scaleGesture(WidgetTester tester) =>
    tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byType(BalanceScale),
            matching: find.byType(GestureDetector),
          )
          .first,
    );

Future<void> _checkFrames(WidgetTester tester, int frames) async {
  for (var frame = 0; frame < frames; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    final angle = _beamAngle(tester);
    expect(angle.isFinite, isTrue);
    expect(
      angle.abs(),
      lessThanOrEqualTo(27 * math.pi / 180),
      reason: 'frame $frame',
    );
  }
}

void main() {
  test('level beam hangs both pans at the same height, mirrored', () {
    final (l, r) = balanceHookPoints(0, 400);
    expect(l.dy, closeTo(r.dy, 400 * 0.01));
    expect(l.dx + r.dx, closeTo(400, 400 * 0.01));
    expect(l.dx, lessThan(200));
  });

  test('positive tilt sinks the right (surplus) pan', () {
    final (l0, r0) = balanceHookPoints(0, 400);
    final (l, r) = balanceHookPoints(kBalanceMaxTiltRadians, 400);
    expect(r.dy, greaterThan(r0.dy));
    expect(l.dy, lessThan(l0.dy));
    // Pans stay on screen at the max tilt.
    expect(l.dx, greaterThan(0));
    expect(r.dx, lessThan(400));
  });

  test('pan shares split the total weighed kcal', () {
    const b = MaintainBalance(leftKcal: 300, rightKcal: 900);
    expect(b.leftShare, closeTo(0.25, 1e-12));
    expect(b.rightShare, closeTo(0.75, 1e-12));
    expect(const MaintainBalance().leftShare, 0);
    expect(const MaintainBalance().rightShare, 0);
  });

  for (final target in [0.0, -kBalanceMaxTiltRadians, kBalanceMaxTiltRadians]) {
    testWidgets(
      'extreme release velocity stays bounded and settles at $target',
      (tester) async {
        var swings = 0;
        await tester.pumpWidget(_scaleApp(target, onSwing: () => swings++));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        for (final side in [-1, 1]) {
          for (final direction in [-1, 1]) {
            final detector = _scaleGesture(tester);
            detector.onVerticalDragStart!(
              DragStartDetails(localPosition: Offset(side < 0 ? 75 : 225, 100)),
            );
            detector.onVerticalDragUpdate!(
              DragUpdateDetails(
                globalPosition: Offset.zero,
                delta: Offset(0, direction * 300),
                primaryDelta: direction * 300.0,
              ),
            );
            detector.onVerticalDragEnd!(
              DragEndDetails(
                primaryVelocity: direction * 100000.0,
                velocity: Velocity(
                  pixelsPerSecond: Offset(0, direction * 100000.0),
                ),
              ),
            );
            final expectedSwings = swings;
            await _checkFrames(tester, 240);
            await tester.pump(const Duration(seconds: 12));
            expect(_beamAngle(tester), closeTo(target, 0.01));
            expect(
              swings,
              expectedSwings,
              reason: 'boundary impacts must not trigger extra callbacks',
            );
          }
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('fast alternating flings can interrupt entry and rebound', (
    tester,
  ) async {
    await tester.pumpWidget(_scaleApp(0.1));
    for (var i = 0; i < 6; i++) {
      final rect = tester.getRect(find.byType(BalanceScale));
      await tester.flingFrom(
        Offset(rect.left + (i.isEven ? 75 : 225), rect.center.dy),
        Offset(0, i.isEven ? 150 : -150),
        8000,
      );
      await _checkFrames(tester, 8);
    }
    await _checkFrames(tester, 240);
    await tester.pump(const Duration(seconds: 12));
    expect(_beamAngle(tester), closeTo(0.1, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('target changes during drag settle to latest target on cancel', (
    tester,
  ) async {
    await tester.pumpWidget(_scaleApp(kBalanceMaxTiltRadians));
    final detector = _scaleGesture(tester);
    detector.onVerticalDragStart!(
      DragStartDetails(localPosition: const Offset(225, 100)),
    );
    detector.onVerticalDragUpdate!(
      DragUpdateDetails(
        globalPosition: Offset.zero,
        delta: const Offset(0, 90),
        primaryDelta: 90,
      ),
    );
    await tester.pump();
    final held = _beamAngle(tester);
    await tester.pumpWidget(_scaleApp(-kBalanceMaxTiltRadians));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_beamAngle(tester), closeTo(held, 0.002));
    _scaleGesture(tester).onVerticalDragCancel!();
    await _checkFrames(tester, 240);
    await tester.pump(const Duration(seconds: 12));
    expect(_beamAngle(tester), closeTo(-kBalanceMaxTiltRadians, 0.01));
  });

  testWidgets(
    'changing target during a fast rebound uses bounded inherited velocity',
    (tester) async {
      await tester.pumpWidget(_scaleApp(0.1));
      final detector = _scaleGesture(tester);
      detector.onVerticalDragStart!(
        DragStartDetails(localPosition: const Offset(225, 100)),
      );
      detector.onVerticalDragUpdate!(
        DragUpdateDetails(
          globalPosition: Offset.zero,
          delta: const Offset(0, -100),
          primaryDelta: -100,
        ),
      );
      detector.onVerticalDragEnd!(
        DragEndDetails(
          primaryVelocity: 100000,
          velocity: const Velocity(pixelsPerSecond: Offset(0, 100000)),
        ),
      );
      await _checkFrames(tester, 12);
      await tester.pumpWidget(_scaleApp(-kBalanceMaxTiltRadians));
      await _checkFrames(tester, 240);
      await tester.pump(const Duration(seconds: 12));
      expect(_beamAngle(tester), closeTo(-kBalanceMaxTiltRadians, 0.01));
    },
  );

  testWidgets(
    'reduced motion stops an active rebound and follows target directly',
    (tester) async {
      await tester.pumpWidget(_scaleApp(0.1));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_scaleApp(-0.1, reducedMotion: true));
      expect(_beamAngle(tester), closeTo(-0.1, 1e-9));
      await tester.pump(const Duration(seconds: 2));
      expect(_beamAngle(tester), closeTo(-0.1, 1e-9));
    },
  );

  testWidgets(
    'drag right half down then release calls onSwing; tap still works',
    (tester) async {
      var swings = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 300 / kBalanceScaleAspect,
                child: BalanceScale(tiltRadians: 0.1, onSwing: () => swings++),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(swings, 0);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(swings, 1);

      await tester.tap(find.byType(BalanceScale));
      await tester.pump();
      expect(swings, 2);

      final rect = tester.getRect(find.byType(BalanceScale));
      final gesture = await tester.startGesture(
        Offset(rect.center.dx + rect.width * 0.25, rect.center.dy),
      );
      await tester.pump();
      await gesture.moveBy(const Offset(0, 80));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(swings, 3);
    },
  );
}
