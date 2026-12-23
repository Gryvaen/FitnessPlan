import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';
import 'cycle_alignment_migration.dart';

part 'db.g.dart';

@DriftDatabase(
  tables: [
    FoodItems,
    FoodServings,
    FavoriteFoods,
    HiddenRecentFoods,
    WeightLogs,
    MealEntries,
    MealPresets,
    MealPresetItems,
    WaterLogs,
    StepLogs,
    AppMeta,
    Exercises,
    WorkoutPlans,
    WorkoutPlanItems,
    DayWorkouts,
    DayWorkoutItems,
    WorkoutSetLogs,
    DailyNotes,
    DietStrategyPlans,
    DailyNutritionTargets,
    DayDietConfirmations,
    DayMarkers,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  /// Bump together with a new migration step.
  static const currentSchemaVersion = 41;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createFoodNameIndex();
      await _createDateIndices();
      await seedBuiltinExercises();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await _addColumnIfMissing(m, weightLogs, weightLogs.bodyFatPct);
      }
      if (from < 3) {
        await _addColumnIfMissing(m, weightLogs, weightLogs.exerciseMinutes);
        // v2 had minutes_per_session; copy into daily exercise_minutes.
        if (from >= 2) {
          await customStatement(
            'UPDATE weight_logs SET exercise_minutes = minutes_per_session '
            'WHERE exercise_minutes IS NULL AND minutes_per_session IS NOT NULL',
          );
        }
      }
      if (from < 4) {
        // Keep lowest id per duplicate name before unique index.
        await customStatement('''
DELETE FROM food_items
WHERE id NOT IN (
  SELECT MIN(id) FROM food_items GROUP BY name
)
''');
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS food_items_name_unique '
          'ON food_items (name)',
        );
        await m.createTable(appMeta);
      }
      if (from < 5) {
        await m.createTable(favoriteFoods);
      }
      if (from < 6) {
        await _addColumnIfMissing(m, foodItems, foodItems.alcoholPer100);
      }
      if (from < 7) {
        await _addColumnIfMissing(m, foodItems, foodItems.isCustom);
        await m.createTable(foodServings);
        await m.createTable(mealPresets);
        await m.createTable(mealPresetItems);
        await m.createTable(waterLogs);
      }
      if (from < 8) {
        await _addColumnIfMissing(m, mealEntries, mealEntries.alcoholG);
      }
      if (from < 9) {
        await m.createTable(exercises);
        await m.createTable(workoutPlans);
        await m.createTable(workoutPlanItems);
        await m.createTable(dayWorkouts);
        await m.createTable(dayWorkoutItems);
        await m.createTable(workoutSetLogs);
        await seedBuiltinExercises();
      }
      if (from < 10) {
        await m.createTable(dailyNotes);
      }
      if (from < 11) {
        await _addColumnIfMissing(m, exercises, exercises.category);
        await seedBuiltinExercises();
      }
      if (from < 12) {
        await customStatement(
          "UPDATE exercises SET category = 'shoulders' "
          "WHERE category = 'shoulders_arms'",
        );
        await customStatement(
          "UPDATE exercises SET category = 'core' "
          "WHERE category IN ('core_timed', 'other', 'custom')",
        );
        await seedBuiltinExercises();
      }
      if (from < 13) {
        await customStatement('DELETE FROM exercises WHERE is_custom = 0');
      }
      if (from < 14) {
        await m.createTable(stepLogs);
      }
      if (from < 15) {
        // Drop UNIQUE(date) so a day can hold multiple plans.
        await customStatement('''
CREATE TABLE day_workouts_new (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  date INTEGER NOT NULL,
  plan_id INTEGER NULL,
  plan_name TEXT NULL
)
''');
        await customStatement(
          'INSERT INTO day_workouts_new (id, date, plan_id, plan_name) '
          'SELECT id, date, plan_id, plan_name FROM day_workouts',
        );
        await customStatement('DROP TABLE day_workouts');
        await customStatement(
          'ALTER TABLE day_workouts_new RENAME TO day_workouts',
        );
      }
      if (from < 16) {
        await _addColumnIfMissing(m, foodItems, foodItems.fiberPer100);
        await _addColumnIfMissing(m, foodItems, foodItems.sodiumMgPer100);
        await _addColumnIfMissing(m, foodItems, foodItems.sugarPer100);
        await _addColumnIfMissing(m, foodItems, foodItems.saturatedFatPer100);
        await _addColumnIfMissing(m, mealEntries, mealEntries.fiberG);
        await _addColumnIfMissing(m, mealEntries, mealEntries.sodiumMg);
        await _addColumnIfMissing(m, mealEntries, mealEntries.sugarG);
        await _addColumnIfMissing(m, mealEntries, mealEntries.saturatedFatG);
      }
      if (from < 17) {
        // Additive only: strategy versions + per-day target snapshots +
        // diet completeness confirmations. Existing rows are untouched;
        // days without a snapshot resolve to the profile target and are
        // labelled as legacy estimates in the UI.
        await transaction(() async {
          await m.createTable(dietStrategyPlans);
          await m.createTable(dailyNutritionTargets);
          await m.createTable(dayDietConfirmations);
        });
      }
      if (from < 18) {
        await _addColumnIfMissing(m, foodItems, foodItems.calciumMgPer100);
        await _addColumnIfMissing(m, mealEntries, mealEntries.calciumMg);
      }
      if (from < 19) {
        await m.createTable(hiddenRecentFoods);
      }
      if (from < 20) {
        await _addColumnIfMissing(m, workoutPlanItems, workoutPlanItems.note);
        await _addColumnIfMissing(
          m,
          dayWorkoutItems,
          dayWorkoutItems.actualWeightKg,
        );
      }
      if (from < 21) {
        await _addColumnIfMissing(m, dayWorkoutItems, dayWorkoutItems.note);
      }
      if (from < 22) {
        await _addColumnIfMissing(
          m,
          dayWorkoutItems,
          dayWorkoutItems.actualWeightUnit,
        );
      }
      if (from < 23) {
        // Carb cycling switched from a deficit-scaled weekly amplitude to
        // direct weight × macro multipliers; old carb-cycle plans (7-day
        // schedule + carb_amplitude_g) are not migrated, only new columns
        // are added. `carb_amplitude_g` stays but is no longer written.
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.lowProteinPerKg,
        );
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.lowCarbPerKg,
        );
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.lowFatPerKg,
        );
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.highProteinPerKg,
        );
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.highCarbPerKg,
        );
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.highFatPerKg,
        );
      }
      if (from < 24) {
        await _createDateIndices();
      }
      if (from < 26) {
        await _addColumnIfMissing(m, dayWorkouts, dayWorkouts.sortOrder);
      }
      if (from < 27) {
        await m.createTable(dayMarkers);
      }
      if (from < 28) {
        await _addColumnIfMissing(m, foodItems, foodItems.nameEn);
      }
      if (from < 29) {
        await _addColumnIfMissing(
          m,
          dayWorkoutItems,
          dayWorkoutItems.setsBeforeDone,
        );
      }
      if (from < 30) {
        await _addColumnIfMissing(m, dayMarkers, dayMarkers.pauseCarbCycle);
        await _addColumnIfMissing(
          m,
          dayMarkers,
          dayMarkers.cheatPenaltyEnabled,
        );
        await _addColumnIfMissing(m, dayMarkers, dayMarkers.cheatPenaltyKcal);
        await _addColumnIfMissing(
          m,
          dayMarkers,
          dayMarkers.excludeContributions,
        );
      }
      if (from < 31) {
        await _addColumnIfMissing(m, dayMarkers, dayMarkers.includeSteps);
        await _addColumnIfMissing(m, dayMarkers, dayMarkers.includeDiet);
        await customStatement('''
UPDATE day_markers SET
  include_steps = NOT exclude_contributions,
  include_diet = NOT exclude_contributions AND
    (type != 'cheatMeal' OR NOT cheat_penalty_enabled)
''');
      }
      if (from < 32) {
        await _addColumnIfMissing(
          m,
          dietStrategyPlans,
          dietStrategyPlans.cycleStartIndex,
        );
        // v33 repairs both legacy resets and the v32 calendar-only repair.
      }
      if (from < 33) {
        await _addColumnIfMissing(
          m,
          dailyNutritionTargets,
          dailyNutritionTargets.cycleIndex,
        );
        await _addColumnIfMissing(
          m,
          dailyNutritionTargets,
          dailyNutritionTargets.cyclePaused,
        );
        await repairLegacyCycleAlignment(this);
      }
      if (from < 34) {
        await _addColumnIfMissing(m, dayMarkers, dayMarkers.carbLoadCarbPerKg);
        // Cheat days never paused the cycle before v34, but rows migrated in
        // at v30 picked up the column default (true). Every marker type now
        // honors the flag, so clear it to keep those days' history as-is.
        await customStatement(
          "UPDATE day_markers SET pause_carb_cycle = 0 WHERE type = 'cheatMeal'",
        );
      }
      if (from < 35) {
        // Additive: existing notes default to the free-text `record` mode.
        await _addColumnIfMissing(m, dailyNotes, dailyNotes.mode);
      }
      if (from < 38) {
        final exists = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'meal_entries'",
        ).get();
        if (exists.isNotEmpty) {
          await _addColumnIfMissing(m, mealEntries, mealEntries.caloriesOnly);
        }
      }
      if (from < 37) {
        final existingFoodTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'food_items'",
        ).get();
        if (existingFoodTable.isNotEmpty) {
          await _addColumnIfMissing(m, foodItems, foodItems.isTemporary);
          // alterTable copies the current schema, so later food columns must
          // already exist on pre-v37 tables.
          await _addColumnIfMissing(m, foodItems, foodItems.waterMlPer100);
          await customStatement('DROP INDEX IF EXISTS food_items_name_unique');
          await m.alterTable(TableMigration(foodItems));
          await _createFoodNameIndex();
        }
      }
      if (from < 36) {
        await m.alterTable(TableMigration(dailyNotes));
      }
      if (from < 39) {
        // Additive: rows logged before v39 keep a null time. Partial legacy
        // databases may lack either table.
        for (final (table, column) in <(TableInfo, GeneratedColumn)>[
          (mealEntries, mealEntries.loggedAt),
          (dayWorkoutItems, dayWorkoutItems.performedAt),
        ]) {
          final exists = await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
            variables: [Variable.withString(table.actualTableName)],
          ).get();
          if (exists.isNotEmpty) await _addColumnIfMissing(m, table, column);
        }
      }
      if (from < 41) {
        final mealTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'meal_entries'",
        ).get();
        if (mealTable.isNotEmpty) {
          await _addColumnIfMissing(m, mealEntries, mealEntries.waterMl);
        }
        final foodTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'food_items'",
        ).get();
        if (foodTable.isNotEmpty) {
          await _addColumnIfMissing(m, foodItems, foodItems.waterMlPer100);
          // Built-in drinking water; custom foods that share these names stay at 0.
          await customStatement(
            "UPDATE food_items SET water_ml_per100 = 100 "
            "WHERE name IN ('水', '矿泉水') AND is_custom = 0",
          );
        }
      }
      if (from < 40) {
        final exists = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'day_workouts'",
        ).get();
        if (exists.isNotEmpty) {
          await _addColumnIfMissing(
            m,
            dayWorkouts,
            dayWorkouts.skippedExerciseIds,
          );
        }
      }
    },
  );

  Future<void> _createFoodNameIndex() => customStatement(
    'CREATE UNIQUE INDEX IF NOT EXISTS food_items_name_unique '
    'ON food_items(name) WHERE is_temporary = 0',
  );

  /// Non-unique indices on the `date` columns behind the app's most common
  /// range/equality filters — `weight_logs`, `meal_entries`, `day_workouts`
  /// and `workout_set_logs` had none (unlike `water_logs`/`step_logs`/
  /// `daily_nutrition_targets`, which already get one for free via a unique
  /// key or primary key on `date`). Cheap and safe at any row count;
  /// `IF NOT EXISTS` makes this idempotent for `onCreate` and `onUpgrade`
  /// alike.
  Future<void> _createDateIndices() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_weight_logs_date '
      'ON ${weightLogs.actualTableName}(date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_meal_entries_date '
      'ON ${mealEntries.actualTableName}(date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_day_workouts_date '
      'ON ${dayWorkouts.actualTableName}(date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_workout_set_logs_date '
      'ON ${workoutSetLogs.actualTableName}(date)',
    );
  }

  /// Legacy hook kept for migration call sites; no exercises are pre-seeded.
  Future<void> seedBuiltinExercises() async {}

  /// `ALTER TABLE ADD COLUMN` that tolerates columns which already exist.
  ///
  /// Tables created in an earlier step of the same upgrade (via
  /// `createTable`) already carry the current schema, and a previously
  /// interrupted upgrade may have added the column without bumping the
  /// version; both would otherwise abort the whole migration.
  Future<void> _addColumnIfMissing(
    Migrator m,
    TableInfo table,
    GeneratedColumn column,
  ) async {
    final rows = await customSelect(
      'PRAGMA table_info("${table.actualTableName}")',
    ).get();
    for (final row in rows) {
      if (row.read<String>('name') == column.name) return;
    }
    await m.addColumn(table, column);
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'fitness_plan.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
