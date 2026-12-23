import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:diet/data/pet/pet_clips.dart';
import 'package:diet/data/repositories/pet_memory.dart';
import 'package:diet/data/repositories/pet_pack_repository.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/domain/pet.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/route_observer.dart';
import 'package:diet/ui/pet/goal_picker_page.dart';
import 'package:diet/ui/pet/pet_clip_player.dart';
import 'package:diet/ui/pet/pet_guide_page.dart';
import 'package:diet/ui/pet/pet_home_page.dart';
import 'package:diet/ui/pet/pet_view.dart';
import 'package:diet/ui/profile/profile_page.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Records what would have played.
class _FakeSound implements PetSoundBackend {
  final effects = <String>[];
  final calls = <String>[];
  int clipStops = 0;

  String _name(Source s) => switch (s) {
    AssetSource(:final path) => path,
    DeviceFileSource(:final path) => path,
    _ => '$s',
  };

  @override
  Future<void> playEffect(Source source, double volume) async =>
      effects.add(_name(source));

  @override
  Future<void> setClip(Source? source) async {
    if (source == null) {
      clipStops++;
    } else {
      await playEffect(source, 1);
    }
  }

  @override
  Future<void> startLoop(Source source, double volume) async =>
      calls.add('loop ${_name(source)}');

  @override
  Future<void> stopLoop() async => calls.add('stopLoop');

  @override
  Future<void> stopAll() async => calls.add('stopAll');
}

/// Every clip is the same tiny 6-frame animation (test/fixtures).
class _Fixture implements PetClipSource {
  _Fixture({this.withSound = false});

  final bool withSound;

  @override
  Map<PetClip, PetClipInfo> get clips => {
    for (final c in PetClip.values) c: const PetClipInfo(6, 400, 0, ''),
  };

  @override
  Future<Uint8List> load(PetClip clip) =>
      File('test/fixtures/pet_clip_6f.webp').readAsBytes();

  @override
  String? audioPath(PetClip clip) =>
      withSound &&
          !{PetClip.idle, PetClip.idleGo, PetClip.idleBack}.contains(clip)
      ? '/sounds/${clip.name}.m4a'
      : null;
}

class _IdleWithSound extends _Fixture {
  @override
  Map<PetClip, PetClipInfo> get clips => {
    PetClip.idle: super.clips[PetClip.idle]!,
  };

  @override
  String? audioPath(PetClip clip) =>
      clip == PetClip.idle ? '/sounds/idle.m4a' : null;
}

Widget _app(
  Widget home, {
  double kgLost = 0,
  bool disableAnimations = false,
  List overrides = const [],
}) => ProviderScope(
  overrides: [
    ...overrides.cast(),
    profileProvider.overrideWith(_CutProfile.new),
    petGrowthProvider.overrideWithValue(computePetGrowth(kgLost)),
    petStepsTodayProvider.overrideWithValue(0),
    petDietKcalTodayProvider.overrideWithValue(0),
    petCheatPenaltyTodayProvider.overrideWithValue(0),
  ],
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
    home: home,
  ),
);

GoRouter _petRouter() => GoRouter(
  observers: [routeObserver],
  initialLocation: '/profile/pet',
  routes: [
    GoRoute(
      path: '/profile/pet',
      builder: (context, state) => const PetHomePage(),
      routes: [
        GoRoute(
          path: 'settings',
          builder: (context, state) => const GoalPickerPage(),
        ),
      ],
    ),
  ],
);

Future<void> _run(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Widget _routedApp(
  GoRouter router, {
  double kgLost = 0,
  List overrides = const [],
}) => ProviderScope(
  overrides: [
    ...overrides.cast(),
    profileProvider.overrideWith(_CutProfile.new),
    petGrowthProvider.overrideWithValue(computePetGrowth(kgLost)),
    petStepsTodayProvider.overrideWithValue(0),
    petDietKcalTodayProvider.overrideWithValue(0),
    petCheatPenaltyTodayProvider.overrideWithValue(0),
  ],
  child: MaterialApp.router(
    theme: AppTheme.light,
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child ?? const SizedBox.shrink(),
    ),
  ),
);

PetView _shownPet(WidgetTester tester) =>
    tester.widget<PetView>(find.byType(PetView));

void main() {
  testWidgets('every level has a bundled still and no clip is bundled', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();

    final stills = <String>{
      petStillAsset(PetStage.egg, 0),
      kPetEggGlowAsset,
      for (final stage in PetStage.values.where((s) => s.hasLevels))
        for (var l = 1; l <= kPetLevelsPerStage; l++) petStillAsset(stage, l),
      petStillAsset(PetStage.adult, 1),
    };
    expect(stills, hasLength(2 + 36 + 1));
    for (final s in stills) {
      expect(assets, contains(s), reason: s);
    }

    // The installer ships no animation at all: every clip is downloaded.
    expect(
      assets.where((a) => a.startsWith('assets/pet/') && a.endsWith('.webp')),
      isEmpty,
    );
    for (var l = 1; l <= kPetLevelsPerStage; l++) {
      expect(petClipsBundled(PetStage.baby, l), isFalse);
    }
  });

  testWidgets('hero card and home show Kaka at the current growth', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Nothing banked yet: still an egg, on the card and on the page.
    await tester.pumpWidget(_app(const Scaffold(body: PetHeroCard())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_shownPet(tester).growth.stage, PetStage.egg);
    expect(_shownPet(tester).mode, PetViewMode.card);
    expect(find.text('蛋'), findsOneWidget);

    for (final page in [
      const Scaffold(body: PetHeroCard()),
      const PetHomePage(),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_app(page, kgLost: 20.5));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_shownPet(tester).growth.stage, PetStage.youth);
      expect(_shownPet(tester).growth.level, 28);
    }
    expect(_shownPet(tester).mode, PetViewMode.stage);
    expect(find.text('疾风 · Lv.28'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion shows the still with no running animation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _app(const PetHomePage(), kgLost: 0.2, disableAnimations: true),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PetView), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                petStillAsset(PetStage.baby, 1),
      ),
      findsOneWidget,
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a level with clips plays them frame by frame', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _app(
        const PetHomePage(),
        kgLost: 0.2,
        overrides: [
          petClipSourceProvider.overrideWith((ref, key) async => _Fixture()),
        ],
      ),
    );
    // Let the clip source resolve and the first clip decode.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final player = tester.state<PetClipPlayerState>(find.byType(PetClipPlayer));
    expect(player.clip, isNotNull);
    final raw = find.descendant(
      of: find.byType(PetClipPlayer),
      matching: find.byType(RawImage),
    );
    expect(raw, findsOneWidget);
    final first = tester.widget<RawImage>(raw).image;

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 60)),
      );
    }
    await tester.pump();
    expect(tester.widget<RawImage>(raw).image, isNot(same(first)));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('with sound on, a clip that starts plays its own sound', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final backend = _FakeSound();

    await tester.pumpWidget(
      _app(
        const PetHomePage(),
        kgLost: 0.2,
        overrides: [
          petClipSourceProvider.overrideWith(
            (ref, key) async => _Fixture(withSound: true),
          ),
          petSoundBackendProvider.overrideWithValue(backend),
          petSoundEnabledProvider.overrideWith(_SoundOn.new),
        ],
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    tester
        .state<PetClipPlayerState>(find.byType(PetClipPlayer))
        .play(PetClip.poke);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
    // The entry clip (whatever the mood picked) plays its sound, then the
    // queued poke plays its own.
    expect(backend.effects, isNotEmpty);
    expect(backend.effects, contains('/sounds/poke.m4a'));
    // Idle clips have no sound.
    expect(backend.effects.where((e) => e.contains('idle')), isEmpty);
    // The speaker in the corner turns it off and silences everything.
    expect(find.byKey(const ValueKey('petSoundToggle')), findsOneWidget);
    expect(backend.calls, contains('loop pet/pet_hall.m4a'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('with sound on: hall ambience loops; leaving stops it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final backend = _FakeSound();

    await tester.pumpWidget(
      _app(
        const PetHomePage(),
        kgLost: 0.2,
        overrides: [
          petSoundBackendProvider.overrideWithValue(backend),
          petSoundEnabledProvider.overrideWith(_SoundOn.new),
        ],
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('petSoundToggle')), findsOneWidget);
    expect(backend.calls, ['loop pet/pet_hall.m4a']);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(backend.calls.last, 'stopLoop');
  });

  testWidgets('with sound on: popping settings loops the hall again', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final backend = _FakeSound();
    final router = _petRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      _routedApp(
        router,
        kgLost: 0.2,
        overrides: [
          petSoundBackendProvider.overrideWithValue(backend),
          petSoundEnabledProvider.overrideWith(_SoundOn.new),
        ],
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('petSoundToggle')), findsOneWidget);
    expect(backend.calls, contains('loop pet/pet_hall.m4a'));

    router.push('/profile/pet/settings');
    await _run(tester, 400);
    expect(find.byType(GoalPickerPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _run(tester, 600);
    await tester.pump();
    expect(find.byType(GoalPickerPage), findsNothing);

    final lastStop = backend.calls.lastIndexOf('stopLoop');
    expect(lastStop, greaterThanOrEqualTo(0));
    expect(backend.calls.sublist(lastStop), contains('loop pet/pet_hall.m4a'));
  });

  testWidgets('an audible idle clip replays sound on each loop', (
    tester,
  ) async {
    final backend = _FakeSound();
    await tester.pumpWidget(
      _app(
        Scaffold(body: PetView(growth: computePetGrowth(4))),
        overrides: [
          petClipSourceProvider.overrideWith(
            (ref, key) async => _IdleWithSound(),
          ),
          petSoundBackendProvider.overrideWithValue(backend),
          petSoundEnabledProvider.overrideWith(_SoundOn.new),
        ],
      ),
    );

    for (var i = 0; i < 40 && backend.effects.length < 2; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(backend.effects.take(2), ['/sounds/idle.m4a', '/sounds/idle.m4a']);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(backend.clipStops, 1);
  });

  testWidgets('the growth guide shows reached levels and silhouettes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(const PetGuidePage(), kgLost: 0.9));
    await tester.pump();
    // 蛋 + 4 × 9 + 火尾.
    expect(find.byType(PetView), findsNWidgets(38));
    // 0.9 kg is 团子 Lv.3: the current tile is marked, later ones are inked
    // out (6 more 团子 + 3 × 9 + 火尾).
    expect(find.text('现在'), findsOneWidget);
    expect(find.byType(ColorFiltered), findsNWidgets(6 + 27 + 1));
    expect(tester.takeException(), isNull);
  });

  group('animation pack consent', () {
    late Directory root;
    late SharedPreferences prefs;

    setUp(() async {
      root = Directory.systemTemp.createTempSync('pet_consent');
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });
    tearDown(() => root.deleteSync(recursive: true));

    Widget home() => _app(
      const PetHomePage(),
      kgLost: 0.2,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        petPackRepositoryProvider.overrideWithValue(
          PetPackRepository(
            rootDir: () async => root,
            client: MockClient((_) async => http.Response('offline', 404)),
          ),
        ),
      ],
    );

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('failed pack download shows a specific reason beside retry', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(home());
      await settle(tester);
      await tester.tap(find.text('下载'));
      await settle(tester);
      expect(find.textContaining('HTTP 404'), findsOneWidget);
      expect(find.textContaining('Exception:'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('the first visit asks once; "not now" leaves a button', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(home());
      await settle(tester);
      expect(find.text('是否下载动画包？'), findsOneWidget);
      await tester.tap(find.text('以后再说'));
      await settle(tester);
      expect(find.text('是否下载动画包？'), findsNothing);
      expect(PetMemory(prefs).packConsent, PetPackConsent.declined);
      expect(find.byKey(const ValueKey('pet-pack-download')), findsOneWidget);

      // Coming back never asks again.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(home());
      await settle(tester);
      expect(find.text('是否下载动画包？'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('"download" remembers the answer and starts downloading', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(home());
      await settle(tester);
      await tester.tap(find.text('下载'));
      await settle(tester);
      expect(PetMemory(prefs).packConsent, PetPackConsent.accepted);
      // The fake server has nothing: the download fails and offers a retry.
      expect(find.byTooltip('动画没下完，点一下重试'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('nothing is asked once the stage is on the phone', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final f in petPackFiles(PetStage.baby)) {
        File(
            '${root.path}/$kPetPackTag/baby_${f.level}/'
            '${f.fileName}',
          )
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(f.bytes, 0));
      }
      await tester.pumpWidget(home());
      await settle(tester);
      expect(find.text('是否下载动画包？'), findsNothing);
      expect(find.byKey(const ValueKey('pet-pack-download')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
