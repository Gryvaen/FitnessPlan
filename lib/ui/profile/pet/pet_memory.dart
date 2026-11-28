import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/calendar_day.dart';
import '../../../domain/spirit_pet.dart';

/// 卡卡记住的两件小事：今天喂过没有、上次播了哪个动作（避免连续重复）。
class PetMemory {
  PetMemory(this._prefs);

  static const _fedKey = 'pet_last_fed_day';
  static const _actionKey = 'pet_last_action';

  final SharedPreferences _prefs;

  static String _day(DateTime d) {
    final day = CalendarDay.dayOnly(d);
    return '${day.year}-${day.month}-${day.day}';
  }

  bool fedOn(DateTime day) => _prefs.getString(_fedKey) == _day(day);

  PetAction? get lastAction {
    final raw = _prefs.getString(_actionKey);
    if (raw == null) return null;
    for (final a in PetAction.values) {
      if (a.name == raw) return a;
    }
    return null;
  }

  Future<void> remember(PetAction action, DateTime day) async {
    await _prefs.setString(_actionKey, action.name);
    if (action == PetAction.eat) await _prefs.setString(_fedKey, _day(day));
  }
}
