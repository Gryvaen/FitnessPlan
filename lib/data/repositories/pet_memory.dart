import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/calendar_day.dart';
import '../../domain/pet.dart';

/// 用户对「下载动画包」的回答。
enum PetPackConsent { accepted, declined }

/// 卡卡记住的几件小事：今天喂过没有、上次播了哪个专属动作（避免连续
/// 重复）、用户同不同意下载动画包。
class PetMemory {
  PetMemory(this._prefs);

  static const fedKey = 'pet_last_fed_day';
  static const actionKey = 'pet_last_action';

  /// 上次进主页时卡卡的等级：再进来时等级更高就响一声「升级」。
  static const heardLevelKey = 'pet_heard_level';

  /// 只属于这台手机（动画包下在这台手机上），不进备份，见
  /// DataBackupRepository.isDeviceLocalPrefKey。
  static const packConsentKey = 'pet_pack_consent';

  final SharedPreferences _prefs;

  static String _day(DateTime d) {
    final day = CalendarDay.dayOnly(d);
    return '${day.year}-${day.month}-${day.day}';
  }

  bool fedOn(DateTime day) => _prefs.getString(fedKey) == _day(day);

  PetClip? get lastAct {
    final raw = _prefs.getString(actionKey);
    for (final c in PetClip.acts) {
      if (c.name == raw) return c;
    }
    return null;
  }

  /// 播完 [clip] 后记一笔：专属动作记成「上一次」，进食记成「今天喂过」。
  Future<void> remember(PetClip clip, DateTime day) async {
    if (PetClip.acts.contains(clip)) {
      await _prefs.setString(actionKey, clip.name);
    }
    if (clip == PetClip.eat) await _prefs.setString(fedKey, _day(day));
  }

  int? get heardLevel => _prefs.getInt(heardLevelKey);

  Future<void> setHeardLevel(int level) => _prefs.setInt(heardLevelKey, level);

  /// 还没问过时为 null。
  PetPackConsent? get packConsent {
    final raw = _prefs.getString(packConsentKey);
    for (final c in PetPackConsent.values) {
      if (c.name == raw) return c;
    }
    return null;
  }

  Future<void> setPackConsent(PetPackConsent consent) =>
      _prefs.setString(packConsentKey, consent.name);

  /// 清空数据时只清喂养相关的记忆；动画包的选择属于这台手机，保留。
  Future<void> clear() async {
    await _prefs.remove(fedKey);
    await _prefs.remove(actionKey);
    await _prefs.remove(heardLevelKey);
  }
}
