import 'dart:io';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/ui/pet/goal_picker_page.dart';
import 'package:diet/ui/pet/goal_scroll_layout.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _CutProfile extends ProfileNotifier {
  @override
  UserProfile? build() => const UserProfile(
    sex: Sex.male,
    age: 30,
    heightCm: 175,
    weightKg: 75,
    activity: ActivityLevel.moderate,
    goal: FitnessGoal.cut,
    tdee: 2400,
    targets: MacroTargets(calories: 1900, proteinG: 120, carbG: 220, fatG: 60),
  );
}

class _SoundOn extends PetSoundEnabled {
  @override
  bool build() => true;
}

class _FakeSound implements PetSoundBackend {
  final calls = <String>[];

  String _name(Source s) => s is AssetSource ? s.path : '$s';

  @override
  Future<void> playEffect(Source source, double volume) async =>
      calls.add('effect ${_name(source)}');

  @override
  Future<void> setClip(Source? source) async {}

  @override
  Future<void> startLoop(Source source, double volume) async =>
      calls.add('loop ${_name(source)}');

  @override
  Future<void> stopLoop() async => calls.add('stopLoop');

  @override
  Future<void> stopAll() async => calls.add('stopAll');
}

Widget _app({
  bool disableAnimations = false,
  Key? boundary,
  PetSoundBackend? sound,
}) => ProviderScope(
  overrides: [
    profileProvider.overrideWith(_CutProfile.new),
    if (sound != null) ...[
      petSoundBackendProvider.overrideWithValue(sound),
      petSoundEnabledProvider.overrideWith(_SoundOn.new),
    ],
  ],
  child: RepaintBoundary(
    key: boundary,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: disableAnimations),
        child: child!,
      ),
      home: const GoalPickerPage(),
    ),
  ),
);

const _newAssets = [
  'assets/goals/picker_hall.jpg',
  'assets/goals/picker_frame.png',
  'assets/goals/picker_rod.png',
  'assets/goals/picker_tassel_maintain.png',
  'assets/goals/picker_tassel_cut.png',
  'assets/goals/picker_tassel_bulk.png',
  'assets/goals/picker_art_maintain.jpg',
  'assets/goals/picker_art_cut.jpg',
  'assets/goals/picker_art_bulk.jpg',
  'assets/goals/picker_tap.m4a',
  'assets/goals/picker_hall.m4a',
];

/// Every animation the layout file lists ships in the bundle.
List<String> _loops() => [
  for (final g in GoalScrollLayout.animated)
    'assets/goals/picker_scroll_$g.webp',
  for (final g in GoalScrollLayout.unrollAnimated)
    'assets/goals/picker_unroll_$g.webp',
  if (GoalScrollLayout.animatedHall) 'assets/goals/picker_hall.webp',
];

/// Advances time in frame-sized steps, so chained animations (roll up, then
/// unroll) actually run instead of jumping in one frame.
Future<void> _run(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('the new ink-wash assets ship; the old scrolls are gone', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final a in [..._newAssets, ..._loops()]) {
      expect(assets, contains(a), reason: a);
    }
    expect(
      assets.where(
        (a) =>
            a.endsWith('_scroll.png') ||
            a.endsWith('goal_picker_hall.jpg') ||
            a.contains('picker_rollup_'),
      ),
      isEmpty,
    );
  });

  testWidgets('three scrolls hang and unroll together, titled on the tianTou', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app());
    await _run(tester, 3000);
    // All three titles; one Text per character, no tagline.
    for (final ch in '维持减脂增肌'.characters) {
      expect(find.text(ch), findsOneWidget, reason: ch);
    }
    expect(find.text('喂'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('swiping pages along the wall; no wrap-around; tap a side', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app());
    await _run(tester, 3000);
    final view = find.byType(PageView);
    double page() => tester.widget<PageView>(view).controller!.page!;
    expect(page(), 1); // the user's goal (cut) is in the middle

    // Swipe left → bulk.
    await tester.fling(view, const Offset(-250, 0), 1200);
    await _run(tester, 1200);
    expect(page(), 2);

    // Bulk is the last one: another swipe left stays there.
    await tester.fling(view, const Offset(-250, 0), 1200);
    await _run(tester, 1200);
    expect(page(), 2);

    // Tapping the scroll on the left pages back to it.
    await tester.tapAt(const Offset(40, 450));
    await _run(tester, 1000);
    expect(page(), 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('every visit unrolls the scrolls again', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileProvider.overrideWith(_CutProfile.new)],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GoalPickerPage()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    // The bottom rod of the middle scroll: high while rolled, low once
    // unrolled.
    double rodTop() => tester
        .getTopLeft(
          find.image(const AssetImage('assets/goals/picker_rod.png')).at(1),
        )
        .dy;

    for (var visit = 0; visit < 2; visit++) {
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400)); // transition
      final rolled = rodTop();
      await _run(tester, 3000);
      final unrolled = rodTop();
      expect(unrolled - rolled, greaterThan(300), reason: 'visit $visit');
      Navigator.of(tester.element(find.byType(GoalPickerPage))).pop();
      await _run(tester, 600);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('with sound on: hall ambience, the middle scroll unrolls '
      'aloud, taps rustle, leaving stops the ambience', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = _FakeSound();

    await tester.pumpWidget(_app(sound: sound));
    await _run(tester, 3000);
    expect(sound.calls, [
      'loop goals/picker_hall.m4a',
      // Only the middle one (the user's goal, cut), not three at once.
      'effect goals/picker_unroll_cut.m4a',
    ]);

    await tester.tapAt(const Offset(40, 450)); // the scroll on the left
    await _run(tester, 1000);
    expect(sound.calls.last, 'effect goals/picker_tap.m4a');

    // The speaker in the corner turns it off.
    await tester.tap(find.byKey(const ValueKey('petSoundToggle')));
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    expect(sound.calls.last, 'stopLoop');
  });

  testWidgets('reduced motion: scrolls hang unrolled and nothing moves', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(disableAnimations: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  // PICKER_SNAPSHOT=/path/out.png flutter test test/goal_picker_page_test.dart
  final snapshot = Platform.environment['PICKER_SNAPSHOT'];
  testWidgets('snapshot', skip: snapshot == null, (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      final font = FontLoader('LXGWWenKai')
        ..addFont(rootBundle.load('assets/fonts/LXGWWenKaiLite-Medium.ttf'));
      await font.load();
      final title = FontLoader('ZhiMangXing')
        ..addFont(rootBundle.load('assets/fonts/ZhiMangXing-PickerSubset.ttf'));
      await title.load();
    });
    final key = GlobalKey();
    await tester.pumpWidget(_app(boundary: key, disableAnimations: true));
    final ctx = tester.element(find.byType(GoalPickerPage));
    await tester.runAsync(() async {
      for (final a in _newAssets) {
        await precacheImage(AssetImage(a), ctx);
      }
    });
    await tester.pump();
    await tester.pump();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(snapshot!).writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
