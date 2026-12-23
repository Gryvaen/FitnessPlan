import 'package:drift/drift.dart';

import '../../domain/calendar_day.dart';
import '../../domain/models.dart';
import '../db.dart';
import '../../domain/food_quantity.dart';
import '../../domain/temporary_food_draft.dart';

/// A meal's time: the earliest [MealEntry.loggedAt] among its entries, or
/// null when none carries one (rows logged before v39).
DateTime? mealLoggedAt(Iterable<MealEntry> entries) {
  DateTime? first;
  for (final entry in entries) {
    final at = entry.loggedAt;
    if (at != null && (first == null || at.isBefore(first))) first = at;
  }
  return first;
}

/// One calendar day of logged meals, newest-first when listed as history.
class MealHistoryDay {
  const MealHistoryDay({
    required this.date,
    this.calories = 0,
    this.mealTypes = const [],
    this.foodIds = const {},
  });

  final DateTime date;
  final double calories;

  /// Meal slots that have at least one entry, in [MealType] order.
  final List<MealType> mealTypes;
  final Set<int> foodIds;

  bool get hasActivity => foodIds.isNotEmpty;
}

class _MealHistoryAgg {
  double calories = 0;
  final mealTypes = <MealType>{};
  final foodIds = <int>{};
}

class CopyDayResult {
  const CopyDayResult({
    required this.copied,
    required this.skippedMissingFood,
    this.skippedDuplicate = 0,
    this.skippedTemporary = 0,
  });

  final int skippedTemporary;
  final int copied;
  final int skippedMissingFood;
  final int skippedDuplicate;
}

class MealRepository {
  MealRepository(this._db);

  final AppDatabase _db;

  DateTime _dayStart(DateTime d) => CalendarDay.dayOnly(d);
  DateTime _dayEnd(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  Stream<List<MealEntry>> watchForDay(DateTime day) {
    final start = _dayStart(day);
    final end = _dayEnd(day);
    return (_db.select(_db.mealEntries)
          ..where((t) => t.date.isBetweenValues(start, end))
          ..orderBy([
            (t) => OrderingTerm.asc(t.mealType),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Future<List<MealEntry>> forDay(DateTime day) {
    final start = _dayStart(day);
    final end = _dayEnd(day);
    return (_db.select(_db.mealEntries)
          ..where((t) => t.date.isBetweenValues(start, end))
          ..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .get();
  }

  MacroIntake _intakeFor(FoodItem food, double grams) {
    return MacroIntake.fromGrams(
      grams: grams,
      kcalPer100: food.kcalPer100,
      proteinPer100: food.proteinPer100,
      carbPer100: food.carbPer100,
      fatPer100: food.fatPer100,
      alcoholPer100: food.alcoholPer100,
      fiberPer100: food.fiberPer100,
      sodiumMgPer100: food.sodiumMgPer100,
      sugarPer100: food.sugarPer100,
      saturatedFatPer100: food.saturatedFatPer100,
      calciumMgPer100: food.calciumMgPer100,
    );
  }

  Future<int> addTemporary({
    required DateTime date,
    required MealType mealType,
    required TemporaryFoodDraft draft,
    required double grams,
  }) => _db.transaction(() async {
    CalendarDay.ensureEditableDay(date);
    if (draft.name.trim().isEmpty ||
        !grams.isFinite ||
        (draft.caloriesOnly ? grams != 0 : grams <= 0) ||
        (draft.totalGrams != null &&
            (!draft.totalGrams!.isFinite ||
                draft.totalGrams! <= 0 ||
                draft.totalGrams != grams))) {
      throw ArgumentError('Invalid temporary food');
    }
    final food = draft.per100g();
    final values = [
      draft.nutrition.calories,
      food.kcalPer100,
      food.proteinPer100,
      food.carbPer100,
      food.fatPer100,
      food.alcoholPer100,
      food.fiberPer100,
      food.sodiumMgPer100,
      food.sugarPer100,
      food.saturatedFatPer100,
      food.calciumMgPer100,
    ];
    if (values.any((v) => !v.isFinite || v < 0)) {
      throw ArgumentError('Invalid nutrition');
    }
    final intake = draft.intake(grams);
    if ([
      intake.calories,
      intake.proteinG,
      intake.carbG,
      intake.fatG,
      intake.alcoholG,
      intake.fiberG,
      intake.sodiumMg,
      intake.sugarG,
      intake.saturatedFatG,
      intake.calciumMg,
    ].any((v) => !v.isFinite || v < 0)) {
      throw ArgumentError('Invalid nutrition');
    }
    final id = await _db
        .into(_db.foodItems)
        .insert(food.toCompanion(true).copyWith(id: const Value.absent()));
    return add(
      date: date,
      mealType: mealType,
      food: food.copyWith(id: id),
      grams: grams,
      intakeOverride: intake,
      caloriesOnly: draft.caloriesOnly,
    );
  });

  Future<int> add({
    required DateTime date,
    required MealType mealType,
    required FoodItem food,
    required double grams,
    MacroIntake? intakeOverride,
    bool caloriesOnly = false,
    DateTime? now,
  }) async {
    CalendarDay.ensureEditableDay(date, now);
    final intake = intakeOverride ?? _intakeFor(food, grams);
    return _db
        .into(_db.mealEntries)
        .insert(
          MealEntriesCompanion.insert(
            waterMl: Value(
              mealWaterMl(food: food, grams: grams, caloriesOnly: caloriesOnly),
            ),
            caloriesOnly: Value(caloriesOnly),
            date: _dayStart(date),
            mealType: mealType.name,
            foodId: food.id,
            foodName: food.name,
            grams: grams,
            calories: intake.calories,
            proteinG: intake.proteinG,
            carbG: intake.carbG,
            fatG: intake.fatG,
            alcoholG: Value(intake.alcoholG),
            fiberG: Value(intake.fiberG),
            sodiumMg: Value(intake.sodiumMg),
            sugarG: Value(intake.sugarG),
            saturatedFatG: Value(intake.saturatedFatG),
            calciumMg: Value(intake.calciumMg),
            loggedAt: Value(now ?? DateTime.now()),
          ),
        );
  }

  Future<MealEntry?> byId(int id) => (_db.select(
    _db.mealEntries,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> updateCaloriesOnly({
    required int id,
    required MealType mealType,
    required double calories,
  }) async {
    final entry = await byId(id);
    if (entry == null || !entry.caloriesOnly) {
      throw StateError('Not a calorie record');
    }
    CalendarDay.ensureEditableDay(entry.date);
    if (!calories.isFinite || calories < 0) {
      throw ArgumentError('Invalid calories');
    }
    await (_db.update(_db.mealEntries)..where((t) => t.id.equals(id))).write(
      MealEntriesCompanion(
        mealType: Value(mealType.name),
        calories: Value(calories),
      ),
    );
  }

  Future<void> update({
    required int id,
    required MealType mealType,
    required FoodItem food,
    required double grams,
  }) async {
    final existing = await byId(id);
    if (existing == null) return;
    CalendarDay.ensureEditableDay(existing.date);
    if (existing.caloriesOnly) throw StateError("Use updateCaloriesOnly");
    final intake = _intakeFor(food, grams);
    await (_db.update(_db.mealEntries)..where((t) => t.id.equals(id))).write(
      MealEntriesCompanion(
        mealType: Value(mealType.name),
        foodId: Value(food.id),
        foodName: Value(food.name),
        waterMl: Value(mealWaterMl(food: food, grams: grams)),
        grams: Value(grams),
        calories: Value(intake.calories),
        proteinG: Value(intake.proteinG),
        carbG: Value(intake.carbG),
        fatG: Value(intake.fatG),
        alcoholG: Value(intake.alcoholG),
        fiberG: Value(intake.fiberG),
        sodiumMg: Value(intake.sodiumMg),
        sugarG: Value(intake.sugarG),
        saturatedFatG: Value(intake.saturatedFatG),
        calciumMg: Value(intake.calciumMg),
      ),
    );
  }

  /// Moves an existing entry to a different meal type (e.g. drag-and-drop
  /// between sections), keeping its food/grams/macros unchanged.
  Future<void> moveMealType({
    required int id,
    required MealType mealType,
  }) async {
    final existing = await byId(id);
    if (existing == null) return;
    CalendarDay.ensureEditableDay(existing.date);
    await (_db.update(_db.mealEntries)..where((t) => t.id.equals(id))).write(
      MealEntriesCompanion(mealType: Value(mealType.name)),
    );
  }

  Future<void> delete(int id) async {
    final existing = await byId(id);
    if (existing == null) return;
    CalendarDay.ensureEditableDay(existing.date);
    await (_db.delete(_db.mealEntries)..where((t) => t.id.equals(id))).go();
  }

  /// Quick "clear this meal": deletes every entry of [mealType] on [day].
  Future<int> deleteMealType(DateTime day, MealType mealType) async {
    CalendarDay.ensureEditableDay(day);
    final start = _dayStart(day);
    final end = _dayEnd(day);
    return (_db.delete(_db.mealEntries)..where(
          (t) =>
              t.date.isBetweenValues(start, end) &
              t.mealType.equals(mealType.name),
        ))
        .go();
  }

  /// 「删除今日所有记录」: deletes every entry on [day]; returns how many.
  Future<int> deleteDay(DateTime day) async {
    CalendarDay.ensureEditableDay(day);
    final start = _dayStart(day);
    final end = _dayEnd(day);
    return (_db.delete(
      _db.mealEntries,
    )..where((t) => t.date.isBetweenValues(start, end))).go();
  }

  /// Appends [from] day's meals not already named in the same meal type on
  /// [to]. Recalculates macros from current food rows.
  /// [to] must be today; [from] may be any past day.
  Future<CopyDayResult> copyDay({
    required DateTime from,
    required DateTime to,
    MealType? mealType,
  }) async {
    CalendarDay.ensureEditableDay(to);
    final source = await forDay(from);
    final filtered = mealType == null
        ? source
        : source.where((e) => e.mealType == mealType.name).toList();
    if (filtered.isEmpty) {
      return const CopyDayResult(copied: 0, skippedMissingFood: 0);
    }

    // One batched lookup instead of one SELECT per entry.
    final foodIds = {for (final e in filtered) e.foodId}.toList();
    final foods = await (_db.select(
      _db.foodItems,
    )..where((t) => t.id.isIn(foodIds))).get();
    final foodById = {for (final f in foods) f.id: f};

    var skippedTemporary = 0;
    var copied = 0;
    var skipped = 0;
    var skippedDuplicate = 0;
    // Transaction (matching applyPreset) so a crash mid-copy can't leave
    // only some of the day's entries copied.
    await _db.transaction(() async {
      final existing = await forDay(to);
      String nameKey(String name) => name.trim();
      final namesByMealType = <String, Set<String>>{};
      for (final entry in existing) {
        namesByMealType
            .putIfAbsent(entry.mealType, () => <String>{})
            .add(nameKey(entry.foodName));
      }
      for (final entry in filtered.reversed) {
        final food = foodById[entry.foodId];
        if (food == null) {
          skipped++;
          continue;
        }
        if (food.isTemporary) {
          skippedTemporary++;
          continue;
        }
        final names = namesByMealType.putIfAbsent(
          entry.mealType,
          () => <String>{},
        );
        if (!names.add(nameKey(food.name))) {
          skippedDuplicate++;
          continue;
        }
        await add(
          date: to,
          mealType: MealType.values.byName(entry.mealType),
          food: food,
          grams: entry.grams,
        );
        copied++;
      }
    });
    return CopyDayResult(
      copied: copied,
      skippedMissingFood: skipped,
      skippedDuplicate: skippedDuplicate,
      skippedTemporary: skippedTemporary,
    );
  }

  Future<MacroIntake> intakeForDay(DateTime day) async {
    final entries = await forDay(day);
    return entries.fold<MacroIntake>(
      const MacroIntake(),
      (sum, e) =>
          sum +
          MacroIntake(
            calories: e.calories,
            proteinG: e.proteinG,
            carbG: e.carbG,
            fatG: e.fatG,
            alcoholG: e.alcoholG,
            fiberG: e.fiberG,
            sodiumMg: e.sodiumMg,
            sugarG: e.sugarG,
            saturatedFatG: e.saturatedFatG,
            calciumMg: e.calciumMg,
          ),
    );
  }

  /// Sum of logged calories per local calendar day in [[start], [end]] (inclusive).
  Future<Map<DateTime, double>> calorieTotalsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final s = _dayStart(start);
    final e = _dayEnd(end);
    final rows = await (_db.select(
      _db.mealEntries,
    )..where((t) => t.date.isBetweenValues(s, e))).get();
    final map = <DateTime, double>{};
    for (final r in rows) {
      final key = _dayStart(r.date);
      map[key] = (map[key] ?? 0) + r.calories;
    }
    return map;
  }

  /// Per-day meal-type set + calorie sum for every day with ≥1 entry.
  /// When [since] is set, only days on/after that local calendar day.
  Future<Map<DateTime, ({Set<String> mealTypes, double calories})>>
  mealDaySummaries({DateTime? since}) async {
    final query = _db.select(_db.mealEntries);
    if (since != null) {
      final s = _dayStart(since);
      query.where((t) => t.date.isBiggerOrEqualValue(s));
    }
    final rows = await query.get();
    final map = <DateTime, ({Set<String> mealTypes, double calories})>{};
    for (final r in rows) {
      final key = _dayStart(r.date);
      final prev = map[key];
      if (prev == null) {
        map[key] = (mealTypes: {r.mealType}, calories: r.calories);
      } else {
        prev.mealTypes.add(r.mealType);
        map[key] = (
          mealTypes: prev.mealTypes,
          calories: prev.calories + r.calories,
        );
      }
    }
    return map;
  }

  Future<void> clearAll() => _db.delete(_db.mealEntries).go();

  /// Days that have at least one meal entry, newest first.
  Future<List<MealHistoryDay>> allMealHistory() async {
    final rows = await _db.select(_db.mealEntries).get();
    return _activeMealHistory(rows);
  }

  /// [limitDays] local calendar days ending today, newest first.
  /// Days with no meals are empty placeholders.
  Future<List<MealHistoryDay>> recentMealCalendarHistory({
    int limitDays = 14,
  }) async {
    final rows = await _db.select(_db.mealEntries).get();
    return _calendarMealHistory(rows, limitDays);
  }

  Stream<List<MealHistoryDay>> watchAllMealHistory() {
    return _db.select(_db.mealEntries).watch().map(_activeMealHistory);
  }

  Stream<List<MealHistoryDay>> watchRecentMealCalendarHistory({
    int limitDays = 14,
  }) {
    return _db
        .select(_db.mealEntries)
        .watch()
        .map((rows) => _calendarMealHistory(rows, limitDays));
  }

  List<MealHistoryDay> _activeMealHistory(List<MealEntry> rows) {
    final byDay = <DateTime, _MealHistoryAgg>{};
    for (final row in rows) {
      final day = _dayStart(row.date);
      final agg = byDay.putIfAbsent(day, _MealHistoryAgg.new);
      agg.calories += row.calories;
      agg.foodIds.add(row.foodId);
      final type = MealType.tryParse(row.mealType);
      if (type != null) agg.mealTypes.add(type);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final day in days)
        MealHistoryDay(
          date: day,
          calories: byDay[day]!.calories,
          mealTypes: [
            for (final type in MealType.values)
              if (byDay[day]!.mealTypes.contains(type)) type,
          ],
          foodIds: Set.unmodifiable(byDay[day]!.foodIds),
        ),
    ];
  }

  List<MealHistoryDay> _calendarMealHistory(
    List<MealEntry> rows,
    int limitDays,
  ) {
    final byDate = {for (final day in _activeMealHistory(rows)) day.date: day};
    final today = CalendarDay.todayLocal();
    return [
      for (var i = 0; i < limitDays; i++)
        byDate[CalendarDay.addDays(today, -i)] ??
            MealHistoryDay(date: CalendarDay.addDays(today, -i)),
    ];
  }
}
