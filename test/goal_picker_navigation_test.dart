import 'dart:convert';

import 'package:diet/data/db.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/ui/pet/goal_picker_page.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _run(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// 「我的」→ 画轴页；玩法页用占位文字标出。
Future<(ProviderContainer, GoRouter)> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({
    'user_profile': jsonEncode(
      UserProfile(
        sex: Sex.male,
        age: 30,
        heightCm: 175,
        weightKg: 75,
        activity: ActivityLevel.moderate,
        goal: FitnessGoal.cut,
        targets: const MacroTargets(
          calories: 1900,
          proteinG: 150,
          carbG: 200,
          fatG: 60,
        ),
        bmr: 1700,
        tdee: 2400,
        calorieStandardSince: DateTime(2026, 1, 1),
      ).toJson(),
    ),
  });
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(
        path: '/profile',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/profile/pet/settings'),
            child: const Text('me'),
          ),
        ),
        routes: [
          GoRoute(
            path: 'pet',
            builder: (context, _) => const Scaffold(body: Text('pet home')),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (context, _) => const GoalPickerPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.binding.setSurfaceSize(const Size(412, 915));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light,
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.tap(find.text('me'));
  await _run(tester, 3500); // transition + unroll
  expect(find.byType(GoalPickerPage), findsOneWidget);
  return (container, router);
}

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

/// Tap the scroll in the middle of the wall.
Future<void> _tapCenter(WidgetTester tester) async {
  await tester.tapAt(const Offset(206, 420));
  await _run(tester, 600);
}

void main() {
  testWidgets('tapping the current goal goes straight to its home; back '
      'returns to Me', (tester) async {
    final (_, router) = await _pumpApp(tester);
    await _tapCenter(tester);
    expect(find.text('pet home'), findsOneWidget);
    expect(_path(router), '/profile/pet');

    await tester.binding.handlePopRoute();
    await _run(tester, 600);
    expect(find.text('me'), findsOneWidget);
    expect(find.byType(GoalPickerPage), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('another goal asks first; cancel stays on the picker', (
    tester,
  ) async {
    final (container, _) = await _pumpApp(tester);
    await tester.tapAt(const Offset(40, 420)); // page to maintain
    await _run(tester, 1000);
    await _tapCenter(tester);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('取消'));
    await _run(tester, 600);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(GoalPickerPage), findsOneWidget);
    expect(container.read(profileProvider)?.goal, FitnessGoal.cut);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('confirming switches and lands on the play page; back returns '
      'to Me', (tester) async {
    final (container, router) = await _pumpApp(tester);
    await tester.tapAt(const Offset(40, 420)); // page to maintain
    await _run(tester, 1000);
    await _tapCenter(tester);
    await tester.tap(find.text('确定'));
    await _run(tester, 1500);

    expect(container.read(profileProvider)?.goal, FitnessGoal.maintain);
    expect(find.text('pet home'), findsOneWidget);
    expect(_path(router), '/profile/pet');

    await tester.binding.handlePopRoute();
    await _run(tester, 600);
    expect(find.text('me'), findsOneWidget);
    expect(find.byType(GoalPickerPage), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
