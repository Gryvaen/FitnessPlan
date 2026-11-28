import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/maintain_balance.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations_ext.dart';

extension MindRealmL10n on MindRealm {
  String label(AppLocalizations l10n) => switch (this) {
    MindRealm.restless => l10n.mindRealmRestless,
    MindRealm.settled => l10n.mindRealmSettled,
    MindRealm.tranquil => l10n.mindRealmTranquil,
    MindRealm.stillWater => l10n.mindRealmStillWater,
    MindRealm.clarity => l10n.mindRealmClarity,
  };

  /// 心浮灰褐 → 心定湖青 → 心静靛蓝 → 心如止水深靛 → 道心通明金。
  Color get textColor => switch (this) {
    MindRealm.restless => const Color(0xFF7A6A55),
    MindRealm.settled => const Color(0xFF2E7D74),
    MindRealm.tranquil => const Color(0xFF2E6FA8),
    MindRealm.stillWater => const Color(0xFF4B5FB8),
    MindRealm.clarity => const Color(0xFFB8860B),
  };
}

/// 天秤左盘（亏空）与右盘（盈余）的配色：冷青 / 暖橙，不用红绿以免带
/// 「好坏」评判——维持期两边都只是偏离。
const kBalanceDeficitColor = Color(0xFF2E6FA8);
const kBalanceSurplusColor = Color(0xFFC0662B);

/// 三大目标体系（减脂/增肌/维持）的画轴选择页与「尚未开启」占位页共用的
/// 主题素材：每个目标一幅去底的画卷立绘（黑底抠图，画轴选择页用，见
/// [scrollAsset]）+ 一张场景图（本目标专属的「尚未开启」/
/// 「开发中」占位页背景）+ 一个强调色。减脂是宠物卡卡，维持是阴阳天秤 +
/// 心境，增肌的玩法尚未设计。
extension GoalTheme on FitnessGoal {
  /// 去掉厅堂背景、只留画卷本体（含流苏玉坠，四边不规则）的立绘，黑底。
  /// 画轴选择页直接铺在纯黑页面上，不做矩形裁切，让卷轴的真实轮廓露出来。
  String get scrollAsset => switch (this) {
    FitnessGoal.cut => 'assets/goals/goal_cut_scroll.png',
    FitnessGoal.bulk => 'assets/goals/goal_bulk_scroll.png',
    FitnessGoal.maintain => 'assets/goals/goal_maintain_scroll.png',
  };

  String get backgroundAsset => switch (this) {
    FitnessGoal.cut => 'assets/goals/goal_cut_background.jpg',
    FitnessGoal.bulk => 'assets/goals/goal_bulk_background.jpg',
    FitnessGoal.maintain => 'assets/goals/goal_maintain_background.jpg',
  };

  /// 减脂取画卷的松绿；增肌取器械房的冷灰蓝，维持取湖畔打坐的静谧青。
  Color get accentColor => switch (this) {
    FitnessGoal.cut => const Color(0xFF2F7A46),
    FitnessGoal.bulk => const Color(0xFF3A4A63),
    FitnessGoal.maintain => const Color(0xFF2E7D74),
  };
}

final _kcalFormat = NumberFormat.decimalPattern();

/// 四舍五入到整数并加千分位分隔符，例如 2,276。
String formatKcal(double kcal) => _kcalFormat.format(kcal.round());

/// 同 [formatKcal]，但正值显式加上「+」——今日贡献值可能为负（饮食超过
/// TDEE 的倒退），需要让正负一眼可辨。负值 / 0 本就带着自己的符号，不再处理。
String formatSignedKcal(double kcal) {
  final rounded = kcal.round();
  return rounded > 0
      ? '+${_kcalFormat.format(rounded)}'
      : _kcalFormat.format(rounded);
}

/// 保留一位小数，例如 6.8。
String formatKg(double kg) => kg.toStringAsFixed(1);

/// 同 [formatKg]，正值显式加「+」，例如 +0.3 / -0.2。
String formatSignedKg(double kg) {
  final text = kg.toStringAsFixed(1);
  if (text == '0.0' || text == '-0.0') return '0.0';
  return kg > 0 ? '+$text' : text;
}

/// 字节数 → 「35.2」（MB，保留一位小数；不足 0.1 MB 记 0.1）。
String formatMegabytes(int bytes) {
  final mb = bytes / 1e6;
  return (mb < 0.1 && bytes > 0 ? 0.1 : mb).toStringAsFixed(1);
}
