import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/calendar_day.dart';
import '../../domain/pet_ledger.dart';
import '../../domain/maintain_balance.dart';

class PetLedgerRepository {
  PetLedgerRepository(this._prefs);

  static const _key = 'cut_cultivation_state';

  final SharedPreferences _prefs;

  PetLedgerState load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const PetLedgerState();
    try {
      return PetLedgerState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PetLedgerState();
    }
  }

  Future<void> save(PetLedgerState state) async {
    await _prefs.setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> clear() async {
    await _prefs.remove(_key);
  }

  /// Bank open-segment kcal into [frozenKcal] and close that segment on [endDay].
  Future<PetLedgerState> freezeOpenSegment({
    required double openSegmentKcal,
    required DateTime endDay,
  }) async {
    final current = load();
    final open = current.openSegment;
    if (open == null) return current;

    // A stretch that hadn't started by [endDay] (e.g. a booked switch dated
    // before a same-day re-entry into cut) never ran: drop it rather than
    // store one that ends before it begins.
    final end = CalendarDay.dayOnly(endDay);
    final closed = [
      for (final s in current.segments)
        if (!s.isOpen)
          s
        else if (!end.isBefore(CalendarDay.dayOnly(s.start)))
          s.closeOn(end),
    ];
    final next = current.copyWith(
      frozenKcal: current.frozenKcal + openSegmentKcal,
      segments: closed,
    );
    await save(next);
    return next;
  }

  /// Start a new open cut stretch. If the previous stretch ended today,
  /// the new one begins tomorrow to avoid double-counting.
  Future<PetLedgerState> openSegment({DateTime? preferredStart}) async {
    final current = load();
    if (current.openSegment != null) return current;

    final start = _nextSegmentStart(current.segments, preferredStart);
    final next = current.copyWith(
      segments: [
        ...current.segments,
        PetFeedSegment(start: start),
      ],
    );
    await save(next);
    return next;
  }

  /// Ensure an open segment exists for a user already on cut (migration / first run).
  Future<PetLedgerState> ensureOpenSegment({DateTime? preferredStart}) async {
    final current = load();
    if (current.openSegment != null) return current;
    return openSegment(preferredStart: preferredStart);
  }
}

/// New stretch start: [preferredStart] (default today), pushed past the last
/// closed stretch so two stretches never share a day.
DateTime _nextSegmentStart(
  List<PetFeedSegment> segments,
  DateTime? preferredStart,
) {
  final today = CalendarDay.todayLocal();
  final lastEnd = segments.isEmpty ? null : segments.last.end;
  var start = CalendarDay.dayOnly(preferredStart ?? today);
  if (lastEnd != null && !start.isAfter(CalendarDay.dayOnly(lastEnd))) {
    start = CalendarDay.addDays(lastEnd, 1);
  }
  return start;
}

/// 维持玩法账本：冻结的平衡日 + 维持时段。与 [PetLedgerRepository] 对称。
class MaintainLedgerRepository {
  MaintainLedgerRepository(this._prefs);

  static const _key = 'maintain_cultivation_state';

  final SharedPreferences _prefs;

  MaintainLedgerState load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const MaintainLedgerState();
    try {
      return MaintainLedgerState.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const MaintainLedgerState();
    }
  }

  Future<void> save(MaintainLedgerState state) async {
    await _prefs.setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> clear() async {
    await _prefs.remove(_key);
  }

  /// Bank the open stretch's balanced days and close it on [endDay].
  Future<MaintainLedgerState> freezeOpenSegment({
    required int openBalancedDays,
    required DateTime endDay,
  }) async {
    final current = load();
    if (current.openSegment == null) return current;
    final next = current.copyWith(
      frozenBalancedDays: current.frozenBalancedDays + openBalancedDays,
      segments: [
        for (final s in current.segments)
          if (s.isOpen) s.closeOn(endDay) else s,
      ],
    );
    await save(next);
    return next;
  }

  Future<MaintainLedgerState> openSegment({DateTime? preferredStart}) async {
    final current = load();
    if (current.openSegment != null) return current;
    final next = current.copyWith(
      segments: [
        ...current.segments,
        PetFeedSegment(
          start: _nextSegmentStart(current.segments, preferredStart),
        ),
      ],
    );
    await save(next);
    return next;
  }
}
