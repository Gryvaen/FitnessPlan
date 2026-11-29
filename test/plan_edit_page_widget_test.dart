import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/workout_repository.dart';
import 'package:diet/domain/calendar_day.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations_ext.dart';
import 'package:diet/providers/core_providers.dart';
import 'package:diet/providers/workout_providers.dart';
import 'package:diet/ui/records/plan_edit_page.dart';
import 'package:diet/ui/today/today_workout_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Reproduces the "首页今日训练 → 查看详情 → 点计划名字行" entry point
// (today_workout_card._editGroupPlan, which opens the plan editor sheet)
// to check that PlanEditPage actually pre-fills the name + exercise rows
// instead of opening empty.

late AppDatabase _db;
late WorkoutRepository _repo;
late ProviderContainer _container;

Future<void> _setUp() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  _db = AppDatabase.forTesting(NativeDatabase.memory());
  _repo = WorkoutRepository(_db);
  _container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(_db),
    ],
  );
}

Widget _app(Widget child) {
  final router = GoRouter(
    initialLocation: '/plan',
    routes: [GoRoute(path: '/plan', builder: (_, _) => child)],
  );
  return UncontrolledProviderScope(
    container: _container,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

Widget _detailsNavigationApp(DateTime day, {ProviderContainer? container}) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => showDayWorkoutDetails(context, day),
              child: const Text('打开训练详情'),
            ),
          ),
        ),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container ?? _container,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

void main() {
  setUp(_setUp);
  tearDown(() async {
    _container.dispose();
    await _db.close();
  });

  testWidgets('training detail sheet switches dates and loads that day', (
    tester,
  ) async {
    final today = CalendarDay.todayLocal();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final workoutId = await _db
        .into(_db.dayWorkouts)
        .insert(DayWorkoutsCompanion.insert(date: yesterday));
    await _db
        .into(_db.dayWorkoutItems)
        .insert(
          DayWorkoutItemsCompanion.insert(
            dayWorkoutId: workoutId,
            exerciseId: 1,
            exerciseName: '昨日测试动作',
            targetSets: 1,
            targetReps: 10,
          ),
        );
    final yesterdaySnapshot = await _repo.daySnapshot(yesterday);
    final container = ProviderContainer(
      overrides: [
        dayWorkoutProvider.overrideWith(
          (ref, day) => Stream.value(
            CalendarDay.dayOnly(day) == yesterday
                ? yesterdaySnapshot
                : const DayWorkoutSnapshot(),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(_detailsNavigationApp(today, container: container));
    await tester.tap(find.text('打开训练详情'));
    await tester.pumpAndSettle();
    expect(find.text('今日训练'), findsOneWidget);
    expect(find.text('昨日测试动作'), findsNothing);
    expect(find.byTooltip('后一天'), findsNothing);
    expect(find.byTooltip('回到今日'), findsNothing);

    await tester.tap(find.byTooltip('前一天'));
    await tester.pumpAndSettle();
    expect(find.text('当日训练'), findsOneWidget);
    expect(find.text('昨日测试动作'), findsWidgets);
    expect(
      find.text(AppDates.mdWithWeekday(yesterday, const Locale('zh'))),
      findsOneWidget,
    );

    await tester.longPress(find.byTooltip('回到今日'));
    await tester.pumpAndSettle();
    expect(find.text('今日训练'), findsOneWidget);
    expect(find.byTooltip('后一天'), findsNothing);

    await tester.tap(find.byTooltip('前一天'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('后一天'));
    await tester.pumpAndSettle();
    expect(find.text('今日训练'), findsOneWidget);
    expect(find.text('昨日测试动作'), findsNothing);
    Navigator.of(tester.element(find.byType(TodayWorkoutCard))).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('training detail sheet stops at the one-year boundary', (
    tester,
  ) async {
    final today = CalendarDay.todayLocal();
    final earliest = DateTime(today.year - 1, today.month, today.day);
    final container = ProviderContainer(
      overrides: [
        dayWorkoutProvider.overrideWith(
          (ref, day) => Stream.value(const DayWorkoutSnapshot()),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      _detailsNavigationApp(earliest, container: container),
    );
    await tester.tap(find.text('打开训练详情'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(
      find.text(AppDates.mdWithWeekday(earliest, const Locale('zh'))),
      findsOneWidget,
    );
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('前一天'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('后一天'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.text(
        AppDates.mdWithWeekday(
          DateTime(earliest.year, earliest.month, earliest.day + 1),
          const Locale('zh'),
        ),
      ),
      findsOneWidget,
    );
    Navigator.of(tester.element(find.byType(TodayWorkoutCard))).pop();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'saving from the day group editor keeps skipped exercises in the template',
    (tester) async {
      final pushupId = await _repo.addCustomExercise(
        name: '俯卧撑',
        unit: ExerciseUnit.reps,
        category: 'chest',
      );
      final squatId = await _repo.addCustomExercise(
        name: '深蹲',
        unit: ExerciseUnit.reps,
        category: 'legs',
      );
      final planId = await _repo.createPlan(
        name: '上肢计划',
        items: [
          PlanDraftItem(
            exerciseId: pushupId,
            exerciseName: '俯卧撑',
            targetSets: 3,
            targetReps: 10,
          ),
          PlanDraftItem(
            exerciseId: squatId,
            exerciseName: '深蹲',
            targetSets: 4,
            targetReps: 8,
          ),
        ],
      );
      final today = CalendarDay.todayLocal();
      await _repo.applyPlanToDay(planId: planId, day: today);
      final group = (await _repo.daySnapshot(today)).groups.single;
      await _repo.deleteDayWorkoutItem(group.items.first.item.id);

      await tester.pumpWidget(_detailsNavigationApp(today));
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开训练详情'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('上肢计划'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, '上肢计划'), findsOneWidget);
      expect(find.text('俯卧撑'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PlanEditPage),
          matching: find.text('深蹲'),
        ),
        findsOneWidget,
      );
      await tester.enterText(find.widgetWithText(TextField, '上肢计划'), '上肢计划 2');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      expect((await _repo.itemsFor(planId)).map((e) => e.exerciseId), [
        pushupId,
        squatId,
      ]);
      final saved = (await _repo.daySnapshot(today)).groups.single;
      expect(saved.workout.planName, '上肢计划 2');
      expect(saved.items.single.item.exerciseId, squatId);
    },
  );

  testWidgets(
    'leaving a plan opened from workout details restores the details and '
    'allows editing again',
    (tester) async {
      final pushupId = await _repo.addCustomExercise(
        name: '俯卧撑',
        unit: ExerciseUnit.reps,
        category: 'chest',
      );
      final planId = await _repo.createPlan(
        name: '上肢计划',
        items: [
          PlanDraftItem(
            exerciseId: pushupId,
            exerciseName: '俯卧撑',
            targetSets: 3,
            targetReps: 10,
          ),
        ],
      );
      final today = CalendarDay.todayLocal();
      await _repo.applyPlanToDay(planId: planId, day: today);

      await tester.pumpWidget(_detailsNavigationApp(today));
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开训练详情'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('上肢计划'));
      await tester.pumpAndSettle();
      expect(find.text('编辑计划'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNWidgets(2));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('上肢计划'), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);

      await tester.tap(find.text('上肢计划'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '上肢计划 2');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      expect(find.text('上肢计划 2'), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);

      await tester.tap(find.text('上肢计划 2'));
      await tester.pumpAndSettle();
      expect(find.text('编辑计划'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    'opening via the 计划 tab (no syncDay) also fills the plan name and '
    'template exercises',
    (tester) async {
      final pushupId = await _repo.addCustomExercise(
        name: '俯卧撑',
        unit: ExerciseUnit.reps,
        category: 'chest',
      );
      final planId = await _repo.createPlan(
        name: '上肢计划',
        items: [
          PlanDraftItem(
            exerciseId: pushupId,
            exerciseName: '俯卧撑',
            targetSets: 3,
            targetReps: 10,
          ),
        ],
      );

      await tester.pumpWidget(_app(PlanEditPage(planId: planId)));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, '上肢计划'), findsOneWidget);
      expect(find.text('俯卧撑'), findsOneWidget);
    },
  );

  testWidgets(
    'saving from the 计划 tab (no syncDay) still syncs today when the plan '
    'has already been "开始记录"-ed',
    (tester) async {
      final pushupId = await _repo.addCustomExercise(
        name: '俯卧撑',
        unit: ExerciseUnit.reps,
        category: 'chest',
      );
      final planId = await _repo.createPlan(
        name: '上肢计划',
        items: [
          PlanDraftItem(
            exerciseId: pushupId,
            exerciseName: '俯卧撑',
            targetSets: 3,
            targetReps: 10,
          ),
        ],
      );
      final today = CalendarDay.todayLocal();
      await _repo.applyPlanToDay(planId: planId, day: today);

      // Entered without syncDay, like tapping a plan in the 计划 tab list.
      await tester.pumpWidget(_app(PlanEditPage(planId: planId)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '上肢计划2');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      final snap = await _repo.daySnapshot(today);
      expect(snap.groups.single.workout.planName, '上肢计划2');
    },
  );

  testWidgets(
    'double-tapping the name in the training record renames it everywhere',
    (tester) async {
      final pushupId = await _repo.addCustomExercise(
        name: '俯卧撑',
        unit: ExerciseUnit.reps,
        category: 'chest',
      );
      final planId = await _repo.createPlan(
        name: '上肢计划',
        items: [
          PlanDraftItem(
            exerciseId: pushupId,
            exerciseName: '俯卧撑',
            targetSets: 3,
            targetReps: 10,
          ),
        ],
      );
      final today = CalendarDay.todayLocal();
      await _repo.applyPlanToDay(planId: planId, day: today);
      await _repo.logSet(
        day: today,
        exerciseId: pushupId,
        exerciseName: '俯卧撑',
        dayWorkoutItemId: (await _repo.daySnapshot(today)).items.single.item.id,
        reps: 10,
      );

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: TodayWorkoutCard(
              day: today,
              sectionPrefix: '今日',
              showDetails: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('俯卧撑'));
      await tester.pumpAndSettle();
      expect(find.text('编辑训练记录'), findsOneWidget);

      final name = find.byKey(const ValueKey('record-exercise-name'));
      await tester.tap(name);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(name);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, '保存'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '宽距俯卧撑');
      await tester.tap(find.widgetWithText(FilledButton, '保存'));
      await tester.pumpAndSettle();

      expect(find.text('宽距俯卧撑'), findsWidgets);
      final exercise = await (_db.select(
        _db.exercises,
      )..where((t) => t.id.equals(pushupId))).getSingle();
      expect(exercise.name, '宽距俯卧撑');
      expect(
        (await _repo.daySnapshot(today)).items.single.item.exerciseName,
        '宽距俯卧撑',
      );
      final plans = await _repo.listPlanSummaries();
      expect(plans.single.items.single.exerciseName, '宽距俯卧撑');
      final logs = await _db.select(_db.workoutSetLogs).get();
      expect(logs.single.exerciseName, '宽距俯卧撑');
    },
  );

  testWidgets('plan sheet only lifts above the keyboard once', (tester) async {
    await _repo.addCustomExercise(
      name: '深蹲',
      unit: ExerciseUnit.reps,
      category: 'legs',
    );
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showPlanEditSheet(context: context),
                child: const Text('新建计划'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: _container,
        child: MaterialApp.router(
          locale: const Locale('zh'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('新建计划'));
    await tester.pumpAndSettle();

    // Keyboard up: 300 logical px of an 800px-tall screen.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();

    final body = find.descendant(
      of: find.byType(PlanEditPage),
      matching: find.byType(ListView),
    );
    final appBarHeight = tester.getSize(find.byType(AppBar)).height;
    // Sheet is 0.9 * 800 - 300 tall; the body loses only the app bar, not
    // the keyboard a second time.
    expect(
      tester.getSize(body.first).height,
      moreOrLessEquals(0.9 * 800 - 300 - appBarHeight, epsilon: 1),
    );
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
