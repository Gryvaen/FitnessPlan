import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/day_marker_repository.dart';
import 'package:diet/data/repositories/diet_strategy_repository.dart';
import 'package:diet/data/repositories/meal_repository.dart';
import 'package:diet/domain/calendar_day.dart';
import 'package:diet/domain/pet_ledger.dart';
import 'package:diet/domain/day_marker.dart';
import 'package:diet/domain/diet_strategy.dart';
import 'package:diet/domain/goal_period.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:diet/ui/today/deficit_date_picker.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final themeId in AppThemeId.values) {
    testWidgets('marker options stay flat in ${themeId.name} theme', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final today = CalendarDay.todayLocal();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.ofId(themeId),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDeficitDatePicker(
                  context: context,
                  initialDate: today,
                  firstDate: today,
                  lastDate: today,
                  plannedDeficit: 0,
                  mealRepository: MealRepository(db),
                  markerRepository: DayMarkerRepository(db),
                  loadTargets: (_, _) async => {},
                  loadStrategyForDay: (_) async => DietStrategyKind.carbCycle,
                ),
                child: const Text('Open calendar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open calendar'));
      await tester.pumpAndSettle();
      await _longPressDay(tester, today);
      await tester.pumpAndSettle();
      final rest = find.byKey(const ValueKey('marker-option-restDay'));
      final cheat = find.byKey(const ValueKey('marker-option-cheatMeal'));
      expect(
        find.descendant(of: rest, matching: find.byType(Material)),
        findsNothing,
      );
      expect(
        find.descendant(of: cheat, matching: find.byType(Material)),
        findsNothing,
      );
      await tester.tap(rest);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text('Rest day')).style?.color,
        AppTheme.visualsFor(themeId).accent,
      );
      expect(find.text('Delay carb cycle by one day'), findsOneWidget);
      await tester.tap(cheat);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text('Cheat day')).style?.color,
        AppTheme.visualsFor(themeId).accent,
      );
      expect(find.text('1000'), findsOneWidget);
      expect(find.text('Deduction amount'), findsNothing);
      final amount = find.byType(TextField);
      final amountToggle = find.byKey(const ValueKey('marker-penalty-toggle'));
      expect(amount, findsNothing);
      final deductionRow = find.byKey(const ValueKey('marker-deduction-row'));
      final rowSize = tester.getSize(deductionRow);
      final unitRect = tester.getRect(find.text('kcal'));
      await tester.tap(amountToggle);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(amount).focusNode!.hasFocus, isTrue);
      expect(
        tester.widget<TextField>(amount).controller!.selection,
        const TextSelection(baseOffset: 0, extentOffset: 4),
      );
      expect(tester.getSize(deductionRow), rowSize);
      expect(tester.getRect(find.text('kcal')), unitRect);
      await tester.showKeyboard(amount);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '');
      await tester.pumpAndSettle();
      expect(find.text('−'), findsOneWidget);
      expect(find.text('kcal'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(deductionRow), rowSize);
      expect(
        find.text('Enter a whole number greater than 0', findRichText: true),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Set day marker'));
      await tester.tap(find.text('Set day marker'));
      await tester.pumpAndSettle();
      expect(amount, findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(amount, findsOneWidget);
      expect(tester.widget<TextField>(amount).focusNode!.hasFocus, isTrue);
      await tester.enterText(amount, '650');
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('650'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(amount, findsNothing);
      await tester.tap(amountToggle);
      await tester.pumpAndSettle();
      expect(find.text('650'), findsOneWidget);
      await tester.ensureVisible(find.text('Set day marker'));
      await tester.tap(find.text('Set day marker'));
      await tester.pumpAndSettle();
      expect(amount, findsNothing);
      expect(tester.getSize(deductionRow), rowSize);
      await tester.tap(rest);
      await tester.pumpAndSettle();
      await tester.tap(cheat);
      await tester.pumpAndSettle();
      expect(amount, findsNothing);
      expect(find.text('650'), findsOneWidget);
    });
  }

  testWidgets(
    'outside fat loss the sheet leaves out the pet-feeding settings',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final today = CalendarDay.todayLocal();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDeficitDatePicker(
                  context: context,
                  initialDate: today,
                  firstDate: today,
                  lastDate: today,
                  plannedDeficit: 0,
                  mealRepository: MealRepository(db),
                  markerRepository: DayMarkerRepository(db),
                  loadTargets: (_, _) async => {},
                  loadStrategyForDay: (_) async => null,
                  petMarkers: false,
                ),
                child: const Text('Open calendar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open calendar'));
      await tester.pumpAndSettle();
      await _longPressDay(tester, today);
      await tester.pumpAndSettle();

      // 维持/增肌 days only get the 放纵日, with nothing to unfold.
      expect(find.byKey(const ValueKey('marker-option-restDay')), findsNothing);
      expect(
        find.byKey(const ValueKey('marker-option-carbLoad')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('marker-steps-cheatMeal')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('marker-diet-cheatMeal')), findsNothing);
      expect(find.byKey(const ValueKey('marker-deduction-row')), findsNothing);
      expect(find.textContaining('Steps count'), findsNothing);
    },
  );

  testWidgets('a leftover rest day on a 维持 day can become a cheat day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await repo.setRestDay(today);
    await _openSheetFor(
      tester,
      db,
      day: today,
      firstDate: today,
      petMarkers: false,
    );
    expect(find.byKey(const ValueKey('marker-option-restDay')), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.type, DayMarkerType.cheatMeal);
  });

  testWidgets(
    'a past cut day keeps its pet-feeding settings after leaving cut',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final today = CalendarDay.todayLocal();
      final yesterday = CalendarDay.addDays(today, -1);
      // The cut round ended yesterday; the profile is on 维持 now.
      await _openSheetFor(
        tester,
        db,
        day: yesterday,
        firstDate: yesterday,
        petMarkers: false,
        cutSegments: [PetFeedSegment(start: yesterday, end: yesterday)],
      );
      await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('marker-steps-restDay')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('marker-diet-restDay')), findsOneWidget);
    },
  );

  testWidgets('the day of a switch to 维持 only offers the cheat day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final today = CalendarDay.todayLocal();
    final yesterday = CalendarDay.addDays(today, -1);
    final weekAgo = CalendarDay.addDays(today, -7);
    // Switched today: the goal stretches give today to 维持 while the pet-feeding
    // round still ends on it.
    final goalPeriods = [
      GoalPeriod(goal: FitnessGoal.cut, start: weekAgo, end: yesterday),
      GoalPeriod(goal: FitnessGoal.maintain, start: today),
    ];
    final cutSegments = [PetFeedSegment(start: weekAgo, end: today)];
    await _openSheetFor(
      tester,
      db,
      day: today,
      firstDate: weekAgo,
      petMarkers: false,
      cutSegments: cutSegments,
      goalPeriods: goalPeriods,
    );
    expect(find.byKey(const ValueKey('marker-option-restDay')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-steps-cheatMeal')), findsNothing);

    // The day before is still a cut day. Opened on its own month: on the
    // 1st it sits on the previous page.
    await tester.pumpWidget(const SizedBox.shrink());
    await _openSheetFor(
      tester,
      db,
      day: yesterday,
      firstDate: weekAgo,
      petMarkers: false,
      cutSegments: cutSegments,
      goalPeriods: goalPeriods,
    );
    expect(find.byKey(const ValueKey('marker-option-restDay')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-steps-restDay')), findsOneWidget);
  });

  testWidgets('a booked switch to 维持 counts from its day on', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final today = CalendarDay.todayLocal();
    final tomorrow = CalendarDay.addDays(today, 1);
    final goalPeriods = [GoalPeriod(goal: FitnessGoal.cut, start: today)];
    final booked = (goal: FitnessGoal.maintain, from: tomorrow);
    await _openSheetFor(
      tester,
      db,
      day: today,
      firstDate: today,
      lastDate: tomorrow,
      goalPeriods: goalPeriods,
      bookedGoalSwitch: booked,
    );
    expect(find.byKey(const ValueKey('marker-option-restDay')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await _openSheetFor(
      tester,
      db,
      day: tomorrow,
      firstDate: today,
      lastDate: tomorrow,
      goalPeriods: goalPeriods,
      bookedGoalSwitch: booked,
    );
    expect(find.byKey(const ValueKey('marker-option-restDay')), findsNothing);
    expect(
      find.byKey(const ValueKey('marker-option-cheatMeal')),
      findsOneWidget,
    );
  });

  testWidgets('a 维持 day under a cut goal only offers the cheat day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final today = CalendarDay.todayLocal();
    final tomorrow = CalendarDay.addDays(today, 1);
    await _openSheetFor(
      tester,
      db,
      day: today,
      firstDate: today,
      cutSegments: [PetFeedSegment(start: tomorrow)],
    );
    expect(find.byKey(const ValueKey('marker-option-restDay')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-steps-cheatMeal')), findsNothing);
    expect(find.byKey(const ValueKey('marker-deduction-row')), findsNothing);
  });

  testWidgets('a leftover carb-load day outside the cycle is hidden', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await repo.setCarbLoad(today, carbPerKg: 6);
    await _openSheetFor(tester, db, day: today, firstDate: today);
    expect(find.byKey(const ValueKey('marker-option-carbLoad')), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.type, DayMarkerType.restDay);
  });

  testWidgets('calendar marker sheet saves, prefills and cancels settings', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDeficitDatePicker(
                context: context,
                initialDate: today,
                firstDate: today,
                lastDate: today,
                plannedDeficit: 0,
                mealRepository: MealRepository(db),
                markerRepository: repo,
                loadTargets: (_, _) async => {},
                loadStrategyForDay: (_) async => DietStrategyKind.carbCycle,
              ),
              child: const Text('Open calendar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open calendar'));
    await tester.pumpAndSettle();

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.text('Rest day'), findsOneWidget);
    expect(find.text('Cheat day'), findsOneWidget);
    expect(find.text('Delay carb cycle by one day'), findsNothing);
    expect(find.text('Deduct from food'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.text('1000'), findsOneWidget);
    expect((await repo.settingsForDay(today)), isNull);
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(find.text('Delay carb cycle by one day'), findsOneWidget);
    expect(find.textContaining('Diet contributes TDEE'), findsNothing);
    expect(find.text('Deduct from food'), findsNothing);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.pauseCarbCycle, isFalse);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.textContaining('Cycle unchanged'), findsOneWidget);
    expect(find.text('Delay carb cycle by one day'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delay carb cycle by one day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.pauseCarbCycle, isTrue);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.textContaining('Cycle delayed one day'), findsOneWidget);
    expect(find.text('Delay carb cycle by one day'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.text('1000'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-penalty-toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '650');
    await tester.pump();
    final dietToggle = find.byKey(const ValueKey('marker-diet-cheatMeal'));
    final stepsToggle = find.byKey(const ValueKey('marker-steps-cheatMeal'));
    await tester.tap(dietToggle);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('instead of the fixed deduction'), findsNothing);
    await tester.tap(dietToggle);
    await tester.pumpAndSettle();
    expect(find.text('650'), findsOneWidget);
    await tester.tap(stepsToggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.penaltyKcal, -650);
    expect((await repo.settingsForDay(today))!.includeSteps, isFalse);
    expect((await repo.settingsForDay(today))!.includeDiet, isFalse);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.textContaining('Deduct 650 kcal'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.text('650'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(stepsToggle).value, isFalse);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-penalty-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('650'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), '650');
    await tester.pump();
    await tester.tap(find.text('Deduct from food'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    final disabled = (await repo.settingsForDay(today))!;
    expect(disabled.penaltyKcal, 0);
    expect(disabled.cheatPenaltyKcal, 650);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.textContaining('No food deduction'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Deduct from food'));
    await tester.pumpAndSettle();
    expect(find.text('650'), findsOneWidget);
    await tester.tap(dietToggle);
    await tester.tap(stepsToggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.penaltyKcal, 0);
    expect((await repo.settingsForDay(today))!.includeSteps, isFalse);
    expect((await repo.settingsForDay(today))!.includeDiet, isFalse);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear marker'));
    await tester.pumpAndSettle();
    expect(await repo.settingsForDay(today), isNull);
  });

  Future<void> openPicker(
    WidgetTester tester,
    AppDatabase db, {
    required DateTime firstDate,
    required DietStrategyKind? strategy,
    DateTime? initialDate,
    Future<void> Function(DateTime day)? onMarkerSaved,
  }) async {
    final today = CalendarDay.todayLocal();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDeficitDatePicker(
                context: context,
                initialDate: initialDate ?? today,
                firstDate: firstDate,
                lastDate: today,
                plannedDeficit: 0,
                mealRepository: MealRepository(db),
                markerRepository: DayMarkerRepository(db),
                loadTargets: (_, _) async => {},
                loadStrategyForDay: (_) async => strategy,
                loadCarbLoadFloor: (_) async => 3.2,
                onMarkerSaved: onMarkerSaved,
              ),
              child: const Text('Open calendar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open calendar'));
    await tester.pumpAndSettle();
  }

  testWidgets('carb-load day saves its carbs and an optional delay', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await openPicker(
      tester,
      db,
      firstDate: today,
      strategy: DietStrategyKind.carbCycle,
    );
    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    final option = find.byKey(const ValueKey('marker-option-carbLoad'));
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    final stepper = find.byKey(const ValueKey('marker-carb-load-stepper'));
    expect(
      find.descendant(of: stepper, matching: find.text('7.0 g/kg')),
      findsOneWidget,
    );
    final buttons = find.descendant(
      of: stepper,
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(buttons.last).onPressed, isNull);
    await tester.tap(buttons.first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: stepper, matching: find.text('6.9 g/kg')),
      findsOneWidget,
    );
    final pause = find.byKey(const ValueKey('marker-pause-carbLoad'));
    await tester.ensureVisible(pause);
    await tester.tap(pause);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    final saved = (await repo.settingsForDay(today))!;
    expect(saved.type, DayMarkerType.carbLoad);
    expect(saved.carbLoadCarbPerKg, closeTo(6.9, 1e-9));
    expect(saved.pauseCarbCycle, isTrue);
    expect(saved.includeDiet, isTrue);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.textContaining('Carbs 6.9 g/kg'), findsOneWidget);
    expect(find.textContaining('Cycle delayed one day'), findsOneWidget);
    // A saved 冲碳日 locks the general markers until it is cleared.
    expect(
      find.text('Marked as carb-load day — clear it first'),
      findsNWidgets(2),
    );
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-pause-cheatMeal')), findsNothing);
    expect(find.byKey(const ValueKey('marker-pause-restDay')), findsNothing);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.type, DayMarkerType.carbLoad);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear marker'));
    await tester.pumpAndSettle();
    expect(await repo.settingsForDay(today), isNull);

    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.text('Marked as carb-load day — clear it first'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    final cheatPause = find.byKey(const ValueKey('marker-pause-cheatMeal'));
    await tester.ensureVisible(cheatPause);
    await tester.tap(cheatPause);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    final cheat = (await repo.settingsForDay(today))!;
    expect(cheat.type, DayMarkerType.cheatMeal);
    expect(cheat.pauseCarbCycle, isTrue);
    expect(cheat.carbLoadCarbPerKg, isNull);
  });

  testWidgets('a rest day can still be switched straight to a carb-load day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await repo.setRestDay(today);
    await openPicker(
      tester,
      db,
      firstDate: today,
      strategy: DietStrategyKind.carbCycle,
    );
    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(find.text('Marked as carb-load day — clear it first'), findsNothing);
    final option = find.byKey(const ValueKey('marker-option-carbLoad'));
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(today))!.type, DayMarkerType.carbLoad);
  });

  testWidgets('a past carb-cycle day can be marked as a carb-load day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final today = CalendarDay.todayLocal();
    final yesterday = CalendarDay.addDays(today, -1);
    final synced = <DateTime>[];
    await openPicker(
      tester,
      db,
      firstDate: yesterday,
      strategy: DietStrategyKind.carbCycle,
      // On the 1st, yesterday is only on the previous month's page.
      initialDate: yesterday,
      onMarkerSaved: (day) async => synced.add(day),
    );
    final option = find.byKey(const ValueKey('marker-option-carbLoad'));
    await _longPressDay(tester, yesterday);
    await tester.pumpAndSettle();
    expect(option, findsOneWidget);
    await tester.tap(option);
    await tester.pumpAndSettle();
    // Past cycle positions are frozen: no delay switch.
    expect(find.byKey(const ValueKey('marker-pause-carbLoad')), findsNothing);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    final saved = (await DayMarkerRepository(db).settingsForDay(yesterday))!;
    expect(saved.type, DayMarkerType.carbLoad);
    expect(synced, [yesterday]);
  });

  testWidgets('no carb-load day or cheat-day delay without a carb cycle', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final today = CalendarDay.todayLocal();
    final option = find.byKey(const ValueKey('marker-option-carbLoad'));
    await openPicker(
      tester,
      db,
      firstDate: today,
      strategy: DietStrategyKind.balanced,
    );
    await _longPressDay(tester, today);
    await tester.pumpAndSettle();
    expect(option, findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-pause-cheatMeal')), findsNothing);
  });

  testWidgets('backfilled rest day cannot delay the carb cycle', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    final yesterday = CalendarDay.addDays(today, -1);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDeficitDatePicker(
                context: context,
                initialDate: yesterday,
                firstDate: yesterday,
                lastDate: today,
                plannedDeficit: 0,
                mealRepository: MealRepository(db),
                markerRepository: repo,
                loadTargets: (_, _) async => {},
                loadStrategyForDay: (_) async => DietStrategyKind.carbCycle,
              ),
              child: const Text('Open calendar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open calendar'));
    await tester.pumpAndSettle();
    await _longPressDay(tester, yesterday);
    await tester.pumpAndSettle();
    expect(
      find.text('Marking a past day will not change later carb-cycle days.'),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(
      find.text('Marking a past day will not change later carb-cycle days.'),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('marker-pause-restDay')), findsNothing);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await repo.settingsForDay(yesterday))!.pauseCarbCycle, isFalse);
  });

  for (final kind in <DietStrategyKind?>[
    null,
    DietStrategyKind.balanced,
    DietStrategyKind.carbTaper,
  ]) {
    testWidgets(
      'rest-day cycle option is hidden for ${kind?.name ?? 'no plan'}',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final strategyRepo = DietStrategyRepository(db);
        final markerRepo = DayMarkerRepository(db);
        final today = CalendarDay.todayLocal();
        if (kind != null) {
          await strategyRepo.createPlan(
            DietStrategyPlanDraft(
              kind: kind,
              effectiveFrom: today,
              referenceWeightKg: 75,
              estimatedTdee: 2400,
              baseEnergy: 2000,
            ),
          );
        }
        await _openMarkerSheet(tester, db, markerRepo, strategyRepo, today);
        await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('marker-pause-restDay')),
          findsNothing,
        );
        expect(find.text('No carb cycle applies on this day.'), findsNothing);
        await tester.tap(find.byType(FilledButton).last);
        await tester.pumpAndSettle();
        expect(
          (await markerRepo.settingsForDay(today))!.pauseCarbCycle,
          isFalse,
        );
        await _longPressDay(tester, today);
        await tester.pumpAndSettle();
        expect(find.textContaining('Cycle unchanged'), findsNothing);
      },
    );
  }

  testWidgets('scheduled cycle is available only from its effective day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final strategyRepo = DietStrategyRepository(db);
    final markerRepo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    final tomorrow = CalendarDay.addDays(today, 1);
    await strategyRepo.createPlan(_cycleDraft(tomorrow));

    await _openMarkerSheet(tester, db, markerRepo, strategyRepo, today);
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-pause-restDay')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await _openMarkerSheet(tester, db, markerRepo, strategyRepo, tomorrow);
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Delay carb cycle by one day'),
          )
          .onChanged,
      isNotNull,
    );
    await tester.tap(find.text('Delay carb cycle by one day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await markerRepo.settingsForDay(tomorrow))!.pauseCarbCycle, isTrue);
  });

  testWidgets(
    'stopped cycle keeps a historical saved delay hidden and unchanged',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final strategyRepo = DietStrategyRepository(db);
      final markerRepo = DayMarkerRepository(db);
      final today = CalendarDay.todayLocal();
      final yesterday = CalendarDay.addDays(today, -1);
      await strategyRepo.createPlan(_cycleDraft(yesterday), now: yesterday);
      await markerRepo.setRestDay(
        yesterday,
        pauseCarbCycle: true,
        now: yesterday,
      );
      await strategyRepo.stopActivePlan(now: today);
      expect(
        (await strategyRepo.planCovering(yesterday))?.kind,
        DietStrategyKind.carbCycle,
      );
      expect(await strategyRepo.planCovering(today), isNull);

      await _openMarkerSheet(tester, db, markerRepo, strategyRepo, today);
      await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('marker-pause-restDay')), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await _openMarkerSheet(tester, db, markerRepo, strategyRepo, yesterday);
      // A past day's delay is locked, so the sheet doesn't mention it.
      expect(find.textContaining('Cycle delayed one day'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('marker-pause-restDay')), findsNothing);
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
      expect(
        (await markerRepo.settingsForDay(yesterday))!.pauseCarbCycle,
        isTrue,
      );
    },
  );

  testWidgets('saved delay is preserved when no cycle governs that day', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final strategyRepo = DietStrategyRepository(db);
    final markerRepo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await markerRepo.setRestDay(today, pauseCarbCycle: true);
    await _openMarkerSheet(tester, db, markerRepo, strategyRepo, today);
    expect(find.textContaining('Cycle delayed one day'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('marker-option-restDay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('marker-pause-restDay')), findsNothing);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await markerRepo.settingsForDay(today))!.pauseCarbCycle, isTrue);
  });

  testWidgets('switching type keeps a delay the sheet cannot edit', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final strategyRepo = DietStrategyRepository(db);
    final markerRepo = DayMarkerRepository(db);
    final today = CalendarDay.todayLocal();
    await markerRepo.setRestDay(today, pauseCarbCycle: true);
    await _openMarkerSheet(tester, db, markerRepo, strategyRepo, today);
    await tester.tap(find.byKey(const ValueKey('marker-option-cheatMeal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    final saved = (await markerRepo.settingsForDay(today))!;
    expect(saved.type, DayMarkerType.cheatMeal);
    expect(saved.pauseCarbCycle, isTrue);
  });
}

DietStrategyPlanDraft _cycleDraft(DateTime from) {
  final schedule = CarbCycleSchedule.tryParse('HMLL')!;
  final rates = CarbCycleRates.defaults();
  return DietStrategyPlanDraft(
    kind: DietStrategyKind.carbCycle,
    effectiveFrom: from,
    referenceWeightKg: 75,
    estimatedTdee: 2400,
    baseEnergy: CarbCyclePlanner.compute(
      referenceWeightKg: 75,
      rates: rates,
      schedule: schedule,
    ).cycleAverageEnergy,
    schedule: schedule,
    carbCycleRates: rates,
  );
}

Finder _dayFinder(DateTime day) =>
    find.byKey(ValueKey('deficitDay-${day.year}-${day.month}-${day.day}'));

/// The calendar scrolls on short test surfaces, so a day in the month's last
/// row can sit below the fold.
Future<void> _longPressDay(WidgetTester tester, DateTime day) async {
  await tester.ensureVisible(_dayFinder(day));
  await tester.pumpAndSettle();
  await tester.longPress(_dayFinder(day));
}

/// Opens the calendar (from [firstDate] to today) and long-presses [day].
Future<void> _openSheetFor(
  WidgetTester tester,
  AppDatabase db, {
  required DateTime day,
  required DateTime firstDate,
  DietStrategyKind? strategy,
  bool petMarkers = true,
  List<PetFeedSegment> cutSegments = const [],
  List<GoalPeriod> goalPeriods = const [],
  ({FitnessGoal goal, DateTime from})? bookedGoalSwitch,
  DateTime? lastDate,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDeficitDatePicker(
              context: context,
              initialDate: day,
              firstDate: firstDate,
              lastDate: lastDate ?? CalendarDay.todayLocal(),
              plannedDeficit: 0,
              mealRepository: MealRepository(db),
              markerRepository: DayMarkerRepository(db),
              loadTargets: (_, _) async => {},
              loadStrategyForDay: (_) async => strategy,
              petMarkers: petMarkers,
              cutSegments: cutSegments,
              goalPeriods: goalPeriods,
              bookedGoalSwitch: bookedGoalSwitch,
            ),
            child: const Text('Open calendar'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open calendar'));
  await tester.pumpAndSettle();
  await _longPressDay(tester, day);
  await tester.pumpAndSettle();
}

Future<void> _openMarkerSheet(
  WidgetTester tester,
  AppDatabase db,
  DayMarkerRepository markerRepo,
  DietStrategyRepository strategyRepo,
  DateTime day,
) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDeficitDatePicker(
              context: context,
              initialDate: day,
              firstDate: day,
              lastDate: day,
              plannedDeficit: 0,
              mealRepository: MealRepository(db),
              markerRepository: markerRepo,
              loadTargets: (_, _) async => {},
              loadStrategyForDay: (date) async =>
                  (await strategyRepo.planCovering(date))?.kind,
            ),
            child: const Text('Open calendar'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open calendar'));
  await tester.pumpAndSettle();
  await _longPressDay(tester, day);
  await tester.pumpAndSettle();
}
