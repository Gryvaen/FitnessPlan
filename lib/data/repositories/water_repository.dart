import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/calendar_day.dart';
import '../db.dart';

const kDefaultWaterGoalMl = 2000;
const _waterGoalKey = 'water_goal_ml';

class WaterRepository {
  WaterRepository(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;

  DateTime _dayStart(DateTime d) => CalendarDay.dayOnly(d);

  int getGoalMl() => _prefs.getInt(_waterGoalKey) ?? kDefaultWaterGoalMl;

  /// Null when the user has not set a custom goal (falls back to default).
  int? getGoalMlOrNull() {
    if (!_prefs.containsKey(_waterGoalKey)) return null;
    return _prefs.getInt(_waterGoalKey);
  }

  Future<void> setGoalMl(int ml) async {
    final clamped = ml.clamp(500, 5000);
    await _prefs.setInt(_waterGoalKey, clamped);
  }

  Future<void> clearGoalMl() async {
    await _prefs.remove(_waterGoalKey);
  }

  Future<int> mlForDay(DateTime day) async {
    final key = _dayStart(day);
    final row = await (_db.select(
      _db.waterLogs,
    )..where((t) => t.date.equals(key))).getSingleOrNull();
    return row?.ml ?? 0;
  }

  Stream<int> watchMlForDay(DateTime day) {
    final key = _dayStart(day);
    return (_db.select(_db.waterLogs)..where((t) => t.date.equals(key)))
        .watch()
        .map((rows) => rows.isEmpty ? 0 : rows.first.ml);
  }

  /// Cup taps and beverage entries are independent sources, summed only on read.
  Selectable<QueryRow> _totalForDay(DateTime day) {
    final start = _dayStart(day);
    final end = DateTime(start.year, start.month, start.day + 1);
    return _db.customSelect(
      'SELECT COALESCE((SELECT SUM(ml) FROM water_logs WHERE date = ?), 0) '
      '+ COALESCE((SELECT SUM(water_ml) FROM meal_entries WHERE date >= ? AND date < ?), 0) AS total',
      variables: [
        Variable.withDateTime(start),
        Variable.withDateTime(start),
        Variable.withDateTime(end),
      ],
      readsFrom: {_db.waterLogs, _db.mealEntries},
    );
  }

  Future<int> totalMlForDay(DateTime day) async =>
      (await _totalForDay(day).getSingle()).read<double>('total').round();

  Stream<int> watchTotalMlForDay(DateTime day) => _totalForDay(
    day,
  ).watchSingle().map((row) => row.read<double>('total').round());

  Future<void> setMlForDay(DateTime day, int ml) async {
    CalendarDay.ensureEditableDay(day);
    final key = _dayStart(day);
    final value = ml < 0 ? 0 : ml;
    final existing = await (_db.select(
      _db.waterLogs,
    )..where((t) => t.date.equals(key))).getSingleOrNull();
    if (existing == null) {
      await _db
          .into(_db.waterLogs)
          .insert(WaterLogsCompanion.insert(date: key, ml: value));
    } else {
      await (_db.update(_db.waterLogs)..where((t) => t.id.equals(existing.id)))
          .write(WaterLogsCompanion(ml: Value(value)));
    }
  }

  /// Read-modify-write in one transaction: quick repeated taps queue up
  /// instead of each adding to the same stale total (or racing to insert the
  /// day's first row into the unique date).
  Future<int> addMl(DateTime day, int delta) async {
    CalendarDay.ensureEditableDay(day);
    return _db.transaction(() async {
      final current = await mlForDay(day);
      final next = (current + delta).clamp(0, 20000);
      await setMlForDay(day, next);
      return next;
    });
  }

  Future<void> clearAll() => _db.delete(_db.waterLogs).go();
}
