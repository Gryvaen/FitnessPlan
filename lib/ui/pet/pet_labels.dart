import 'package:flutter/material.dart';

import '../../domain/pet.dart';
import '../../l10n/app_localizations_ext.dart';

extension PetStageL10n on PetStage {
  String label(AppLocalizations l10n) => switch (this) {
    PetStage.egg => l10n.petStageEgg,
    PetStage.baby => l10n.petStageBaby,
    PetStage.child => l10n.petStageChild,
    PetStage.teen => l10n.petStageTeen,
    PetStage.youth => l10n.petStageYouth,
    PetStage.adult => l10n.petStageAdult,
  };

  /// 各时期的主题色：蛋壳暖褐 → 尾火朱砂一路加深 → 火尾金。
  Color get textColor => switch (this) {
    PetStage.egg => const Color(0xFF8A6F4E),
    PetStage.baby => const Color(0xFFC0662B),
    PetStage.child => const Color(0xFFB5532A),
    PetStage.teen => const Color(0xFFA8432A),
    PetStage.youth => const Color(0xFF8F3A2E),
    PetStage.adult => const Color(0xFFB8860B),
  };
}

/// 「团子 · Lv.3」；蛋只显示「蛋」，火尾是「火尾 · Lv.37」。
String petTitle(AppLocalizations l10n, PetGrowth growth) => growth.isEgg
    ? growth.stage.label(l10n)
    : l10n.petLevelBadge(growth.stage.label(l10n), '${growth.level}');
