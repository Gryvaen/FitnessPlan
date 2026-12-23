import 'dart:convert';

import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/diet_strategy_repository.dart';
import 'package:diet/data/repositories/workout_repository.dart';
import 'package:diet/domain/calendar_day.dart';
import 'package:diet/domain/diet_plan.dart';
import 'package:diet/domain/diet_strategy.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:diet/ui/today/today_page.dart';
import 'package:diet/ui/today/today_summary_widgets.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

UserProfile _profile() => UserProfile(
  sex: Sex.male,
  age: 30,
  heightCm: 175,
  weightKg: 75,
  activity: ActivityLevel.moderate,
  goal: FitnessGoal.cut,
  targets: const MacroTargets(
    calories: 2000,
    proteinG: 150,
    carbG: 215,
    fatG: 60,
  ),
  targetWeightKg: 70,
  bmr: 1700,
  tdee: 2400,
  dailyDeficit: 400,
  calorieStandardSince: DateTime(2026, 1, 1),
);

class _Harness {
  _Harness(this.db, this.prefs, this.container);

  final AppDatabase db;
  final SharedPreferences prefs;
  final ProviderContainer container;
}

Future<_Harness> _harness({Map<String, Object> extraPrefs = const {}}) async {
  SharedPreferences.setMockInitialValues({
    'user_profile': jsonEncode(_profile().toJson()),
    ...extraPrefs,
  });
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
    ],
  );
  return _Harness(db, prefs, container);
}

Widget _app(
  _Harness h, {
  AppThemeId theme = AppThemeId.fresh,
  Locale locale = const Locale('en'),
}) {
  final router = GoRouter(
    initialLocation: '/today',
    routes: [
      GoRoute(path: '/today', builder: (_, _) => const TodayPage()),
      GoRoute(
        path: '/log-meal',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('LOG_MEAL_PAGE'))),
      ),
      GoRoute(
        path: '/profile/nutrition',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('NUTRITION_PAGE'))),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: h.container,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.ofId(theme),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      routerConfig: router,
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Harness h, {
  Size size = const Size(360, 800),
  double textScale = 1.0,
  AppThemeId theme = AppThemeId.fresh,
  Locale locale = const Locale('en'),
}) async {
  await tester.binding.setSurfaceSize(size);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(_app(h, theme: theme, locale: locale));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(seconds: 1));
}

/// The water cup runs a gentle looping wave animation, so `pumpAndSettle`
/// would never return; advance time explicitly instead.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

/// Fails the test if any layout overflow was reported by the framework.
void _expectNoOverflow(WidgetTester tester) {
  final error = tester.takeException();
  expect(error, isNull, reason: 'layout error: $error');
}

/// Scrolls the page until [finder] is built and visible, then returns it.
///
/// The page body is a horizontal [PageView] (from `SwipeTabView`) wrapping a
/// vertical `ListView`, so `find.byType(Scrollable).first` can bind to the
/// outer pager instead of the list — harmless while everything fits on
/// screen without scrolling, but it silently stops finding anything the
/// moment the page actually needs a vertical scroll. Target the down-axis
/// Scrollable explicitly instead.
Future<Finder> _show(WidgetTester tester, Finder finder) async {
  final verticalScrollable = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  );
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: verticalScrollable.first,
  );
  await _settle(tester);
  return finder;
}

Finder _semantic(String label) =>
    find.bySemanticsLabel(RegExp(RegExp.escape(label)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Harness h;

  setUp(() async {
    h = await _harness();
  });

  tearDown(() async {
    h.container.dispose();
    await h.db.close();
  });

  group('today hero card layout', () {
    testWidgets('stopping a carb cycle clears today label and keeps history', (
      tester,
    ) async {
      final today = CalendarDay.todayLocal();
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final schedule = CarbCycleSchedule.defaultFor(4);
      final rates = CarbCycleRates.defaults();
      final cycle = CarbCyclePlanner.compute(
        referenceWeightKg: 75,
        rates: rates,
        schedule: schedule,
      );
      final repo = h.container.read(dietStrategyRepositoryProvider);
      await repo.createPlan(
        DietStrategyPlanDraft(
          kind: DietStrategyKind.carbCycle,
          effectiveFrom: yesterday,
          referenceWeightKg: 75,
          estimatedTdee: 2400,
          baseEnergy: cycle.cycleAverageEnergy,
          schedule: schedule,
          carbCycleRates: rates,
        ),
        now: yesterday,
      );
      await _pump(tester, h);
      expect(find.textContaining('Low-carb day'), findsOneWidget);
      expect(
        h.container.read(selectedDayTargetProvider).value?.source,
        TargetSource.strategy,
      );

      await h.container.read(dietStrategyActionsProvider).cancelPlan();
      await tester.pump();
      expect(find.textContaining('Low-carb day'), findsNothing);
      await _settle(tester);
      expect(find.textContaining('Low-carb day'), findsNothing);
      expect(find.text('Cut'), findsOneWidget);
      final todayTarget = h.container.read(selectedDayTargetProvider).value;
      expect(todayTarget?.source, TargetSource.profile);
      expect(todayTarget?.calories, 2000);

      h.container.read(selectedDayProvider.notifier).setDay(yesterday);
      await _settle(tester);
      expect(find.textContaining('Low-carb day'), findsOneWidget);
      expect(
        h.container.read(selectedDayTargetProvider).value?.source,
        TargetSource.strategy,
      );
      h.container.read(selectedDayProvider.notifier).goToToday();
      await _settle(tester);
      expect(find.textContaining('Low-carb day'), findsNothing);
      expect(
        h.container.read(selectedDayTargetProvider).value?.source,
        TargetSource.profile,
      );
    });

    testWidgets('rest marker follows the calorie heading with a separator', (
      tester,
    ) async {
      final today = CalendarDay.todayLocal();
      final markers = h.container.read(dayMarkerRepositoryProvider);
      await markers.setRestDay(today);
      // Wide enough that the 22px section heading (Ahem test font is very
      // wide) and the marker still share one line.
      await _pump(tester, h, size: const Size(800, 800));

      expect(find.text('Cut'), findsOneWidget);
      expect(find.text('Rest day'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('todayDayMarkerStatus')),
        findsOneWidget,
      );
      final heading = find.text('Today calories');
      final marker = find.byKey(const ValueKey('todayDayMarkerStatus'));
      expect(
        find.descendant(of: marker, matching: find.text('|')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(marker).dx,
        greaterThan(tester.getTopRight(heading).dx),
      );
      expect(
        (tester.getCenter(marker).dy - tester.getCenter(heading).dy).abs(),
        lessThan(8),
      );
      _expectNoOverflow(tester);
    });

    testWidgets('historical cheat marker follows the selected date', (
      tester,
    ) async {
      final today = CalendarDay.todayLocal();
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      await h.container
          .read(dayMarkerRepositoryProvider)
          .setCheatMeal(yesterday);
      h.container.read(selectedDayProvider.notifier).setDay(yesterday);
      await _pump(tester, h);

      expect(find.text('Cut'), findsOneWidget);
      expect(find.text('Cheat day'), findsOneWidget);
      expect(find.text('Rest day'), findsNothing);
      expect(
        find.byKey(const ValueKey('todayDayMarkerStatus')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('todayDayMarkerStatus')),
          matching: find.text('|'),
        ),
        findsOneWidget,
      );
      _expectNoOverflow(tester);
    });

    testWidgets('a past maintain day keeps its label after switching back '
        'to cut', (tester) async {
      final today = CalendarDay.todayLocal();
      final yesterday = CalendarDay.addDays(today, -1);
      await h.db
          .into(h.db.dailyNutritionTargets)
          .insertOnConflictUpdate(
            DailyNutritionTargetsCompanion.insert(
              date: StrategyDates.encode(yesterday),
              calories: 2069,
              proteinG: 136,
              carbG: 258.9,
              fatG: 54.4,
              estimatedTdee: const Value(2068.5),
              source: TargetSource.profile.name,
              reason: const Value(DailyNutritionTarget.maintainReasonTag),
              updatedAt: DateTime.now(),
            ),
          );
      h.container.read(selectedDayProvider.notifier).setDay(yesterday);
      await _pump(tester, h);

      expect(find.textContaining('Balanced maintenance'), findsOneWidget);
      expect(find.text('Fat-loss strategy available'), findsNothing);

      h.container.read(selectedDayProvider.notifier).goToToday();
      await _settle(tester);
      expect(find.textContaining('Balanced maintenance'), findsNothing);
      expect(find.text('Fat-loss strategy available'), findsOneWidget);
    });

    testWidgets('Chinese rest marker stays beside the heading at 360px', (
      tester,
    ) async {
      await h.container
          .read(dayMarkerRepositoryProvider)
          .setRestDay(CalendarDay.todayLocal());
      await _pump(tester, h, locale: const Locale('zh'));

      final heading = find.text('今日热量');
      final marker = find.byKey(const ValueKey('todayDayMarkerStatus'));
      expect(find.text('休息日'), findsOneWidget);
      expect(
        tester.getTopLeft(marker).dx,
        greaterThan(tester.getTopRight(heading).dx),
      );
      expect(
        (tester.getCenter(marker).dy - tester.getCenter(heading).dy).abs(),
        lessThan(8),
      );
      _expectNoOverflow(tester);
    });

    testWidgets('switching dates updates the separate marker status', (
      tester,
    ) async {
      final today = CalendarDay.todayLocal();
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final markers = h.container.read(dayMarkerRepositoryProvider);
      await markers.setRestDay(today);
      await markers.setCheatMeal(yesterday);
      await _pump(tester, h);
      expect(find.text('Rest day'), findsOneWidget);

      h.container.read(selectedDayProvider.notifier).setDay(yesterday);
      await _settle(tester);
      expect(find.text('Cheat day'), findsOneWidget);
      expect(find.text('Rest day'), findsNothing);

      h.container.read(selectedDayProvider.notifier).goToToday();
      await _settle(tester);
      expect(find.text('Rest day'), findsOneWidget);
      expect(find.text('Cheat day'), findsNothing);
      _expectNoOverflow(tester);
    });

    testWidgets('four macro columns on a 360px screen without overflow', (
      tester,
    ) async {
      await _pump(tester, h);
      _expectNoOverflow(tester);

      expect(find.byKey(const ValueKey('todayDayMarkerStatus')), findsNothing);

      expect(find.text('Protein'), findsOneWidget);
      expect(find.text('Carbs'), findsOneWidget);
      expect(find.text('Fat'), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);
      // The water cup sits inside the hero card, not in its own card.
      expect(_semantic('Add 250 ml water'), findsOneWidget);

      final protein = tester.getTopLeft(find.text('Protein'));
      final water = tester.getTopLeft(find.text('Water'));
      // Same row: identical vertical position, water to the far right.
      expect((protein.dy - water.dy).abs(), lessThan(1));
      expect(water.dx, greaterThan(protein.dx));
    });

    testWidgets('large text (1.3x) still fits four columns', (tester) async {
      await _pump(tester, h, textScale: 1.3);
      _expectNoOverflow(tester);
      expect(find.text('Water'), findsOneWidget);
    });

    testWidgets(
      'value / target wrap instead of overflowing when water is high',
      (tester) async {
        final today = CalendarDay.todayLocal();
        await h.container
            .read(waterRepositoryProvider)
            .setMlForDay(today, 1250);
        await _pump(tester, h);
        _expectNoOverflow(tester);
        expect(find.textContaining('1250'), findsWidgets);
      },
    );
  });

  group('maintain goal', () {
    Future<int> switchToMaintain() async {
      final p = h.container.read(profileProvider)!;
      final saved = await h.container
          .read(profileProvider.notifier)
          .save(
            sex: p.sex,
            age: p.age,
            heightCm: p.heightCm,
            weightKg: p.weightKg,
            activity: p.activity,
            goal: FitnessGoal.maintain,
          );
      return saved.targets.calories;
    }

    Future<void> eat(double kcal) async {
      final db = h.db;
      final foodId = await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: 'Test meal',
              category: 'test',
              kcalPer100: kcal,
              proteinPer100: 0,
              carbPer100: 0,
              fatPer100: 0,
            ),
          );
      await db
          .into(db.mealEntries)
          .insert(
            MealEntriesCompanion.insert(
              date: CalendarDay.todayLocal(),
              mealType: MealType.lunch.name,
              foodId: foodId,
              foodName: 'Test meal',
              grams: 100,
              calories: kcal,
              proteinG: 0,
              carbG: 0,
              fatG: 0,
            ),
          );
    }

    Text overFigure(WidgetTester tester, int amount) => tester.widget<Text>(
      find.byWidgetPredicate((w) => w is Text && w.data == '$amount').first,
    );

    testWidgets('slightly over the target stays neutral inside the band', (
      tester,
    ) async {
      final target = await switchToMaintain();
      await eat(target + 50.0);
      await _pump(tester, h, size: const Size(600, 900));

      expect(find.textContaining('Balanced maintenance · band '), findsOne);
      expect(find.text('Over'), findsOneWidget);
      expect(overFigure(tester, 50).style?.color, isNot(AppColors.warning));
      _expectNoOverflow(tester);
    });

    testWidgets('above the band turns red', (tester) async {
      final target = await switchToMaintain();
      final over = (target * 0.2).round();
      await eat(target + over.toDouble());
      await _pump(tester, h, size: const Size(600, 900));

      expect(overFigure(tester, over).style?.color, AppColors.warning);
    });
  });

  group('bulk goal', () {
    Future<int> switchToBulk() async {
      final p = h.container.read(profileProvider)!;
      final saved = await h.container
          .read(profileProvider.notifier)
          .save(
            sex: p.sex,
            age: p.age,
            heightCm: p.heightCm,
            weightKg: p.weightKg,
            activity: p.activity,
            goal: FitnessGoal.bulk,
          );
      return saved.targets.calories;
    }

    Future<void> eat(double kcal) async {
      final db = h.db;
      final foodId = await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: 'Test meal',
              category: 'test',
              kcalPer100: kcal,
              proteinPer100: 0,
              carbPer100: 0,
              fatPer100: 0,
            ),
          );
      await db
          .into(db.mealEntries)
          .insert(
            MealEntriesCompanion.insert(
              date: CalendarDay.todayLocal(),
              mealType: MealType.lunch.name,
              foodId: foodId,
              foodName: 'Test meal',
              grams: 100,
              calories: kcal,
              proteinG: 0,
              carbG: 0,
              fatG: 0,
            ),
          );
    }

    Text overFigure(WidgetTester tester, int amount) => tester.widget<Text>(
      find.byWidgetPredicate((w) => w is Text && w.data == '$amount').first,
    );

    testWidgets('eating into the surplus band stays neutral', (tester) async {
      final target = await switchToBulk();
      final over = (target * 0.05).round();
      await eat(target + over.toDouble());
      await _pump(tester, h, size: const Size(600, 900));

      // The chip shows the band: target … target + 10%.
      expect(find.textContaining(' · band $target–'), findsOne);
      expect(overFigure(tester, over).style?.color, isNot(AppColors.warning));
      _expectNoOverflow(tester);
    });

    testWidgets('past the band turns red', (tester) async {
      final target = await switchToBulk();
      final over = (target * 0.2).round();
      await eat(target + over.toDouble());
      await _pump(tester, h, size: const Size(600, 900));

      expect(overFigure(tester, over).style?.color, AppColors.warning);
    });
  });

  group('open sections', () {
    testWidgets('workout and meal empty states render inline by default', (
      tester,
    ) async {
      await _pump(tester, h);
      // No expand/collapse: the workout empty state shows straight away.
      expect(find.text('No workout planned yet'), findsOneWidget);
      // The meals empty state sits lower down the page.
      await _show(tester, find.text('No meals logged yet'));
      expect(find.text('No meals logged yet'), findsOneWidget);
      _expectNoOverflow(tester);
    });

    testWidgets('plain plus on logs opens the log flow', (tester) async {
      await _pump(tester, h);

      final plus = await _show(tester, _semantic('Log meal'));
      expect(plus, findsOneWidget);
      // Plain icon: no circular background / border / shadow.
      expect(
        find.ancestor(of: plus, matching: find.byType(FilledButton)),
        findsNothing,
      );
      expect(
        find.ancestor(of: plus, matching: find.byType(FloatingActionButton)),
        findsNothing,
      );
      final size = tester.getSize(plus);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));

      await tester.ensureVisible(plus);
      await _settle(tester);
      await tester.tap(
        find.descendant(of: plus, matching: find.byType(InkResponse)),
      );
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('LOG_MEAL_PAGE'), findsOneWidget);
    });

    Future<void> seedTodayAndYesterday() async {
      final db = h.db;
      final foodId = await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: 'Test rice',
              category: 'test',
              kcalPer100: 100,
              proteinPer100: 2,
              carbPer100: 22,
              fatPer100: 0.5,
            ),
          );
      final today = CalendarDay.todayLocal();
      for (final (day, type) in [
        (today, MealType.breakfast),
        (today, MealType.lunch),
        (CalendarDay.addDays(today, -1), MealType.dinner),
      ]) {
        await db
            .into(db.mealEntries)
            .insert(
              MealEntriesCompanion.insert(
                date: day,
                mealType: type.name,
                foodId: foodId,
                foodName: 'Test rice',
                grams: 100,
                calories: 100,
                proteinG: 2,
                carbG: 22,
                fatG: 0.5,
              ),
            );
      }
    }

    Future<void> openClearDayDialog(WidgetTester tester) async {
      final more = await _show(tester, find.byTooltip('More'));
      await tester.tap(more);
      await _settle(tester);
      await tester.tap(find.text('Delete all of today’s logs'));
      await _settle(tester);
      expect(
        find.text('Delete all 2 meal logs from today? This can’t be undone.'),
        findsOneWidget,
      );
    }

    testWidgets('more menu deletes all of today’s meal logs', (tester) async {
      await seedTodayAndYesterday();
      await _pump(tester, h);
      await openClearDayDialog(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await _settle(tester);
      final meals = h.container.read(mealRepositoryProvider);
      final today = CalendarDay.todayLocal();
      expect(await meals.forDay(today), isEmpty);
      expect(await meals.forDay(CalendarDay.addDays(today, -1)), hasLength(1));
      expect(find.text('Deleted 2 logs'), findsOneWidget);
    });

    testWidgets('cancelling the delete-all dialog keeps today’s logs', (
      tester,
    ) async {
      await seedTodayAndYesterday();
      await _pump(tester, h);
      await openClearDayDialog(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _settle(tester);
      final meals = h.container.read(mealRepositoryProvider);
      expect(await meals.forDay(CalendarDay.todayLocal()), hasLength(2));
    });

    Future<void> seedTodayWorkout() async {
      final repo = h.container.read(workoutRepositoryProvider);
      final ids = [
        for (final name in ['Test press', 'Test squat'])
          await repo.addCustomExercise(
            name: name,
            unit: ExerciseUnit.reps,
            category: 'chest',
          ),
      ];
      final planId = await repo.createPlan(
        name: 'Test plan',
        items: [
          for (final (i, id) in ids.indexed)
            PlanDraftItem(
              exerciseId: id,
              exerciseName: 'Test exercise $i',
              targetSets: 3,
              targetReps: 10,
            ),
        ],
      );
      await repo.applyPlanToDay(planId: planId, day: CalendarDay.todayLocal());
    }

    Future<void> openClearWorkoutsDialog(WidgetTester tester) async {
      final more = await _show(
        tester,
        find.byKey(const ValueKey('today-workout-more')),
      );
      await tester.tap(more);
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('today-clear-day-workouts')));
      await _settle(tester);
      expect(
        find.text(
          'Delete all 2 exercises from today, including logged sets? '
          'This can’t be undone.',
        ),
        findsOneWidget,
      );
    }

    testWidgets(
      'brush tallies update when completing and undoing an exercise',
      (tester) async {
        await seedTodayWorkout();
        final repo = h.container.read(workoutRepositoryProvider);
        final today = CalendarDay.todayLocal();
        final first = (await repo.daySnapshot(
          today,
        )).groups.single.items.first.item;
        await repo.logSet(
          day: today,
          exerciseId: first.exerciseId,
          exerciseName: first.exerciseName,
          dayWorkoutItemId: first.id,
          reps: 10,
        );
        await _pump(tester, h);
        await tester.tap(await _show(tester, find.text('Test plan')));
        await _settle(tester);

        Finder progress(String value) => find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.value == value,
        );
        expect(progress('1/3'), findsOneWidget);
        expect(progress('0/3'), findsOneWidget);
        await tester.tap(progress('1/3'));
        await _settle(tester);
        expect(progress('3/3'), findsOneWidget);
        final title = tester.widget<Text>(find.text(first.exerciseName));
        expect(title.style?.decoration, isNot(TextDecoration.lineThrough));
        await tester.tap(progress('3/3'));
        await _settle(tester);
        expect(progress('3/3'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('workout more menu deletes all of today’s workouts', (
      tester,
    ) async {
      await seedTodayWorkout();
      await _pump(tester, h);
      await openClearWorkoutsDialog(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await _settle(tester);
      final repo = h.container.read(workoutRepositoryProvider);
      expect(await repo.dayWorkoutsFor(CalendarDay.todayLocal()), isEmpty);
      expect(find.text('Deleted 2 exercises'), findsOneWidget);
    });

    testWidgets('cancelling the delete-all workouts dialog keeps them', (
      tester,
    ) async {
      await seedTodayWorkout();
      await _pump(tester, h);
      await openClearWorkoutsDialog(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _settle(tester);
      final repo = h.container.read(workoutRepositoryProvider);
      expect(await repo.dayWorkoutsFor(CalendarDay.todayLocal()), hasLength(1));
    });

    testWidgets('plain plus on workout opens the plan picker', (tester) async {
      await _pump(tester, h);
      final plus = _semantic("Add today's workout");
      expect(plus, findsOneWidget);
      await tester.tap(plus);
      await tester.pump(const Duration(milliseconds: 500));
      // The empty state stays put (the picker is a sheet / dialog).
      expect(find.text('No workout planned yet'), findsOneWidget);
    });
  });

  group('water cup', () {
    testWidgets('cup adds 250 ml, lid undoes, never below zero', (
      tester,
    ) async {
      await _pump(tester, h);
      final today = CalendarDay.todayLocal();
      final water = h.container.read(waterRepositoryProvider);

      await tester.tap(_semantic('Undo 250 ml water'), warnIfMissed: false);
      await _settle(tester);
      expect(await water.mlForDay(today), 0);

      await tester.tap(_semantic('Add 250 ml water'));
      await _settle(tester);
      expect(await water.mlForDay(today), 250);
      await tester.tap(_semantic('Add 250 ml water'));
      await _settle(tester);
      expect(await water.mlForDay(today), 500);

      await tester.tap(_semantic('Undo 250 ml water'));
      await _settle(tester);
      expect(await water.mlForDay(today), 250);
      await tester.tap(_semantic('Undo 250 ml water'));
      await _settle(tester);
      expect(await water.mlForDay(today), 0);
      await tester.tap(_semantic('Undo 250 ml water'), warnIfMissed: false);
      await _settle(tester);
      expect(await water.mlForDay(today), 0);
      _expectNoOverflow(tester);
    });

    testWidgets('water entries fill the cup and update the water macro', (
      tester,
    ) async {
      final id = await h.db
          .into(h.db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: '水',
              category: '饮料',
              kcalPer100: 0,
              proteinPer100: 0,
              carbPer100: 0,
              fatPer100: 0,
              waterMlPer100: const Value(100),
            ),
          );
      final food = await (h.db.select(
        h.db.foodItems,
      )..where((f) => f.id.equals(id))).getSingle();
      await _pump(tester, h);
      expect(find.textContaining('0'), findsWidgets);
      final entryId = await h.container
          .read(mealRepositoryProvider)
          .add(
            date: CalendarDay.todayLocal(),
            mealType: MealType.lunch,
            food: food,
            grams: 500,
          );
      await _settle(tester);
      expect(find.textContaining('500'), findsWidgets);
      expect(
        tester.widget<WaterCupControl>(find.byType(WaterCupControl)).progress,
        500 / 2000,
      );
      expect(
        (await h.container
                .read(mealRepositoryProvider)
                .forDay(CalendarDay.todayLocal()))
            .fold<double>(0, (sum, e) => sum + e.calories),
        0,
      );
      await h.container.read(mealRepositoryProvider).delete(entryId);
      await _settle(tester);
      expect(
        tester.widget<WaterCupControl>(find.byType(WaterCupControl)).progress,
        0,
      );
    });

    testWidgets(
      'lid undo only subtracts cup taps and is disabled for food-only water',
      (tester) async {
        final id = await h.db
            .into(h.db.foodItems)
            .insert(
              FoodItemsCompanion.insert(
                name: '水',
                category: '饮料',
                kcalPer100: 0,
                proteinPer100: 0,
                carbPer100: 0,
                fatPer100: 0,
                waterMlPer100: const Value(100),
              ),
            );
        final food = await (h.db.select(
          h.db.foodItems,
        )..where((f) => f.id.equals(id))).getSingle();
        await _pump(tester, h);
        final today = CalendarDay.todayLocal();
        final water = h.container.read(waterRepositoryProvider);
        await h.container
            .read(mealRepositoryProvider)
            .add(date: today, mealType: MealType.lunch, food: food, grams: 500);
        await _settle(tester);
        expect(await water.totalMlForDay(today), 500);
        expect(await water.mlForDay(today), 0);
        await tester.tap(_semantic('Undo 250 ml water'), warnIfMissed: false);
        await _settle(tester);
        expect(await water.totalMlForDay(today), 500);
        expect(
          (await h.container.read(mealRepositoryProvider).forDay(today))
              .single
              .waterMl,
          500,
        );

        await tester.tap(_semantic('Add 250 ml water'));
        await _settle(tester);
        expect(await water.totalMlForDay(today), 750);
        expect(await water.mlForDay(today), 250);
        await tester.tap(_semantic('Undo 250 ml water'));
        await _settle(tester);
        expect(await water.mlForDay(today), 0);
        expect(await water.totalMlForDay(today), 500);
        expect(
          (await h.container.read(mealRepositoryProvider).forDay(today))
              .single
              .waterMl,
          500,
        );
      },
    );

    testWidgets('over-goal shows the real number', (tester) async {
      final today = CalendarDay.todayLocal();
      await h.container.read(waterRepositoryProvider).setMlForDay(today, 2750);
      await _pump(tester, h);
      _expectNoOverflow(tester);
      expect(find.textContaining('2750'), findsWidgets);
    });
  });

  group('themes', () {
    for (final id in [AppThemeId.fresh, AppThemeId.graphite]) {
      testWidgets('day marker status fits ${id.name} at 360px', (tester) async {
        await h.container
            .read(dayMarkerRepositoryProvider)
            .setRestDay(CalendarDay.todayLocal());
        await _pump(tester, h, theme: id);
        expect(
          find.byKey(const ValueKey('todayDayMarkerStatus')),
          findsOneWidget,
        );
        expect(find.text('Rest day'), findsOneWidget);
        _expectNoOverflow(tester);
      });
    }

    for (final id in AppThemeId.presets) {
      testWidgets('renders today page in ${id.name}', (tester) async {
        await _pump(tester, h, theme: id);
        _expectNoOverflow(tester);
        expect(find.text('Water'), findsOneWidget);
      });
    }

    test('stored theme id is restored on start', () async {
      final saved = await _harness(extraPrefs: {'app_theme_id': 'graphite'});
      expect(saved.container.read(themeProvider), AppThemeId.graphite);
      saved.container.dispose();
      await saved.db.close();
    });

    test('legacy theme ids map to a current theme', () async {
      final legacy = await _harness(extraPrefs: {'app_theme_id': 'night'});
      expect(legacy.container.read(themeProvider), AppThemeId.graphite);
      legacy.container.dispose();
      await legacy.db.close();
    });

    test('new users get Fresh Green', () async {
      expect(h.container.read(themeProvider), AppThemeId.fresh);
    });

    test('selecting a theme persists across a fresh container', () async {
      await h.container
          .read(themeProvider.notifier)
          .select(AppThemeId.graphite);
      final again = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(h.prefs),
          databaseProvider.overrideWithValue(h.db),
        ],
      );
      expect(again.read(themeProvider), AppThemeId.graphite);
      again.dispose();
    });
  });
}
