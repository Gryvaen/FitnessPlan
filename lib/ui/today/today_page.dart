import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/db.dart';
import '../../data/repositories/meal_repository.dart';
import '../../domain/diet_plan.dart';
import '../../domain/diet_strategy.dart';
import '../../domain/goal_quotes.dart';
import '../../domain/models.dart';
import '../../domain/maintain.dart';
import '../../domain/plateau.dart';
import '../../data/services/oem_background_guide.dart';
import '../../data/services/steps_sync_service.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import '../meals/daily_meals_page.dart';
import '../meals/save_preset_flow.dart';
import '../shell/swipe_tab_view.dart';
import '../strategy/strategy_labels.dart';
import '../theme/app_theme.dart';
import '../theme/macro_color.dart';
import '../theme/sport_chrome.dart';
import '../tools/restriction_issue_row.dart';
import '../tools/workout_reminder_notifications.dart';
import '../widgets/folded_notes.dart';
import '../widgets/food_name_link.dart';
import '../widgets/search_field_focus.dart';
import 'deficit_date_picker.dart';
import 'today_section_header.dart';
import 'today_summary_widgets.dart';
import 'today_workout_card.dart';

/// One water serving per cup tap (ml).
const int kWaterServingMl = 250;

class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});

  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage> {
  /// A calendar is being opened: a quick second tap must not stack another.
  bool _openingCalendar = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final profile = ref.watch(profileProvider);
    final intake = ref.watch(todayIntakeProvider);
    final mealsAsync = ref.watch(todayMealsProvider);
    final day = ref.watch(selectedDayProvider);
    final weightLogs = ref.watch(weightLogsProvider).value ?? const [];
    final targetAsync = ref.watch(selectedDayTargetProvider);

    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visuals = AppThemeVisuals.of(context);
    // The calorie summary is a flat page section now (no hero card), so its
    // text sits on the ordinary surface colours.
    final onHero = scheme.onSurface;
    final onHeroMuted = scheme.onSurfaceVariant;

    // Single per-date target source; fall back to the profile target only
    // while the first resolution is in flight.
    // A refresh can retain the previous AsyncValue. Do not show its carb-day
    // label after the strategy has been stopped while the new target loads.
    final dayTarget = targetAsync.isLoading ? null : targetAsync.value;
    final targets = dayTarget?.toMacroTargets() ?? profile.targets;
    final targetCalories = dayTarget?.calories ?? targets.calories.toDouble();
    final remainCal = targetCalories - intake.calories;
    // 维持 / 增肌 days only turn red above their band's upper edge (see
    // intakeMet).
    final band = dayTarget == null ? null : intakeBand(dayTarget);
    final overAt = band?.high ?? targetCalories;

    final onPlateau =
        profile.goal == FitnessGoal.cut &&
        Plateau.detect(
          weightLogs.map((e) => (date: e.date, weightKg: e.weightKg)).toList(),
        );

    final now = DateTime.now();
    final today = AppDates.todayLocal(now);
    final earliest = DateTime(today.year - 1, today.month, today.day);
    final isSelectedToday = AppDates.isLocalToday(day, now);
    final canGoPrev = day.isAfter(earliest);
    final canGoNext = day.isBefore(today);
    final dayLabel = day.year == today.year
        ? AppDates.md(day, locale)
        : AppDates.ymd(day, locale);
    final sectionPrefix = isSelectedToday ? l10n.today : l10n.sectionThatDay;

    final plannedDeficit = dayTarget?.fixedPlannedDeficit ?? 0;
    final dayMarker = ref.watch(dayMarkerProvider(day)).value;
    final chipLabel = dayTarget == null
        ? null
        : targetChipLabel(dayTarget, l10n, marker: dayMarker);
    final strategyLabel = chipLabel != null && band != null
        ? '$chipLabel · ${l10n.maintainBandShort(band.low.round(), band.high.round())}'
        : chipLabel;
    final canChooseDietStrategy =
        profile.goal == FitnessGoal.cut &&
        dayTarget?.dayGoal == FitnessGoal.cut &&
        dayTarget?.source == TargetSource.profile &&
        dayTarget?.isLegacyEstimate == false;

    Future<void> showCalendar() async {
      final repo = ref.read(dietStrategyRepositoryProvider);
      final plans = await repo.listPlans();
      if (!context.mounted) return;
      final picked = await showDeficitDatePicker(
        context: context,
        initialDate: day,
        firstDate: earliest,
        lastDate: today,
        plannedDeficit: plannedDeficit,
        mealRepository: ref.read(mealRepositoryProvider),
        markerRepository: ref.read(dayMarkerRepositoryProvider),
        loadTargets: (start, end) => repo.targetsBetween(start, end, profile),
        loadStrategyForDay: (date) async =>
            (await repo.planCovering(date))?.kind,
        loadCarbLoadFloor: (date) async =>
            (await repo.planCovering(date))?.carbCyclePlan?.highDayCarbPerKg,
        calorieStandardSince: profile.calorieStandardSince,
        cutSegments: ref.read(petLedgerProvider).segments,
        strategyChangeDays: strategyChangeDays(plans, today: today),
        markUntil: DateTime(today.year + 1, today.month, today.day),
        petMarkers: profile.goal == FitnessGoal.cut,
        goalPeriods: ref.read(goalPeriodsProvider),
        onMarkerSaved: (date) => repo.syncPastCarbLoadTarget(date),
        bookedGoalSwitch: switch (ref.read(pendingGoalSwitchProvider)) {
          final booked? => (goal: booked.goal, from: booked.from),
          null => null,
        },
      );
      if (picked == null || !context.mounted) return;
      ref.read(selectedDayProvider.notifier).setDay(picked);
    }

    Future<void> openDatePicker() async {
      if (_openingCalendar) return;
      _openingCalendar = true;
      try {
        await showCalendar();
      } finally {
        _openingCalendar = false;
      }
    }

    return AppChromeScaffold(
      body: SwipeTabView(
        branchIndex: 0,
        index: 0,
        onIndexChanged: (_) {},
        children: [
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.listPage,
                4,
                AppSpacing.listPage,
                listBottomInset(context, hasFab: false),
              ),
              children: [
                _TodayHeader(
                  title: AppDates.relativeDayTitleWithDate(
                    day,
                    today,
                    l10n,
                    locale,
                  ),
                  weekdayLetter: l10n.weekdayLettersMonSun.split(
                    ',',
                  )[day.weekday - 1],
                  // Each calendar day keeps its own quote (goalQuoteForDay is
                  // a pure function of day + goal, so it's stable whenever
                  // that day is viewed again) — the title already carries
                  // the specific date, so the subtitle no longer needs to
                  // fall back to a plain date for non-today days.
                  dateLabel: goalQuoteForDay(
                    dayTarget?.dayGoal ?? profile.goal,
                    day,
                    locale,
                  ),
                  canGoPrev: canGoPrev,
                  canGoNext: canGoNext,
                  onPrev: () => ref
                      .read(selectedDayProvider.notifier)
                      .shiftDay(-1, earliest: earliest),
                  onNext: () => ref
                      .read(selectedDayProvider.notifier)
                      .shiftDay(1, earliest: earliest),
                  onCalendar: openDatePicker,
                  onGoToToday: isSelectedToday
                      ? null
                      : () =>
                            ref.read(selectedDayProvider.notifier).goToToday(),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.compact),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.compact,
                              runSpacing: 2,
                              children: [
                                IntrinsicWidth(
                                  child: Text(
                                    l10n.sectionCalories(sectionPrefix),
                                    style: theme.textTheme.sectionTitle
                                        ?.copyWith(color: onHero),
                                  ),
                                ),
                                if (dayMarker != null)
                                  Row(
                                    key: const ValueKey('todayDayMarkerStatus'),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '|',
                                        style: theme.textTheme.meta?.copyWith(
                                          color: onHeroMuted,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.compact),
                                      InkIcon(
                                        dayMarker.glyph,
                                        size: 16,
                                        color: onHeroMuted,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        dayMarker.label(l10n),
                                        style: theme.textTheme.meta?.copyWith(
                                          color: onHeroMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          _StepsStatusLabel(
                            textStyle: theme.textTheme.meta?.copyWith(
                              color: onHeroMuted,
                            ),
                            mutedColor: onHeroMuted,
                          ),
                        ],
                      ),
                      if (strategyLabel != null) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            InkWell(
                              onTap: () => context.go('/profile/nutrition'),
                              borderRadius: BorderRadius.circular(6),
                              child: Text(
                                canChooseDietStrategy
                                    ? l10n.goalCut
                                    : strategyLabel,
                                style: theme.textTheme.meta?.copyWith(
                                  color: onHeroMuted,
                                ),
                              ),
                            ),
                            if (canChooseDietStrategy)
                              Text(
                                '|',
                                style: theme.textTheme.meta?.copyWith(
                                  color: onHeroMuted,
                                ),
                              ),
                            if (canChooseDietStrategy) ...[
                              InkWell(
                                onTap: () =>
                                    context.go('/profile/nutrition/strategy'),
                                borderRadius: BorderRadius.circular(6),
                                child: Text(
                                  l10n.canChooseDietStrategy,
                                  style: theme.textTheme.meta?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      if (onPlateau) ...[
                        SizedBox(height: strategyLabel != null ? 2 : 4),
                        Text(
                          l10n.possiblePlateau,
                          style: theme.textTheme.meta?.copyWith(
                            color: onHeroMuted,
                          ),
                        ),
                      ],
                      if (dayTarget?.strategy == DietStrategyKind.carbCycle &&
                          dayTarget?.isLegacyEstimate == false) ...[
                        const SizedBox(height: 2),
                        _WeeklyAverageLabel(
                          planId: dayTarget?.planId,
                          color: onHeroMuted,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.card),
                      // Open composition: remaining, ring, and interactive cup.
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // Match the reference composition: the brush ring is
                          // the visual anchor of this row, rather than a small
                          // status icon between the calorie and water blocks.
                          // Keep a slightly smaller floor for narrow devices.
                          final ringSize = constraints.maxWidth >= 330
                              ? 128.0
                              : 116.0;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: _RemainingBlock(
                                  remain: remainCal,
                                  eaten: intake.calories,
                                  target: targetCalories,
                                  overAt: overAt,
                                  onHero: onHero,
                                  onHeroMuted: onHeroMuted,
                                ),
                              ),
                              const SizedBox(width: 8),
                              CalorieRing(
                                eaten: intake.calories,
                                target: targetCalories,
                                over: intake.calories > overAt,
                                size: ringSize,
                                strokeWidth: 10,
                                color: scheme.primary,
                                trackColor: visuals.track,
                                centerLabel: l10n.eatenWord,
                                metaColor: onHeroMuted,
                              ),
                              const SizedBox(width: 10),
                              _WaterCup(day: day, canAdd: isSelectedToday),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.card),
                      InkBrushDivider(
                        height: 5,
                        horizontalInset: 8,
                        color: onHero.withValues(alpha: 0.26),
                      ),
                      const SizedBox(height: AppSpacing.section),
                      // Lower row: strictly four columns.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: MacroColumn(
                              icon: InkGlyph.protein,
                              label: l10n.protein,
                              current: intake.proteinG,
                              target: targets.proteinG,
                              unit: 'g',
                              color: scheme.primary,
                              labelColor: onHero,
                              metaColor: onHeroMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: MacroColumn(
                              icon: InkGlyph.carbs,
                              label: l10n.carbs,
                              current: intake.carbG,
                              target: targets.carbG,
                              unit: 'g',
                              color: scheme.primary,
                              labelColor: onHero,
                              metaColor: onHeroMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: MacroColumn(
                              icon: InkGlyph.fat,
                              label: l10n.fat,
                              current: intake.fatG,
                              target: targets.fatG,
                              unit: 'g',
                              color: scheme.primary,
                              labelColor: onHero,
                              metaColor: onHeroMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _WaterMacroColumn(
                              label: l10n.water,
                              labelColor: onHero,
                              metaColor: onHeroMuted,
                            ),
                          ),
                        ],
                      ),
                      if (intake.alcoholG > 0) ...[
                        const SizedBox(height: AppSpacing.field),
                        Text(
                          l10n.alcoholExtraKcal(
                            '${intake.alcoholKcal.round()}',
                          ),
                          style: theme.textTheme.meta?.copyWith(
                            color: onHeroMuted,
                          ),
                        ),
                      ],
                      if (dayTarget?.isLegacyEstimate == true) ...[
                        const SizedBox(height: AppSpacing.field),
                        Text(
                          l10n.legacyTargetHint,
                          style: theme.textTheme.meta?.copyWith(
                            color: onHeroMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                InkBrushDivider(
                  color: scheme.onSurface.withValues(alpha: 0.42),
                ),
                const SizedBox(height: AppSpacing.section),
                SportSectionBand(
                  padding: const EdgeInsets.fromLTRB(
                    0,
                    4,
                    AppSpacing.compact,
                    AppSpacing.compact,
                  ),
                  child: TodayWorkoutCard(
                    day: day,
                    sectionPrefix: sectionPrefix,
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                SportSectionBand(
                  padding: const EdgeInsets.fromLTRB(
                    0,
                    4,
                    AppSpacing.compact,
                    AppSpacing.compact,
                  ),
                  child: Builder(
                    builder: (context) {
                      final meals = mealsAsync.value ?? const <MealEntry>[];
                      final yesterdayMeals = isSelectedToday
                          ? (ref
                                    .watch(
                                      mealsForDayProvider(
                                        AppDates.addDays(day, -1),
                                      ),
                                    )
                                    .value ??
                                const <MealEntry>[])
                          : const <MealEntry>[];
                      final yesterdayMealTypes = [
                        for (final t in MealType.values)
                          if (yesterdayMeals.any((m) => m.mealType == t.name))
                            t,
                      ];
                      final canCopyYesterday =
                          isSelectedToday && yesterdayMealTypes.isNotEmpty;
                      final canSaveAsPreset = meals.isNotEmpty;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TodaySectionHeader(
                            title: l10n.sectionLogs(sectionPrefix),
                            summary: mealsAsync.value == null
                                ? null
                                : l10n.mealsSummary(
                                    meals.length,
                                    '${intake.calories.round()}',
                                  ),
                            addLabel: isSelectedToday ? l10n.logMeal : null,
                            onAdd: isSelectedToday
                                ? () {
                                    unfocusForNavigation();
                                    context.push(
                                      '/log-meal?mealType=${MealType.suggestedFor(DateTime.now()).name}'
                                      '&openDayMealsAfterSearchAdd=1',
                                    );
                                  }
                                : null,
                            trailing: [
                              if (canCopyYesterday)
                                PopupMenuButton<MealType>(
                                  tooltip: l10n.copyYesterday,
                                  icon: const InkIcon(InkGlyph.more),
                                  onSelected: (type) =>
                                      copyMealTypeFromYesterday(
                                        context: context,
                                        ref: ref,
                                        day: day,
                                        mealType: type,
                                      ),
                                  itemBuilder: (context) => [
                                    for (final t in yesterdayMealTypes)
                                      PopupMenuItem(
                                        value: t,
                                        child: Text(
                                          l10n.copyNamed(
                                            l10n.yesterdayNamed(t.label(l10n)),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              if (canSaveAsPreset)
                                PopupMenuButton<String>(
                                  tooltip: l10n.more,
                                  icon: const InkIcon(InkGlyph.moreVertical),
                                  onSelected: (value) => _onMealMenu(
                                    value,
                                    day,
                                    isSelectedToday,
                                    dayLabel,
                                  ),
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      value: 'preset',
                                      child: Text(l10n.saveAsPreset),
                                    ),
                                    if (isSelectedToday)
                                      PopupMenuItem(
                                        key: const ValueKey(
                                          'today-clear-day-meals',
                                        ),
                                        value: 'clearDay',
                                        child: Text(
                                          l10n.clearTodayMeals,
                                          style: TextStyle(
                                            color: theme.colorScheme.error,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          mealsAsync.when(
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (e, _) => Text(
                              l10n.loadFailed('$e'),
                              style: theme.textTheme.meta,
                            ),
                            data: (logged) => logged.isEmpty
                                ? SportEmptyState(
                                    iconWidget: const StampedInkEmptyIcon(
                                      glyph: InkGlyph.mealEmpty,
                                      seal: '食',
                                    ),
                                    title: isSelectedToday
                                        ? l10n.noMealsTitle
                                        : l10n.noMealsThatDay,
                                    message: isSelectedToday
                                        ? l10n.noMealsHint
                                        : l10n.pastDayReadOnly,
                                  )
                                : _MealGroups(
                                    meals: logged,
                                    onOpen: () =>
                                        context.push(dailyMealsPath(day)),
                                  ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () {
                                unfocusForNavigation();
                                context.go('/foods?tab=history');
                              },
                              child: Text(l10n.viewHistoryRecords),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onMealMenu(
    String value,
    DateTime day,
    bool isSelectedToday,
    String dayLabel,
  ) async {
    final l10n = context.l10n;
    if (value == 'copy') {
      if (!isSelectedToday) return;
      final from = AppDates.addDays(day, -1);
      final existing = await ref.read(mealRepositoryProvider).forDay(day);
      if (existing.isNotEmpty && mounted) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.copyYesterday),
            content: Text(l10n.copyYesterdayConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.append),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }
      final result = await ref
          .read(mealRepositoryProvider)
          .copyDay(from: from, to: day);
      if (!mounted) return;
      final skip = result.skippedMissingFood > 0
          ? l10n.skippedItems(result.skippedMissingFood)
          : '';
      final duplicateSkip = result.skippedDuplicate > 0
          ? l10n.skippedDuplicateFoods(result.skippedDuplicate)
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.copied == 0 &&
                    result.skippedDuplicate > 0 &&
                    result.skippedMissingFood == 0 &&
                    result.skippedTemporary == 0
                ? l10n.nothingNewToAppend
                : result.copied == 0 &&
                      result.skippedMissingFood == 0 &&
                      result.skippedTemporary == 0
                ? l10n.yesterdayNoLogs
                : l10n.copiedItems(
                    result.copied,
                    '$skip$duplicateSkip${result.skippedTemporary > 0 ? l10n.skippedTemporaryFoods(result.skippedTemporary) : ''}',
                  ),
          ),
        ),
      );
    } else if (value == 'preset') {
      final meals = await ref.read(mealRepositoryProvider).forDay(day);
      if (!mounted) return;
      await saveMealPresetFromEntries(
        context: context,
        ref: ref,
        initialName: isSelectedToday ? l10n.mealPresets : dayLabel,
        entries: meals,
      );
    } else if (value == 'clearDay') {
      if (!isSelectedToday) return;
      final repo = ref.read(mealRepositoryProvider);
      final count = (await repo.forDay(day)).length;
      if (count == 0 || !mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.clearTodayMeals),
          content: Text(l10n.confirmClearTodayMeals(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.delete),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        final deleted = await repo.deleteDay(day);
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.clearedTodayMeals(deleted))),
        );
      } catch (error) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.clearFailed('$error'))),
        );
      }
    }
  }
}

/// Left block of the hero upper row: remaining kcal + eaten/target.
class _RemainingBlock extends StatelessWidget {
  const _RemainingBlock({
    required this.remain,
    required this.eaten,
    required this.target,
    required this.overAt,
    required this.onHero,
    required this.onHeroMuted,
  });

  final double remain;
  final double eaten;
  final double target;

  /// Intake above this turns the figure red: the target itself, or the
  /// upper edge of the band on a 维持 day.
  final double overAt;
  final Color onHero;
  final Color onHeroMuted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final over = remain < 0;
    final overLimit = eaten > overAt;
    final fraction = target <= 0 || !target.isFinite || !eaten.isFinite
        ? 0.0
        : eaten / target;
    final valueColor = intakeProgressColor(
      over: overLimit,
      fraction: fraction,
      fallback: onHero,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          over ? l10n.overWord : l10n.remainingWord,
          style: theme.textTheme.labelMedium?.copyWith(color: onHeroMuted),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${remain.abs().round()}',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              height: 1.05,
              color: valueColor,
            ),
          ),
        ),
        Text(
          'kcal',
          style: theme.textTheme.labelMedium?.copyWith(color: onHeroMuted),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.eatenOfTarget('${eaten.round()}', '${target.round()}'),
          maxLines: 2,
          style: theme.textTheme.labelSmall?.copyWith(color: onHeroMuted),
        ),
      ],
    );
  }
}

/// Secondary "weekly average" info for carb-cycle days.
class _WeeklyAverageLabel extends ConsumerWidget {
  const _WeeklyAverageLabel({required this.planId, required this.color});

  final int? planId;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(dietPlansProvider).value;
    if (plans == null || planId == null) return const SizedBox.shrink();
    DietStrategyPlan? plan;
    for (final p in plans) {
      if (p.id == planId) plan = p;
    }
    if (plan == null) return const SizedBox.shrink();
    return Text(
      context.l10n.weeklyAvgLine('${plan.weeklyAverage.round()}'),
      style: Theme.of(context).textTheme.meta?.copyWith(color: color),
    );
  }
}

/// Compact per-meal-type summary shown on the Today page (one row each:
/// meal name · food list · kcal). The full per-entry list lives on
/// [DailyMealsPage].
class _MealGroups extends ConsumerWidget {
  const _MealGroups({required this.meals, required this.onOpen});

  final List<MealEntry> meals;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final groups = <Widget>[];
    for (final type in MealType.values) {
      final group = meals.where((m) => m.mealType == type.name).toList();
      if (group.isEmpty) continue;
      final calories = group.fold<double>(0, (sum, m) => sum + m.calories);
      final loggedAt = mealLoggedAt(group);
      final accent = switch (type) {
        MealType.breakfast => AppColors.fat,
        MealType.lunch => AppColors.carb,
        MealType.dinner => AppColors.protein,
        MealType.snack => AppColors.water,
      };
      groups.add(
        InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(type.label(l10n), style: theme.textTheme.rowTitle),
                if (loggedAt != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    AppDates.hm(loggedAt),
                    style: theme.textTheme.meta?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        for (var i = 0; i < group.length; i++) ...[
                          if (i > 0)
                            TextSpan(
                              text: ' · ',
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          TextSpan(
                            text: watchedFoodName(
                              ref,
                              context,
                              foodId: group[i].foodId,
                              fallback: group[i].foodName,
                            ),
                            style: TextStyle(
                              color:
                                  dominantMacroColor(
                                    carbG: group[i].carbG,
                                    proteinG: group[i].proteinG,
                                    fatG: group[i].fatG,
                                  ) ??
                                  theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.meta,
                  ),
                ),
                const SizedBox(width: 8),
                Text('${calories.round()} kcal', style: theme.textTheme.meta),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0)
            Divider(height: 1, color: AppThemeVisuals.of(context).divider),
          groups[i],
        ],
      ],
    );
  }
}

class _StepsStatusLabel extends ConsumerWidget {
  const _StepsStatusLabel({required this.textStyle, required this.mutedColor});

  final TextStyle? textStyle;
  final Color mutedColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Watched here (not hoisted into TodayPage.build()) so a steps update
    // only rebuilds this small label, not the whole page.
    final steps = ref.watch(stepsForSelectedDayProvider).value ?? 0;
    // Keep provider alive / kick sync; display uses last known status so
    // resume/retry refresh does not flash a spinner over a known result.
    final sync = ref.watch(stepsSyncProvider);
    final status = ref.watch(stepsSyncStatusProvider);
    final showSpinner = sync.isLoading && status == null;
    final canOpen = status != StepsSyncStatus.unsupported;

    final label = switch (status) {
      StepsSyncStatus.denied => l10n.stepsPermissionNeeded,
      // `empty` is a successful read of 0 steps — show "0 steps", not
      // "not synced", or an early-morning 0 looks like a broken sync.
      StepsSyncStatus.failed => l10n.stepsNotSynced,
      _ => l10n.nSteps(steps),
    };
    final iconColor = status == StepsSyncStatus.connected
        ? AppColors.success
        : mutedColor;

    return Tooltip(
      message: canOpen
          ? l10n.stepsStatusRetryHint
          : l10n.stepsStatusUnsupported,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: canOpen ? () => _showStepsDetailSheet(context) : null,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkIcon(InkGlyph.walk, size: 18, color: iconColor),
                const SizedBox(width: 4),
                Text(label, style: textStyle),
                if (showSpinner) ...[
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      color: mutedColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showStepsDetailSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _StepsDetailSheet(),
    );
  }
}

/// The cup + add/undo buttons, isolated in its own [ConsumerWidget] so
/// logging a water serving only rebuilds this small control, not the whole
/// Today page (calorie ring, meal list, workout card, etc.).
class _WaterCup extends ConsumerWidget {
  const _WaterCup({required this.day, required this.canAdd});

  final DateTime day;

  /// Whether today's day is selected — adding water to a past day is
  /// disallowed regardless of the water amount, so this is passed in rather
  /// than watched (it only changes when the selected day itself changes,
  /// which already rebuilds the page).
  final bool canAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final waterMl = ref.watch(waterMlProvider).value ?? 0;
    final tapMl = ref.watch(waterTapMlProvider).value ?? 0;
    final waterGoal = ref.watch(waterGoalProvider);
    final canUndo = canAdd && tapMl > 0;
    return WaterCupControl(
      progress: waterGoal <= 0 ? 0 : waterMl / waterGoal,
      height: 92,
      width: 58,
      onAdd: canAdd
          ? () => ref.read(waterRepositoryProvider).addMl(day, kWaterServingMl)
          : null,
      onUndo: canUndo
          ? () => ref.read(waterRepositoryProvider).addMl(day, -kWaterServingMl)
          : null,
      addLabel: l10n.waterAddMl(kWaterServingMl),
      undoLabel: l10n.waterUndoMl(kWaterServingMl),
    );
  }
}

/// Water's entry in the four-column macro row, isolated for the same reason
/// as [_WaterCup].
class _WaterMacroColumn extends ConsumerWidget {
  const _WaterMacroColumn({
    required this.label,
    required this.labelColor,
    required this.metaColor,
  });

  final String label;
  final Color labelColor;
  final Color metaColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waterMl = ref.watch(waterMlProvider).value ?? 0;
    final waterGoal = ref.watch(waterGoalProvider);
    return MacroColumn(
      icon: InkGlyph.water,
      label: label,
      current: waterMl.toDouble(),
      target: waterGoal.toDouble(),
      unit: 'ml',
      color: AppColors.water,
      labelColor: labelColor,
      metaColor: metaColor,
      // Over-goal water is fine: show the real value and keep the bar in
      // the water colour.
      capProgress: false,
    );
  }
}

class _StepsDetailSheet extends ConsumerStatefulWidget {
  const _StepsDetailSheet();

  @override
  ConsumerState<_StepsDetailSheet> createState() => _StepsDetailSheetState();
}

class _StepsDetailSheetState extends ConsumerState<_StepsDetailSheet>
    with WidgetsBindingObserver {
  bool _syncing = false;
  bool _showBatteryHint = false;
  bool _batteryOptimized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshBatteryStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from battery / Health Connect settings: clear stale hints. The
    // shell already re-syncs steps on resume.
    if (state == AppLifecycleState.resumed) _refreshBatteryStatus();
  }

  Future<void> _refreshBatteryStatus() async {
    if (!StepServiceNotifier.isAvailable) return;
    final aggressive = await ReminderNotifications.isAggressiveOem();
    final ignoring =
        await ReminderNotifications.isIgnoringBatteryOptimizations();
    if (!mounted) return;
    final acknowledged = OemBackgroundGuide.acknowledged(
      ref.read(sharedPreferencesProvider),
    );
    // On ColorOS exempting battery optimization is not enough; background
    // activity must be allowed too, which no API can report.
    setState(() {
      _batteryOptimized = !ignoring;
      _showBatteryHint = aggressive && (!ignoring || !acknowledged);
    });
  }

  Future<void> _resync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      await ref.read(stepsSyncStatusProvider.notifier).resync();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _openSettings() async {
    await ref.read(stepsSyncServiceProvider).openHealthConnectSettings();
  }

  Future<void> _openBackgroundSettings() async {
    try {
      await ReminderNotifications.openAutoStartSettings();
    } catch (_) {
      return;
    }
    await OemBackgroundGuide.acknowledge(ref.read(sharedPreferencesProvider));
    await _refreshBatteryStatus();
  }

  Future<void> _disableBatteryOptimization() async {
    await ReminderNotifications.requestIgnoreBatteryOptimizations();
    await _refreshBatteryStatus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final status = ref.watch(stepsSyncStatusProvider);
    final steps = ref.watch(stepsForSelectedDayProvider).value ?? 0;
    final serviceOn =
        StepServiceNotifier.isAvailable && ref.watch(stepServiceProvider);

    final (statusText, statusIcon, statusColor) = switch (status) {
      StepsSyncStatus.connected => (
        l10n.stepsStatusConnected,
        InkGlyph.check,
        AppColors.success,
      ),
      StepsSyncStatus.empty => (
        l10n.stepsStatusEmpty,
        InkGlyph.info,
        AppColors.warning,
      ),
      StepsSyncStatus.denied => (
        l10n.stepsStatusDenied,
        InkGlyph.disconnect,
        AppColors.warning,
      ),
      StepsSyncStatus.failed => (
        l10n.stepsStatusFailed,
        InkGlyph.info,
        theme.colorScheme.error,
      ),
      StepsSyncStatus.unsupported => (
        l10n.stepsStatusUnsupported,
        InkGlyph.disconnect,
        muted,
      ),
      null => (l10n.stepsStatusSyncing, InkGlyph.sync, muted),
    };

    final statusHint = switch (status) {
      StepsSyncStatus.empty => l10n.stepsSheetEmptyHint,
      StepsSyncStatus.denied => l10n.stepsSheetDeniedHint,
      _ => null,
    };

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.formPage,
          0,
          AppSpacing.formPage,
          AppSpacing.section + bottomInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.stepsSheetTitle,
                    style: theme.textTheme.sectionTitle,
                  ),
                ),
                Text(
                  l10n.nSteps(steps),
                  style: theme.textTheme.subsectionTitle,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.compact),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: InkIcon(statusIcon, color: statusColor),
              title: Text(statusText),
              trailing: TextButton(
                onPressed: _syncing ? null : _resync,
                child: _syncing
                    ? const InkIcon(InkGlyph.loading, size: 16)
                    : Text(l10n.stepsSheetResync),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: InkIcon(InkGlyph.settings, color: muted),
              title: Text(l10n.stepsSheetOpenSettings),
              trailing: InkIcon(InkGlyph.chevronRight, size: 18, color: muted),
              onTap: _openSettings,
            ),
            if (StepServiceNotifier.isAvailable)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.stepsServiceTitle),
                value: serviceOn,
                onChanged: (v) async {
                  await ref.read(stepServiceProvider.notifier).setEnabled(v);
                  if (v) await _refreshBatteryStatus();
                },
              ),
            if (serviceOn && _showBatteryHint)
              RestrictionIssueRow(
                contentPadding: EdgeInsets.zero,
                issue: RestrictionIssue(
                  glyph: InkGlyph.battery,
                  title: _batteryOptimized
                      ? l10n.stepsBatteryTitle
                      : l10n.stepsBackgroundHintTitle,
                  detail: _batteryOptimized
                      ? l10n.stepsOemHintBody
                      : l10n.stepsBackgroundHintBody,
                  action: _batteryOptimized
                      ? l10n.reminderOemHintBatteryButton
                      : l10n.reminderOemHintAutostartButton,
                  onAction: _batteryOptimized
                      ? _disableBatteryOptimization
                      : _openBackgroundSettings,
                ),
                onAction: _batteryOptimized
                    ? _disableBatteryOptimization
                    : _openBackgroundSettings,
              ),
            const SizedBox(height: AppSpacing.compact),
            FoldedNotes(
              title: l10n.stepsSheetHowItWorks,
              notes: [
                ?statusHint,
                l10n.stepsSheetSourceHint,
                if (StepServiceNotifier.isAvailable) l10n.stepsServiceHint,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayHeader extends StatelessWidget {
  const _TodayHeader({
    required this.title,
    required this.dateLabel,
    required this.weekdayLetter,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
    required this.onCalendar,
    this.onGoToToday,
  });

  final String title;
  final String dateLabel;
  final String weekdayLetter;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onCalendar;

  /// Long-press on the calendar icon jumps straight back to today; null
  /// (long-press disabled) when already viewing today.
  final VoidCallback? onGoToToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final showDate = title != dateLabel;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: AppSpacing.section),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.pageTitle),
                if (showDate) ...[
                  const SizedBox(height: 2),
                  Text(
                    dateLabel,
                    style: theme.textTheme.meta?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          InkIconButton(
            glyph: InkGlyph.chevronLeft,
            tooltip: l10n.prevDay,
            onPressed: canGoPrev ? onPrev : null,
          ),
          IconButton(
            tooltip: l10n.selectDate,
            visualDensity: VisualDensity.compact,
            onPressed: onCalendar,
            onLongPress: onGoToToday == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onGoToToday!();
                  },
            icon: _TodayWeekdayCalendarIcon(
              weekdayLetter: weekdayLetter,
              color: AppThemeVisuals.of(context).accent,
            ),
          ),
          InkIconButton(
            glyph: InkGlyph.chevronRight,
            tooltip: l10n.nextDay,
            onPressed: canGoNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}

/// Calendar outline with today's weekday letter drawn in the icon body.
class _TodayWeekdayCalendarIcon extends StatelessWidget {
  const _TodayWeekdayCalendarIcon({
    required this.weekdayLetter,
    required this.color,
  });

  final String weekdayLetter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: Stack(
        alignment: Alignment.center,
        children: [
          InkIcon(InkGlyph.calendar, size: 32, color: color),
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              weekdayLetter,
              style: TextStyle(
                color: color,
                fontFamily: AppTheme.displayFontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
