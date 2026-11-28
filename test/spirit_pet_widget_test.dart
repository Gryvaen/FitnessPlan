import 'dart:io';
import 'dart:ui' as ui;

import 'package:diet/domain/spirit_pet.dart';
import 'package:diet/ui/profile/pet/spirit_pet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Set PET_SNAPSHOT_DIR to dump a PNG per rendered state (visual review).
final _snapshotDir = Platform.environment['PET_SNAPSHOT_DIR'];

List<(String, PetGrowth)> _allStates() => [
  for (var p = 0; p <= 9; p += 3)
    ('egg_$p', PetGrowth.preview(PetStage.egg, p)),
  for (final stage in [
    PetStage.baby,
    PetStage.child,
    PetStage.teen,
    PetStage.youth,
  ])
    for (var l = 1; l <= 9; l++)
      ('${stage.name}_$l', PetGrowth.preview(stage, l)),
  ('adult_9', PetGrowth.preview(PetStage.adult, 9)),
];

Future<void> _precacheAll(WidgetTester tester) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final assets = manifest
      .listAssets()
      .where((a) => a.startsWith('assets/cultivation/pet/'))
      .toList();
  final context = tester.element(find.byType(SpiritPet).first);
  await tester.runAsync(() async {
    for (final a in assets) {
      await precacheImage(AssetImage(a), context);
    }
  });
}

Future<void> _snapshot(WidgetTester tester, GlobalKey key, String name) async {
  final dir = _snapshotDir;
  if (dir == null) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _host(Widget pet, GlobalKey key, Size size) => MaterialApp(
  home: Scaffold(
    backgroundColor: kPetPaperColor,
    body: Center(
      child: RepaintBoundary(
        key: key,
        child: SizedBox.fromSize(
          size: size,
          child: ColoredBox(color: kPetPaperColor, child: pet),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('every growth state renders on the stage without errors', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    var precached = false;

    for (final (name, growth) in _allStates()) {
      await tester.pumpWidget(
        _host(
          SpiritPet(
            key: ValueKey(name),
            growth: growth,
            mood: PetMood.happy,
          ),
          key,
          const Size(400, 500),
        ),
      );
      if (!precached) {
        await _precacheAll(tester);
        precached = true;
      }
      // Into the idle loop, clear of a blink, before any entry action.
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.takeException(), isNull, reason: name);
      await _snapshot(tester, key, 'stage_$name');
    }
  });

  testWidgets('the hero-card view renders every stage', (tester) async {
    await tester.binding.setSurfaceSize(const Size(200, 200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    var precached = false;
    for (final stage in PetStage.values) {
      final growth = PetGrowth.preview(stage, stage == PetStage.egg ? 6 : 9);
      await tester.pumpWidget(
        _host(
          SpiritPet(
            key: ValueKey(stage),
            growth: growth,
            mood: PetMood.normal,
            mode: PetViewMode.card,
          ),
          key,
          const Size(112, 124),
        ),
      );
      if (!precached) {
        await _precacheAll(tester);
        precached = true;
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull, reason: '$stage');
      await _snapshot(tester, key, 'card_${stage.name}');
    }
  });

  testWidgets('actions play through and moods render', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    final petKey = GlobalKey<SpiritPetState>();
    final cases = [
      (PetStage.baby, PetMood.sleepy, PetAction.sleep),
      (PetStage.child, PetMood.happy, PetAction.eat),
      (PetStage.teen, PetMood.happy, PetAction.pounce),
      (PetStage.youth, PetMood.normal, PetAction.trot),
      (PetStage.adult, PetMood.low, PetAction.burp),
      (PetStage.child, PetMood.sleepy, PetAction.yawn),
    ];
    var precached = false;
    for (final (stage, mood, action) in cases) {
      await tester.pumpWidget(
        _host(
          SpiritPet(
            key: petKey,
            growth: PetGrowth.preview(stage, 9),
            mood: mood,
            entryAction: action,
          ),
          key,
          const Size(400, 500),
        ),
      );
      if (!precached) {
        await _precacheAll(tester);
        precached = true;
      }
      // Past the entry delay, then sample mid-action.
      await tester.pump(const Duration(milliseconds: 450));
      expect(petKey.currentState!.action, action);
      await tester.pump(
        Duration(
          milliseconds: switch (action) {
            PetAction.eat => 900,
            PetAction.pounce => 1000,
            _ => 700,
          },
        ),
      );
      expect(tester.takeException(), isNull);
      await _snapshot(tester, key, 'action_${stage.name}_${action.name}');
      // Let it finish; the action clears itself.
      await tester.pump(const Duration(seconds: 4));
      expect(petKey.currentState!.action, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the skinned child renders and plays actions', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    final petKey = GlobalKey<SpiritPetState>();
    await tester.pumpWidget(
      _host(
        SpiritPet(
          key: petKey,
          growth: PetGrowth.preview(PetStage.child, 9),
          mood: PetMood.happy,
          skinned: true,
        ),
        key,
        const Size(400, 500),
      ),
    );
    await _precacheAll(tester);
    for (final a in [PetAction.bounce, PetAction.tailWag, PetAction.eat]) {
      petKey.currentState!.play(a);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull, reason: '$a');
      await _snapshot(tester, key, 'skinned_child_${a.name}');
    }
    await tester.tap(find.byType(SpiritPet));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion renders a still pet and ignores actions', (
    tester,
  ) async {
    final petKey = GlobalKey<SpiritPetState>();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _host(
          SpiritPet(
            key: petKey,
            growth: PetGrowth.preview(PetStage.teen, 9),
            mood: PetMood.happy,
            entryAction: PetAction.pounce,
          ),
          GlobalKey(),
          const Size(300, 300),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(petKey.currentState!.action, isNull);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });
}
