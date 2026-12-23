import 'package:drift/drift.dart';

class FoodItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// English display name; only populated for curated seed foods. Null for
  /// user-created custom foods and any seed rows without a translation yet.
  TextColumn get nameEn => text().nullable()();
  TextColumn get category => text()();
  RealColumn get kcalPer100 => real()();
  RealColumn get proteinPer100 => real()();
  RealColumn get carbPer100 => real()();
  RealColumn get fatPer100 => real()();

  /// Estimated alcohol g/100g (mainly beverages with residual energy).
  RealColumn get alcoholPer100 => real().withDefault(const Constant(0.0))();

  /// Dietary fiber g/100g (营养成分表常见项).
  RealColumn get fiberPer100 => real().withDefault(const Constant(0.0))();

  /// Sodium mg/100g.
  RealColumn get sodiumMgPer100 => real().withDefault(const Constant(0.0))();

  /// Sugars g/100g.
  RealColumn get sugarPer100 => real().withDefault(const Constant(0.0))();

  /// Saturated fat g/100g.
  RealColumn get saturatedFatPer100 =>
      real().withDefault(const Constant(0.0))();

  /// Calcium mg/100g.
  RealColumn get calciumMgPer100 => real().withDefault(const Constant(0.0))();

  /// Drinking-water volume per 100 g/ml. Only plain water and mineral water
  /// are seeded above zero; other foods stay at the default.
  RealColumn get waterMlPer100 => real().withDefault(const Constant(0.0))();

  /// User-created foods survive seed sync deletion.
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  BoolColumn get isTemporary => boolean().withDefault(const Constant(false))();
}

class FoodServings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get foodId => integer()();
  TextColumn get label => text()();

  /// Stored as grams; ml labels use ≈1 ml = 1 g.
  RealColumn get grams => real()();
}

class FavoriteFoods extends Table {
  IntColumn get foodId => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {foodId};
}

/// A food swiped off the 最近 (Recent) list. [hiddenAtEntryId] snapshots the
/// newest `meal_entries.id` for that food at hide time — logging it again
/// afterward naturally un-hides it (the recents query only excludes a food
/// while no meal entry newer than the hide exists), so "removed" reads as
/// "not recent anymore", not "never show again".
class HiddenRecentFoods extends Table {
  IntColumn get foodId => integer()();
  IntColumn get hiddenAtEntryId => integer()();

  @override
  Set<Column> get primaryKey => {foodId};
}

class WeightLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  RealColumn get weightKg => real()();
  RealColumn get bodyFatPct => real().nullable()();

  /// Daily exercise minutes for this log date (not per-session).
  IntColumn get exerciseMinutes => integer().nullable()();
}

class MealEntries extends Table {
  /// Snapshot counted towards drinking water; legacy entries stay at zero.
  RealColumn get waterMl => real().withDefault(const Constant(0.0))();

  BoolColumn get caloriesOnly => boolean().withDefault(const Constant(false))();
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get mealType => text()();
  IntColumn get foodId => integer()();
  TextColumn get foodName => text()();
  RealColumn get grams => real()();
  RealColumn get calories => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbG => real()();
  RealColumn get fatG => real()();
  RealColumn get alcoholG => real().withDefault(const Constant(0.0))();
  RealColumn get fiberG => real().withDefault(const Constant(0.0))();
  RealColumn get sodiumMg => real().withDefault(const Constant(0.0))();
  RealColumn get sugarG => real().withDefault(const Constant(0.0))();
  RealColumn get saturatedFatG => real().withDefault(const Constant(0.0))();
  RealColumn get calciumMg => real().withDefault(const Constant(0.0))();

  /// Moment the food was logged (v39); null for older rows. A meal's time is
  /// the earliest of its entries' — see `mealLoggedAt`.
  DateTimeColumn get loggedAt => dateTime().nullable()();
}

class MealPresets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class MealPresetItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get presetId => integer()();
  IntColumn get foodId => integer()();
  TextColumn get foodName => text()();
  RealColumn get grams => real()();
  TextColumn get mealType => text()();
}

class WaterLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get ml => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {date},
  ];
}

/// Daily step totals synced from HealthKit / Health Connect.
class StepLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get steps => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {date},
  ];
}

class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Catalog of exercises (`unit`: reps | seconds).
class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get unit => text()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  /// English category key: chest, back, legs, core, core_timed, cardio,
  /// shoulders_arms, custom, other.
  TextColumn get category => text().withDefault(const Constant('other'))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {name},
  ];
}

class WorkoutPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class WorkoutPlanItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId => integer()();
  IntColumn get exerciseId => integer()();
  TextColumn get exerciseName => text()();
  IntColumn get targetSets => integer()();

  /// Target reps, or target seconds when the exercise unit is seconds.
  IntColumn get targetReps => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Legacy plan-item annotation; new notes live on [DayWorkoutItems.note].
  TextColumn get note => text().nullable()();
}

class DayWorkouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get planId => integer().nullable()();
  TextColumn get planName => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// JSON array of exercise IDs explicitly removed from this training group.
  TextColumn get skippedExerciseIds =>
      text().withDefault(const Constant('[]'))();
}

class DayWorkoutItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get dayWorkoutId => integer()();
  IntColumn get exerciseId => integer()();
  TextColumn get exerciseName => text()();
  IntColumn get targetSets => integer()();
  IntColumn get targetReps => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();

  /// Optional actual weight (kg) used today for this exercise.
  RealColumn get actualWeightKg => real().nullable()();

  /// Display unit for [actualWeightKg]: `kg` or `lbs`. Null means kg.
  TextColumn get actualWeightUnit => text().nullable()();

  /// Optional per-exercise reflection ("心得") for this day.
  TextColumn get note => text().nullable()();

  /// Set count just before the done checkbox filled the rest. Unchecking
  /// restores this many sets instead of wiping the item back to zero.
  IntColumn get setsBeforeDone => integer().nullable()();

  /// Moment the first set was logged or the item was checked done (v39);
  /// cleared when its sets drop back to zero. Null for older rows.
  DateTimeColumn get performedAt => dateTime().nullable()();
}

class WorkoutSetLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get exerciseId => integer()();
  TextColumn get exerciseName => text()();
  IntColumn get setIndex => integer()();
  IntColumn get reps => integer().nullable()();
  IntColumn get durationSec => integer().nullable()();
  IntColumn get dayWorkoutItemId => integer().nullable()();
}

/// Immutable fat-loss strategy versions. Dates are stored as local
/// `yyyy-MM-dd` text so time-zone / DST changes cannot shift a day.
@DataClassName('DietStrategyPlanRow')
class DietStrategyPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get version => integer()();
  TextColumn get strategy => text()();
  TextColumn get status => text()();
  TextColumn get effectiveFrom => text()();
  TextColumn get endedOn => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get referenceWeightKg => real()();
  RealColumn get estimatedTdee => real()();
  RealColumn get deficitFraction => real()();
  RealColumn get proteinPerKg => real()();
  RealColumn get fatPerKg => real()();
  RealColumn get baseEnergy => real()();

  /// 3-5 letter H/M/L code for carb cycling (day-count cycle, not weekday).
  TextColumn get schedule => text().nullable()();

  IntColumn get cycleStartIndex => integer().withDefault(const Constant(0))();

  /// Deprecated (was the deficit-based amplitude); no longer written.
  RealColumn get carbAmplitudeG => real().nullable()();

  /// Carb-cycle low/high-day multipliers (g per kg reference weight).
  RealColumn get lowProteinPerKg => real().nullable()();
  RealColumn get lowCarbPerKg => real().nullable()();
  RealColumn get lowFatPerKg => real().nullable()();
  RealColumn get highProteinPerKg => real().nullable()();
  RealColumn get highCarbPerKg => real().nullable()();
  RealColumn get highFatPerKg => real().nullable()();
  IntColumn get taperStage => integer().withDefault(const Constant(0))();
  TextColumn get observationStart => text().nullable()();
  IntColumn get observationDays => integer().withDefault(const Constant(14))();
  TextColumn get reason => text().withDefault(const Constant(''))();
  IntColumn get legacyCalories => integer().nullable()();
}

/// Per-day resolved target snapshot (history stays fixed once written).
@DataClassName('DailyNutritionTargetRow')
class DailyNutritionTargets extends Table {
  TextColumn get date => text()();
  IntColumn get planId => integer().nullable()();
  IntColumn get planVersion => integer().nullable()();
  TextColumn get strategy => text().nullable()();
  TextColumn get dayType => text().nullable()();
  IntColumn get cycleIndex => integer().nullable()();
  BoolColumn get cyclePaused => boolean().nullable()();
  RealColumn get calories => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbG => real()();
  RealColumn get fatG => real()();
  RealColumn get estimatedTdee => real().nullable()();
  TextColumn get source => text()();
  TextColumn get status => text().withDefault(const Constant('confirmed'))();
  TextColumn get reason => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {date};
}

/// User confirmation that a day's diet log is complete (unknown when absent).
@DataClassName('DayDietConfirmationRow')
class DayDietConfirmations extends Table {
  TextColumn get date => text()();
  BoolColumn get complete => boolean()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {date};
}

/// Per-day 放纵日/休息日/冲碳日 override marker; see `domain/day_marker.dart`.
/// `type` stores a [DayMarkerType] name. `updatedAt` retains the original
/// mark time, which gates the optional carb-cycle pause. Added setting columns
/// default to the pre-v30 behavior for migrated rows; new rows set them
/// explicitly.
@DataClassName('DayMarkerRow')
class DayMarkers extends Table {
  TextColumn get date => text()();
  TextColumn get type => text()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get pauseCarbCycle =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get cheatPenaltyEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get cheatPenaltyKcal =>
      integer().withDefault(const Constant(1000))();
  BoolColumn get includeSteps => boolean().withDefault(const Constant(false))();
  BoolColumn get includeDiet => boolean().withDefault(const Constant(false))();
  BoolColumn get excludeContributions =>
      boolean().withDefault(const Constant(true))();

  /// 冲碳日 carbs, g per kg reference weight (v34); null for other types.
  RealColumn get carbLoadCarbPerKg => real().nullable()();

  @override
  Set<Column> get primaryKey => {date};
}

/// One daily journal note per calendar day.
class DailyNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get content => text()();
  DateTimeColumn get updatedAt => dateTime()();

  /// Editor mode: `record` (free text) or `plan` (newline-separated items).
  TextColumn get mode => text().withDefault(const Constant('record'))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {date, mode},
  ];
}
