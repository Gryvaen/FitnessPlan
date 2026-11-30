import 'package:audioplayers/audioplayers.dart';
import 'package:diet/domain/maintain_balance.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/route_observer.dart';
import 'package:diet/ui/pet/balance_scale.dart';
import 'package:diet/ui/pet/goal_picker_page.dart';
import 'package:diet/ui/pet/pet_home_page.dart';
import 'package:diet/ui/profile/profile_page.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MaintainProfile extends ProfileNotifier {
  @override
  UserProfile? build() => const UserProfile(
    sex: Sex.male,
    age: 30,
    heightCm: 175,
    weightKg: 75,
    activity: ActivityLevel.moderate,
    goal: FitnessGoal.maintain,
    tdee: 2400,
    targets: MacroTargets(calories: 2400, proteinG: 120, carbG: 280, fatG: 80),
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

const _balance = MaintainBalance(
  leftKcal: 1200,
  rightKcal: 2000,
  balancedDays: 9,
  weighedDays: 14,
);

late SharedPreferences _prefs;

Widget _app(Widget home, {PetSoundBackend? sound, GoRouter? router}) {
  final overrides = [
    sharedPreferencesProvider.overrideWithValue(_prefs),
    profileProvider.overrideWith(_MaintainProfile.new),
    maintainHistoryProvider.overrideWith((ref) async => const []),
    maintainBalanceProvider.overrideWithValue(_balance),
    mindProgressProvider.overrideWithValue(computeMindProgress(9)),
    maintainTodayEntryProvider.overrideWithValue(null),
    if (sound != null) ...[
      petSoundBackendProvider.overrideWithValue(sound),
      petSoundEnabledProvider.overrideWith(_SoundOn.new),
    ],
  ];
  if (router != null) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.light,
        locale: const Locale('zh'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('zh'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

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

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });

  testWidgets('maintain goal shows the balance scale and mind state', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(const PetHomePage()));
    await tester.pump(const Duration(seconds: 1));

    expect(
      find.byKey(const ValueKey('maintain-balance-scale')),
      findsOneWidget,
    );
    final scale = tester.widget<BalanceScale>(find.byType(BalanceScale));
    expect(scale.tiltRadians, greaterThan(0)); // surplus side heavier
    expect(scale.leftValue, '−1,200');
    expect(scale.rightValue, '+2,000');
    expect(find.text('净 +800 kcal · ≈+0.1 kg'), findsOneWidget);
    expect(find.text('心定 · 2层'), findsOneWidget);
    expect(find.textContaining('今日尚未上秤'), findsOneWidget);
    expect(find.byTooltip('喂养记录'), findsNothing);
    expect(find.byTooltip('成长图鉴'), findsNothing);
    expect(find.byTooltip('天秤记录'), findsOneWidget);
    expect(find.byTooltip('心境图鉴'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with sound on: hall ambience loops; leaving stops it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = _FakeSound();

    await tester.pumpWidget(_app(const PetHomePage(), sound: sound));
    await tester.pump();
    expect(find.byKey(const ValueKey('petSoundToggle')), findsOneWidget);
    expect(sound.calls, ['loop maintain/scale_hall.m4a']);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(sound.calls, [
      'loop maintain/scale_hall.m4a',
      'effect maintain/scale_crack.m4a',
    ]);

    await tester.tap(find.byKey(const ValueKey('maintain-balance-scale')));
    await tester.pump();
    expect(sound.calls, [
      'loop maintain/scale_hall.m4a',
      'effect maintain/scale_crack.m4a',
      'effect maintain/scale_crack.m4a',
    ]);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(sound.calls.last, 'stopLoop');
  });

  testWidgets('with sound on: popping settings loops the hall again', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = _FakeSound();
    final router = _petRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      _app(const PetHomePage(), sound: sound, router: router),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('maintain-balance-scale')),
      findsOneWidget,
    );
    expect(sound.calls, contains('loop maintain/scale_hall.m4a'));

    router.push('/profile/pet/settings');
    await _run(tester, 400);
    expect(find.byType(GoalPickerPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _run(tester, 600);
    await tester.pump();
    expect(find.byType(GoalPickerPage), findsNothing);
    expect(
      find.byKey(const ValueKey('maintain-balance-scale')),
      findsOneWidget,
    );

    final lastStop = sound.calls.lastIndexOf('stopLoop');
    expect(lastStop, greaterThanOrEqualTo(0));
    expect(
      sound.calls.sublist(lastStop),
      contains('loop maintain/scale_hall.m4a'),
    );
  });

  testWidgets('with sound on: drag right half down cracks; tap still works', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = _FakeSound();

    await tester.pumpWidget(_app(const PetHomePage(), sound: sound));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(sound.calls, [
      'loop maintain/scale_hall.m4a',
      'effect maintain/scale_crack.m4a',
    ]);

    // Midline is the right half (`localX < width/2` is left). Stay near
    // center so the pointer is on-screen if the surface is narrower than
    // the laid-out scale.
    final start = tester.getCenter(find.byType(BalanceScale));
    final gesture = await tester.startGesture(start);
    await tester.pump();
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(sound.calls, [
      'loop maintain/scale_hall.m4a',
      'effect maintain/scale_crack.m4a',
      'effect maintain/scale_crack.m4a',
    ]);

    await tester.tap(find.byKey(const ValueKey('maintain-balance-scale')));
    await tester.pump();
    expect(sound.calls, [
      'loop maintain/scale_hall.m4a',
      'effect maintain/scale_crack.m4a',
      'effect maintain/scale_crack.m4a',
      'effect maintain/scale_crack.m4a',
    ]);
  });

  testWidgets('profile hero card shows mind state with a scale thumbnail', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sound = _FakeSound();

    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Padding(padding: EdgeInsets.all(20), child: PetHeroCard()),
        ),
        sound: sound,
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const ValueKey('pet-balance-thumb')), findsOneWidget);
    expect(find.text('心定 · 2层'), findsOneWidget);
    expect(sound.calls.where((c) => c.startsWith('effect')), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
