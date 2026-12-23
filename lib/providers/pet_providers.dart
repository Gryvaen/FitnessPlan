import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/network/network_failure.dart';
import '../data/repositories/pet_ledger_repository.dart';
import '../data/pet/pet_clips.dart';
import '../data/repositories/pet_pack_repository.dart';
import '../data/repositories/workout_repository.dart';
import '../data/services/steps_sync_service.dart';
import '../domain/calendar_day.dart';
import '../domain/pet.dart';
import '../domain/pet_ledger.dart';
import '../domain/cut_round_stats.dart';
import '../domain/day_marker.dart';
import '../domain/deficit.dart';
import '../domain/goal_period.dart';
import '../domain/maintain_balance.dart';
import '../domain/models.dart';
import 'core_providers.dart';
import 'day_clock_providers.dart';
import 'day_marker_providers.dart';
import 'diet_strategy_providers.dart';
import 'goal_history_providers.dart';
import 'meal_providers.dart';
import 'profile_providers.dart';
import 'step_providers.dart';

final petLedgerRepositoryProvider = Provider<PetLedgerRepository>((ref) {
  return PetLedgerRepository(ref.watch(sharedPreferencesProvider));
});

/// Persisted cut ledger (frozen kcal + segments). Reloaded after goal switches.
final petLedgerProvider = NotifierProvider<PetLedgerNotifier, PetLedgerState>(
  PetLedgerNotifier.new,
);

class PetLedgerNotifier extends Notifier<PetLedgerState> {
  @override
  PetLedgerState build() {
    return ref.read(petLedgerRepositoryProvider).load();
  }

  void reload() {
    state = ref.read(petLedgerRepositoryProvider).load();
  }

  /// Persist a ledger produced by [importCutGoalPeriods].
  Future<void> applyImport(PetLedgerState next) async {
    await ref.read(petLedgerRepositoryProvider).save(next);
    state = next;
  }

  /// Leaving cut: bank open-segment kcal and close the stretch on [endDay]
  /// (default today; a booked switch closes it the day before its date).
  Future<void> freezeLeavingCut(
    double openSegmentKcal, {
    DateTime? endDay,
  }) async {
    state = await ref
        .read(petLedgerRepositoryProvider)
        .freezeOpenSegment(
          openSegmentKcal: openSegmentKcal,
          endDay: endDay ?? CalendarDay.todayLocal(),
        );
  }

  /// Entering cut: open a new stretch (continues from [frozenKcal]).
  Future<void> resumeEnteringCut({DateTime? preferredStart}) async {
    state = await ref
        .read(petLedgerRepositoryProvider)
        .openSegment(preferredStart: preferredStart);
  }

  /// Already on cut but ledger empty / no open segment (upgrade path).
  Future<void> ensureOpenForCut({DateTime? preferredStart}) async {
    state = await ref
        .read(petLedgerRepositoryProvider)
        .ensureOpenSegment(preferredStart: preferredStart);
  }
}

/// 宠物卡卡当前只对选择「减脂」目标的用户开放。
final petEligibleProvider = Provider<bool>((ref) {
  final profile = ref.watch(profileProvider);
  return profile?.goal == FitnessGoal.cut;
});

/// 维持玩法（阴阳天秤 + 心境）只对选择「维持」目标的用户开放。
final maintainEligibleProvider = Provider<bool>((ref) {
  return ref.watch(profileProvider)?.goal == FitnessGoal.maintain;
});

/// DB row for local today (re-subscribes after each sync so the calendar day
/// does not stay stuck on yesterday if the provider outlives midnight).
final _storedStepsTodayProvider = StreamProvider<int>((ref) {
  ref.watch(stepsSyncProvider);
  return ref
      .watch(stepRepositoryProvider)
      .watchStepsForDay(ref.watch(currentDayProvider));
});

/// 今日步数（恒为本地今天）。未成功同步（权限/失败/空读）时按 0，避免把
/// 库里残留的昨日总量当成今日喂给卡卡的口粮。按当日标记的步数开关决定是否计入。
final petStepsTodayProvider = Provider<int>((ref) {
  final today = ref.watch(currentDayProvider);
  final marker = ref.watch(dayMarkerSettingsProvider(today)).value;
  if (!(marker?.includeSteps ?? true)) {
    return 0;
  }
  final status = ref.watch(stepsSyncStatusProvider);
  if (status != StepsSyncStatus.connected) return 0;
  return ref.watch(_storedStepsTodayProvider).value ?? 0;
});

/// 指定日期的饮食 kcal 贡献，仅当日记录餐次 ≥ 2 类时计入。由当日标记的饮食开关控制。
final petDietKcalForDayProvider = Provider.autoDispose.family<double, DateTime>(
  (ref, day) {
    final marker = ref.watch(dayMarkerSettingsProvider(day)).value;
    if (!(marker?.includeDiet ?? true)) {
      return 0;
    }

    final meals = ref.watch(mealsForDayProvider(day)).value ?? const [];
    final loggedTypes = meals.map((e) => e.mealType).toSet();
    if (loggedTypes.length < 2) return 0;

    final target = ref.watch(dailyTargetProvider(day)).value;
    final tdee = target?.estimatedTdee;
    if (target == null || tdee == null) return 0;

    final intake = meals.fold<double>(0, (sum, e) => sum + e.calories);
    return petDietContribution(tdee: tdee, intakeCalories: intake);
  },
);

final petDietKcalTodayProvider = Provider<double>((ref) {
  return ref.watch(petDietKcalForDayProvider(ref.watch(currentDayProvider)));
});

final petCheatPenaltyTodayProvider = Provider<double>((ref) {
  final marker = ref
      .watch(dayMarkerSettingsProvider(ref.watch(currentDayProvider)))
      .value;
  return marker?.penaltyKcal ?? 0;
});

final petTodayKcalProvider = Provider<double>((ref) {
  final steps = ref.watch(petStepsTodayProvider);
  final dietKcal = ref.watch(petDietKcalTodayProvider);
  return stepsToKcal(steps) +
      dietKcal +
      ref.watch(petCheatPenaltyTodayProvider);
});

class PetDayRecord {
  const PetDayRecord({
    required this.date,
    required this.stepsKcal,
    required this.dietKcal,
    required this.workout,
    this.cheatPenaltyKcal = 0,
    this.tdee,
    this.dietCounted = false,
  });

  final DateTime date;
  final double stepsKcal;
  final double dietKcal;
  final double cheatPenaltyKcal;
  final DayWorkoutSnapshot workout;

  /// 当日 TDEE（无目标时为 null）。
  final double? tdee;

  /// 饮食是否真正计入（≥ 2 类餐次、有 TDEE 且当日饮食开关开）。
  final bool dietCounted;

  double get totalKcal => stepsKcal + dietKcal + cheatPenaltyKcal;
}

/// One cut stretch's daily rows for the history screen.
class PetHistorySection {
  const PetHistorySection({required this.segment, required this.days});

  final PetFeedSegment segment;
  final List<PetDayRecord> days;

  bool get isCurrent => segment.isOpen;

  double get totalKcal => days.fold(0.0, (s, d) => s + d.totalKcal);
}

final _petDbTickProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(databaseProvider);
  var n = 0;
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.stepLogs,
          db.mealEntries,
          db.dayWorkouts,
          db.dayWorkoutItems,
          db.workoutSetLogs,
          db.dailyNutritionTargets,
          db.dietStrategyPlans,
          db.dayMarkers,
        ]),
      )
      .map((_) => ++n);
});

Future<List<PetDayRecord>> _buildPetDays({
  required Ref ref,
  required Set<DateTime> allowedDays,
  UserProfile? profileForResolution,
}) async {
  if (allowedDays.isEmpty) return const [];

  final today = CalendarDay.todayLocal();
  final stepRepo = ref.read(stepRepositoryProvider);
  final mealRepo = ref.read(mealRepositoryProvider);
  final strategyRepo = ref.read(dietStrategyRepositoryProvider);
  final workoutRepo = ref.read(workoutRepositoryProvider);
  final profile = profileForResolution ?? ref.read(profileProvider);

  final oldest = allowedDays.reduce((a, b) => a.isBefore(b) ? a : b);
  final newest = allowedDays.reduce((a, b) => a.isAfter(b) ? a : b);

  final stepDays = await stepRepo.allLoggedDays();
  final mealDays = await mealRepo.mealDaySummaries(since: oldest);
  final markers = await ref
      .read(dayMarkerRepositoryProvider)
      .settingsBetween(oldest, newest);
  final stepsByDay = <DateTime, int>{
    for (final d in stepDays)
      if (allowedDays.contains(d.date)) d.date: d.steps,
  };

  final dates = <DateTime>{
    ...allowedDays.where(
      (d) =>
          stepsByDay.containsKey(d) ||
          mealDays.containsKey(d) ||
          markers[d]?.type == DayMarkerType.cheatMeal ||
          d == today,
    ),
  };

  if (dates.isEmpty) return const [];

  final ordered = dates.toList()..sort((a, b) => b.compareTo(a));
  final targets = await strategyRepo.targetsBetween(oldest, newest, profile);
  final workouts = <DateTime, DayWorkoutSnapshot>{};
  for (final day in ordered) {
    workouts[day] = await workoutRepo.daySnapshot(day);
  }

  final out = <PetDayRecord>[];
  for (final day in ordered) {
    if (!allowedDays.contains(day)) continue;

    final steps = day == today
        ? ref.read(petStepsTodayProvider)
        : (stepsByDay[day] ?? 0);
    final stepsKcal = stepsToKcal(steps);

    final meal = mealDays[day];
    var dietKcal = 0.0;
    final tdee = targets[day]?.estimatedTdee;
    if (meal != null && meal.mealTypes.length >= 2) {
      if (tdee != null) {
        dietKcal = petDietContribution(
          tdee: tdee,
          intakeCalories: meal.calories,
        );
      }
    }

    final workout = workouts[day] ?? const DayWorkoutSnapshot();
    final hasWorkout = !workout.isEmpty;
    final hasSteps = steps > 0;
    final hasDietLog = meal != null && meal.mealTypes.length >= 2;
    final marker = markers[day];
    // A cheat marker alone creates a row, even when its deduction is disabled;
    // rest days retain their activity-based visibility.
    if (!hasSteps &&
        !hasDietLog &&
        !hasWorkout &&
        marker?.type != DayMarkerType.cheatMeal) {
      continue;
    }
    final zeroedStepsKcal = (marker?.includeSteps ?? true) ? stepsKcal : 0.0;
    final includeDiet = marker?.includeDiet ?? true;
    final zeroedDietKcal = includeDiet ? dietKcal : 0.0;

    out.add(
      PetDayRecord(
        date: day,
        stepsKcal: zeroedStepsKcal,
        dietKcal: zeroedDietKcal,
        cheatPenaltyKcal: marker?.penaltyKcal ?? 0,
        workout: workout,
        tdee: tdee,
        dietCounted: hasDietLog && tdee != null && includeDiet,
      ),
    );
  }
  return out;
}

/// Computes the open cut segment before a profile goal switch. This path
/// avoids watching profileProvider from inside ProfileNotifier.save.
///
/// [through] caps the counted days (a booked switch counts up to the day
/// before its date); default today.
Future<double> openPetKcalBeforeGoalSwitch(
  Ref ref,
  UserProfile currentProfile, {
  DateTime? through,
}) async {
  final ledger = ref.read(petLedgerProvider);
  final segment = ledger.openSegment;
  if (segment == null) return 0;
  final days = await _buildPetDays(
    ref: ref,
    allowedDays: _daysInSegment(segment, through: through),
    profileForResolution: currentProfile,
  );
  return days.fold<double>(0.0, (sum, day) => sum + day.totalKcal);
}

bool _segmentsChanged(List<PetFeedSegment> a, List<PetFeedSegment> b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i].start != b[i].start || a[i].end != b[i].end) return true;
  }
  return false;
}

Set<DateTime> _daysInSegment(PetFeedSegment segment, {DateTime? through}) {
  final start = CalendarDay.dayOnly(segment.start);
  final end = CalendarDay.dayOnly(
    segment.end ?? through ?? CalendarDay.todayLocal(),
  );
  if (end.isBefore(start)) return {};
  final out = <DateTime>{};
  for (var d = start; !d.isAfter(end); d = CalendarDay.addDays(d, 1)) {
    out.add(d);
  }
  return out;
}

/// 按减脂时段分区的喂养记录（新时段在前）。不含增肌/维持日子。
final petHistoryProvider = FutureProvider.autoDispose<List<PetHistorySection>>((
  ref,
) async {
  ref.watch(_petDbTickProvider);
  ref.watch(petStepsTodayProvider);
  ref.watch(profileProvider);

  final ledger = ref.watch(petLedgerProvider);
  final profile = ref.read(profileProvider);

  // Migrate: on cut with no open segment → open one.
  if (profile?.goal == FitnessGoal.cut && ledger.openSegment == null) {
    await ref
        .read(petLedgerProvider.notifier)
        .ensureOpenForCut(preferredStart: profile?.calorieStandardSince);
  }

  // Once: fold past 减脂 stretches from the goal history into the ledger,
  // banking closed ones' kcal the way leaving cut would have.
  final before = ref.read(petLedgerProvider);
  final cutRepo = ref.read(petLedgerRepositoryProvider);
  if (!before.goalPeriodsImported && !cutRepo.load().goalPeriodsImported) {
    final imported = importCutGoalPeriods(
      before,
      ref.read(goalPeriodsProvider),
    );
    if (!_segmentsChanged(before.segments, imported.state.segments)) {
      // Nothing to fold in: persist the flag quietly — updating the
      // ledger this history watches would restart it mid-load.
      await cutRepo.save(imported.state);
    } else {
      var banked = 0.0;
      for (final segment in imported.addedClosed) {
        final days = await _buildPetDays(
          ref: ref,
          allowedDays: _daysInSegment(segment),
        );
        banked += days.fold<double>(0, (sum, d) => sum + d.totalKcal);
      }
      await ref
          .read(petLedgerProvider.notifier)
          .applyImport(
            imported.state.copyWith(
              frozenKcal: imported.state.frozenKcal + banked,
            ),
          );
    }
  }

  final state = ref.read(petLedgerProvider);
  if (state.segments.isEmpty) return const [];

  final sections = <PetHistorySection>[];
  for (final segment in state.segments.reversed) {
    final days = await _buildPetDays(
      ref: ref,
      allowedDays: _daysInSegment(segment),
    );
    sections.add(PetHistorySection(segment: segment, days: days));
  }
  return sections;
});

/// Open-segment kcal only (for freeze banking).
final petOpenSegmentKcalProvider = Provider<double>((ref) {
  final sections = ref.watch(petHistoryProvider).value;
  if (sections == null) return 0;
  for (final section in sections) {
    if (section.isCurrent) return section.totalKcal;
  }
  return 0;
});

final petPackRepositoryProvider = Provider<PetPackRepository>(
  (ref) => PetPackRepository(),
);

/// 某一级动画片段的来源；没有动画、或还没下载完时为 null。下载完成后
/// invalidate 它即可切到动画。
final petClipSourceProvider = FutureProvider.autoDispose
    .family<PetClipSource?, (PetStage, int)>(
      (ref, key) => ref.watch(petPackRepositoryProvider).source(key.$1, key.$2),
    );

/// 某个时期还差多少字节的动画包没下载；读不了本地目录时为 null。
final petPackMissingBytesProvider = FutureProvider.autoDispose
    .family<int?, PetStage>((ref, stage) async {
      ref.watch(petPackDownloadProvider.select((s) => s.running));
      try {
        return await ref.watch(petPackRepositoryProvider).missingBytes(stage);
      } catch (_) {
        return null;
      }
    });

/// 动画包下载进度（整个 App 共用，离开宠物主页也继续下载）。
class PetPackDownload {
  const PetPackDownload({
    this.stage,
    this.done = 0,
    this.total = 0,
    this.running = false,
    this.failed = false,
    this.failure,
  });

  final PetStage? stage;
  final int done;
  final int total;
  final bool running;
  final bool failed;
  final NetworkFailure? failure;

  double get progress => total == 0 ? 0 : done / total;
}

final petPackDownloadProvider =
    NotifierProvider<PetPackDownloader, PetPackDownload>(PetPackDownloader.new);

class PetPackDownloader extends Notifier<PetPackDownload> {
  @override
  PetPackDownload build() => const PetPackDownload();

  /// 依次下载这些时期的动画包；已经在下载时忽略。
  Future<void> start(List<PetStage> stages, {bool userInitiated = true}) async {
    if (state.running) return;
    final repo = ref.read(petPackRepositoryProvider);
    for (final stage in stages) {
      if (petPackBytes(stage) == 0) continue;
      state = PetPackDownload(stage: stage, running: true);
      NetworkFailure? failure;
      final ok = await repo.ensureStage(
        stage,
        onFailure: (error) => failure = error,
        onProgress: (done, total) => state = PetPackDownload(
          stage: stage,
          done: done,
          total: total,
          running: true,
        ),
      );
      // 下好的级立刻换成动画。
      ref.invalidate(petClipSourceProvider);
      if (!ok) {
        state = PetPackDownload(
          stage: stage,
          failed: true,
          failure: userInitiated ? failure : null,
        );
        return;
      }
    }
    state = const PetPackDownload();
  }

  /// 删掉全部已下载的动画包。
  Future<void> deleteAll() async {
    if (state.running) return;
    await ref.read(petPackRepositoryProvider).deleteAll();
    ref.invalidate(petClipSourceProvider);
    ref.invalidate(petPackMissingBytesProvider);
  }
}

/// 卡卡的成长 = 已冻结 kcal + 当前未关闭减脂时段的实时 kcal。
final petGrowthProvider = Provider<PetGrowth>((ref) {
  final ledger = ref.watch(petLedgerProvider);
  final openKcal = ref.watch(petOpenSegmentKcalProvider);
  final totalKcal = ledger.frozenKcal + openKcal;
  return computePetGrowth(totalKcal / kKcalPerKg);
});

/// One cut round's totals (see [cutRoundStatsProvider]).
class CutRoundStats {
  const CutRoundStats({
    required this.dayCount,
    required this.steps,
    required this.training,
    this.weight,
    this.weightExcluded = 0,
    this.dietMetDays = 0,
    this.dietMissedDays = 0,
  });

  /// Days from the round's start through its end (or today), inclusive.
  final int dayCount;

  /// Raw logged steps — day markers don't zero anything here.
  final int steps;
  final TrainingTally training;

  /// Start / end weight: the first / last 3 weigh-ins averaged, post-cheat
  /// ones dropped (see [roundWeightTrend]); null when none are left.
  final RoundWeightTrend? weight;

  /// Weigh-ins dropped for falling on or within 3 days after a 放纵日.
  final int weightExcluded;

  /// Past days judged within / over target (see [dietDayMet]).
  final int dietMetDays;
  final int dietMissedDays;

  int get avgSteps => dayCount <= 0 ? 0 : (steps / dayCount).round();
}

/// Like [_petDbTickProvider], plus weight logs — kept separate so a
/// weigh-in doesn't rebuild the heavier pet feeding log.
final _cutRoundTickProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(databaseProvider);
  var n = 0;
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.stepLogs,
          db.mealEntries,
          db.dayWorkouts,
          db.dayWorkoutItems,
          db.workoutSetLogs,
          db.dailyNutritionTargets,
          db.dietStrategyPlans,
          db.dayMarkers,
          db.weightLogs,
        ]),
      )
      .map((_) => ++n);
});

/// Totals for the cut round spanning `[start, end]`; an open round (`end`
/// null) runs through today.
final cutRoundStatsProvider = FutureProvider.autoDispose
    .family<CutRoundStats, ({DateTime start, DateTime? end})>((
      ref,
      range,
    ) async {
      ref.watch(_cutRoundTickProvider);
      final profile = ref.watch(profileProvider);
      final today = ref.watch(currentDayProvider);
      final start = CalendarDay.dayOnly(range.start);
      final end = CalendarDay.dayOnly(range.end ?? today);
      if (end.isBefore(start)) {
        return const CutRoundStats(
          dayCount: 0,
          steps: 0,
          training: TrainingTally(),
        );
      }

      final steps = await ref
          .read(stepRepositoryProvider)
          .totalStepsBetween(start, end);
      final training = await ref
          .read(workoutRepositoryProvider)
          .trainingTallyBetween(start, end);
      final weighIns = await ref
          .read(weightRepositoryProvider)
          .logsBetween(start, end);
      // 放纵日 shortly before the round still inflate its first weigh-ins.
      final markersForWeight = await ref
          .read(dayMarkerRepositoryProvider)
          .markersBetween(CalendarDay.addDays(start, -3), end);
      final weight = roundWeightTrend(
        logs: [for (final w in weighIns) (day: w.date, kg: w.weightKg)],
        cheatDays: {
          for (final e in markersForWeight.entries)
            if (e.value == DayMarkerType.cheatMeal) e.key,
        },
      );

      // Only finished days get a verdict.
      final yesterday = CalendarDay.addDays(today, -1);
      final judgedEnd = end.isAfter(yesterday) ? yesterday : end;
      var met = 0;
      var missed = 0;
      if (!judgedEnd.isBefore(start)) {
        final targets = await ref
            .read(dietStrategyRepositoryProvider)
            .targetsBetween(start, judgedEnd, profile);
        final intake = await ref
            .read(mealRepositoryProvider)
            .calorieTotalsBetween(start, judgedEnd);
        final markers = await ref
            .read(dayMarkerRepositoryProvider)
            .markersBetween(start, judgedEnd);
        for (
          var d = start;
          !d.isAfter(judgedEnd);
          d = CalendarDay.addDays(d, 1)
        ) {
          switch (dietDayMet(
            target: targets[d],
            intake: intake[d],
            marker: markers[d],
          )) {
            case true:
              met++;
            case false:
              missed++;
            case null:
              break;
          }
        }
      }

      return CutRoundStats(
        dayCount: CalendarDay.daysBetween(start, end) + 1,
        steps: steps,
        training: training,
        weight: weight.trend,
        weightExcluded: weight.excluded,
        dietMetDays: met,
        dietMissedDays: missed,
      );
    });

/// The cut round in progress, if any.
final currentCutRoundProvider = Provider<PetFeedSegment?>(
  (ref) => ref.watch(petLedgerProvider).openSegment,
);

// ─────────────────────────── 维持：阴阳天秤 + 心境 ───────────────────────────

final maintainLedgerRepositoryProvider = Provider<MaintainLedgerRepository>((
  ref,
) {
  return MaintainLedgerRepository(ref.watch(sharedPreferencesProvider));
});

final maintainLedgerProvider =
    NotifierProvider<MaintainLedgerNotifier, MaintainLedgerState>(
      MaintainLedgerNotifier.new,
    );

class MaintainLedgerNotifier extends Notifier<MaintainLedgerState> {
  @override
  MaintainLedgerState build() {
    return ref.read(maintainLedgerRepositoryProvider).load();
  }

  void reload() {
    state = ref.read(maintainLedgerRepositoryProvider).load();
  }

  /// Persist a ledger produced by [importMaintainGoalPeriods].
  Future<void> applyImport(MaintainLedgerState next) async {
    await ref.read(maintainLedgerRepositoryProvider).save(next);
    state = next;
  }

  /// Leaving maintain: bank the open stretch's balanced days, close it.
  Future<void> freezeLeavingMaintain(
    int openBalancedDays, {
    DateTime? endDay,
  }) async {
    state = await ref
        .read(maintainLedgerRepositoryProvider)
        .freezeOpenSegment(
          openBalancedDays: openBalancedDays,
          endDay: endDay ?? CalendarDay.todayLocal(),
        );
  }

  /// Entering maintain (or already on it with no open stretch): open one.
  Future<void> openForMaintain({DateTime? preferredStart}) async {
    state = await ref
        .read(maintainLedgerRepositoryProvider)
        .openSegment(preferredStart: preferredStart);
  }
}

/// 天秤上的一天，附带原始喂养记录（步数/饮食/放纵拆分，用于历史页）。
class MaintainHistoryDay {
  const MaintainHistoryDay({required this.record, required this.entry});

  final PetDayRecord record;
  final MaintainDayEntry entry;
}

class MaintainHistorySection {
  const MaintainHistorySection({required this.segment, required this.days});

  final PetFeedSegment segment;

  /// 新日期在前。只含上秤的日子。
  final List<MaintainHistoryDay> days;

  bool get isCurrent => segment.isOpen;

  MaintainBalance get balance =>
      MaintainBalance.fromEntries(days.map((d) => d.entry));
}

MaintainDayEntry? maintainEntryFromRecord(PetDayRecord r) {
  return MaintainDayEntry.fromContribution(
    date: r.date,
    totalKcal: r.totalKcal,
    dietCounted: r.dietCounted,
    tdee: r.tdee,
    cheatSurplusKcal: -r.cheatPenaltyKcal,
  );
}

Future<List<MaintainHistoryDay>> _buildMaintainDays({
  required Ref ref,
  required PetFeedSegment segment,
  UserProfile? profileForResolution,
  DateTime? through,
}) async {
  final records = await _buildPetDays(
    ref: ref,
    allowedDays: _daysInSegment(segment, through: through),
    profileForResolution: profileForResolution,
  );
  return [
    for (final r in records)
      if (maintainEntryFromRecord(r) case final entry?)
        MaintainHistoryDay(record: r, entry: entry),
  ];
}

/// 维持时段的天秤记录（新时段在前）。
final maintainHistoryProvider =
    FutureProvider.autoDispose<List<MaintainHistorySection>>((ref) async {
      ref.watch(_petDbTickProvider);
      ref.watch(petStepsTodayProvider);
      ref.watch(profileProvider);

      final ledger = ref.watch(maintainLedgerProvider);
      final profile = ref.read(profileProvider);

      // Migrate: already on maintain with no open stretch → open one.
      if (profile?.goal == FitnessGoal.maintain && ledger.openSegment == null) {
        await ref
            .read(maintainLedgerProvider.notifier)
            .openForMaintain(preferredStart: profile?.calorieStandardSince);
      }

      // Once: fold past 维持 stretches from the goal history into the ledger,
      // banking closed ones' balanced days the way leaving maintain would.
      final before = ref.read(maintainLedgerProvider);
      final maintainRepo = ref.read(maintainLedgerRepositoryProvider);
      if (!before.goalPeriodsImported &&
          !maintainRepo.load().goalPeriodsImported) {
        final imported = importMaintainGoalPeriods(
          before,
          ref.read(goalPeriodsProvider),
        );
        if (!_segmentsChanged(before.segments, imported.state.segments)) {
          await maintainRepo.save(imported.state);
        } else {
          var banked = 0;
          for (final segment in imported.addedClosed) {
            final days = await _buildMaintainDays(ref: ref, segment: segment);
            banked += days.where((d) => d.entry.balanced).length;
          }
          await ref
              .read(maintainLedgerProvider.notifier)
              .applyImport(
                imported.state.copyWith(
                  frozenBalancedDays:
                      imported.state.frozenBalancedDays + banked,
                ),
              );
        }
      }

      final state = ref.read(maintainLedgerProvider);
      final sections = <MaintainHistorySection>[];
      for (final segment in state.segments.reversed) {
        sections.add(
          MaintainHistorySection(
            segment: segment,
            days: await _buildMaintainDays(ref: ref, segment: segment),
          ),
        );
      }
      return sections;
    });

/// 所有维持时段累计的天秤（离开维持后保留，下次维持接着累计）。
final maintainBalanceProvider = Provider<MaintainBalance>((ref) {
  final sections = ref.watch(maintainHistoryProvider).value;
  if (sections == null) return const MaintainBalance();
  return MaintainBalance.fromEntries([
    for (final section in sections)
      for (final d in section.days) d.entry,
  ]);
});

/// 当前维持时段的天秤；已关闭时段的平衡日已计入账本的冻结值。
final _maintainCurrentBalanceProvider = Provider<MaintainBalance>((ref) {
  final sections = ref.watch(maintainHistoryProvider).value;
  if (sections == null) return const MaintainBalance();
  for (final section in sections) {
    if (section.isCurrent) return section.balance;
  }
  return const MaintainBalance();
});

/// 今日是否已上秤；未上秤时为 null。
final maintainTodayEntryProvider = Provider<MaintainDayEntry?>((ref) {
  final sections = ref.watch(maintainHistoryProvider).value;
  if (sections == null) return null;
  final today = CalendarDay.todayLocal();
  for (final section in sections) {
    if (!section.isCurrent) continue;
    for (final d in section.days) {
      if (d.entry.date == today) return d.entry;
    }
  }
  return null;
});

/// 心境 = 已冻结平衡日 + 当前维持时段平衡日。
final mindProgressProvider = Provider<MindProgress>((ref) {
  final ledger = ref.watch(maintainLedgerProvider);
  final open = ref.watch(_maintainCurrentBalanceProvider).balancedDays;
  return computeMindProgress(ledger.frozenBalancedDays + open);
});

/// Balanced days in the open maintain stretch, computed before a goal switch
/// (avoids watching profileProvider from inside ProfileNotifier.save).
Future<int> openMaintainBalancedDaysBeforeGoalSwitch(
  Ref ref,
  UserProfile currentProfile, {
  DateTime? through,
}) async {
  final segment = ref.read(maintainLedgerProvider).openSegment;
  if (segment == null) return 0;
  final days = await _buildMaintainDays(
    ref: ref,
    segment: segment,
    profileForResolution: currentProfile,
    through: through,
  );
  return days.where((d) => d.entry.balanced).length;
}
