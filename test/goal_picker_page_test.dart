import 'dart:io';
import 'dart:ui' as ui;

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

Widget _app({bool disableAnimations = false, Key? boundary}) => ProviderScope(
  overrides: [profileProvider.overrideWith(_CutProfile.new)],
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
];

/// Every animation the layout file lists ships in the bundle.
List<String> _loops() => [
  for (final g in GoalScrollLayout.animated)
    'assets/goals/picker_scroll_$g.webp',
  for (final g in GoalScrollLayout.unrollAnimated) ...[
    'assets/goals/picker_unroll_$g.webp',
    'assets/goals/picker_rollup_$g.webp',
  ],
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
        (a) => a.endsWith('_scroll.png') || a.endsWith('goal_picker_hall.jpg'),
      ),
      isEmpty,
    );
  });

  testWidgets('one scroll at a time, titled on its tianTou', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app());
    // Unroll (1.42 s) and the brushed-in title.
    await _run(tester, 3000);
    // The user's goal (cut) hangs alone; one Text per character.
    expect(find.text('减'), findsOneWidget);
    expect(find.text('脂'), findsOneWidget);
    expect(find.text('维'), findsNothing);
    expect(find.text('肌'), findsNothing);
    // No tagline any more.
    expect(find.text('喂'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('swiping rolls the scroll up and unrolls the next one', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app());
    await _run(tester, 3000);
    expect(find.text('减'), findsOneWidget);

    // Swipe left → next goal (bulk): roll up (0.88 s), then unroll (1.42 s).
    await tester.fling(
      find.byType(GoalPickerPage),
      const Offset(-300, 0),
      1200,
    );
    await _run(tester, 400);
    expect(find.text('减'), findsOneWidget, reason: 'still rolling up');
    await _run(tester, 3000);
    expect(find.text('增'), findsOneWidget);
    expect(find.text('减'), findsNothing);

    // Swipe right → back to cut.
    await tester.fling(find.byType(GoalPickerPage), const Offset(300, 0), 1200);
    await _run(tester, 3000);
    expect(find.text('减'), findsOneWidget);

    // A short, slow drag springs back without switching.
    await tester.drag(find.byType(GoalPickerPage), const Offset(-40, 0));
    await _run(tester, 3000);
    expect(find.text('减'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion: a swipe switches at once', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(disableAnimations: true));
    await tester.pump();
    await tester.fling(find.byType(GoalPickerPage), const Offset(300, 0), 1200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Swipe right → previous goal (maintain), no roll-up / unroll.
    expect(find.text('维'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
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
