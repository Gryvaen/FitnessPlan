/// 减脂宠物「卡卡」的成长：把累计喂下的 kcal 换算成时期、等级与进度。
///
/// 换算：每喂 7,700 kcal（步数 + 饮食来源）≈ 1 kg。时期门槛按累计等效 kg：
/// 团子 0–3 kg → 奶狐 3–10 → 野崽 10–20 → 疾风 20–40 → 火尾 40+。前四个
/// 时期各 9 级，按时期内的 kg 线性均分；火尾是满级 Lv.37。累计不到
/// [kPetHatchKcal] 时还是一颗蛋。纯逻辑，不依赖 Flutter。
library;

const double kCheatMealPenaltyKcal = -1000;
const double kKcalPerKg = 7700;

/// 每个时期的等级数。
const int kPetLevelsPerStage = 9;

/// 累计这么多 kcal 后蛋孵化（约两三天的缺口）。
const double kPetHatchKcal = 1000;

/// 满级。
const int kPetMaxLevel = 37;

enum PetStage {
  egg(floorKg: 0, ceilKg: kPetHatchKcal / kKcalPerKg),
  baby(floorKg: 0, ceilKg: 3),
  child(floorKg: 3, ceilKg: 10),
  teen(floorKg: 10, ceilKg: 20),
  youth(floorKg: 20, ceilKg: 40),
  adult(floorKg: 40, ceilKg: double.infinity);

  const PetStage({required this.floorKg, required this.ceilKg});

  /// 进入该时期所需的累计 kg。
  final double floorKg;

  /// 升到下一时期所需的累计 kg；火尾为 [double.infinity]。
  final double ceilKg;

  /// 资源目录名（`assets/pet/<folder>/`）。
  String get folder => name;

  bool get isMax => this == adult;

  bool get isEgg => this == egg;

  PetStage? get next => isMax ? null : PetStage.values[index + 1];

  /// 有 9 个等级的时期（团子到疾风）。
  bool get hasLevels => !isEgg && !isMax;

  /// 时期内每一级对应的 kg；蛋和火尾为 null。
  double? get perLevelKg =>
      hasLevels ? (ceilKg - floorKg) / kPetLevelsPerStage : null;

  /// 时期内每一级对应的 kcal；蛋和火尾为 null。
  double? get perLevelKcal {
    final kg = perLevelKg;
    return kg == null ? null : kg * kKcalPerKg;
  }

  /// 时期内第 [stageLevel] 级（1–9）对应的全局等级 1–37。
  int globalLevel(int stageLevel) => switch (this) {
    egg => 0,
    adult => kPetMaxLevel,
    _ => (index - 1) * kPetLevelsPerStage + stageLevel.clamp(1, 9),
  };

  /// 时期内第 [stageLevel] 级的起始 kg。
  double levelFloorKg(int stageLevel) {
    final per = perLevelKg;
    if (per == null) return floorKg;
    return floorKg + (stageLevel.clamp(1, 9) - 1) * per;
  }

  /// 已孵化的时期（团子到火尾）。
  static const hatched = [baby, child, teen, youth, adult];
}

/// 某一时刻卡卡的成长状态（由累计 kg 换算而来）。
class PetGrowth {
  const PetGrowth({
    required this.kgLost,
    required this.stage,
    required this.stageLevel,
    required this.levelProgress,
    required this.kcalToNextLevel,
    required this.kcalToNextStage,
  });

  /// 调试 / 预览：直接按时期与时期内等级构造。蛋的 [stageLevel] 是
  /// 孵化进度的九分之几。
  factory PetGrowth.preview(PetStage stage, int stageLevel) {
    if (stage == PetStage.egg) {
      final p = (stageLevel / kPetLevelsPerStage).clamp(0.0, 1.0);
      return computePetGrowth(p * stage.ceilKg * 0.999);
    }
    if (stage == PetStage.adult) return computePetGrowth(stage.floorKg);
    // 团子 Lv.1 从孵化那一刻开始，不是从 0 kg。
    final floor = stage.levelFloorKg(stageLevel);
    return computePetGrowth(
      (floor < PetStage.egg.ceilKg ? PetStage.egg.ceilKg : floor) + 1e-6,
    );
  }

  /// 累计 kg，已 clamp 到 >= 0。
  final double kgLost;

  final PetStage stage;

  /// 时期内等级 1–9（蛋为 0，火尾为 9）。
  final int stageLevel;

  /// 当前级内的进度 0–1；蛋为孵化进度，火尾恒为 1。
  final double levelProgress;

  /// 到下一级还差多少 kcal（蛋：到孵化）；满级为 null。
  final double? kcalToNextLevel;

  /// 到下一时期还差多少 kcal（蛋：到孵化）；满级为 null。
  final double? kcalToNextStage;

  /// 全局等级：蛋 0，团子 1–9 … 疾风 28–36，火尾 37。
  int get level => stage.globalLevel(stageLevel);

  bool get isEgg => stage.isEgg;

  bool get isMax => stage.isMax;

  /// 蛋的孵化进度 0–1；孵化后恒为 1。
  double get hatchProgress => isEgg ? levelProgress : 1;

  /// 时期内第 9 级（预告下一形态）。
  bool get isStageComplete =>
      stage.hasLevels && stageLevel >= kPetLevelsPerStage;

  @override
  bool operator ==(Object other) =>
      other is PetGrowth &&
      other.stage == stage &&
      other.stageLevel == stageLevel &&
      other.kgLost == kgLost;

  @override
  int get hashCode => Object.hash(stage, stageLevel, kgLost);

  @override
  String toString() => 'PetGrowth($stage Lv.$stageLevel, $kgLost kg)';
}

/// 由累计 kg（允许为负——尚未产生净结余时按 0 处理）换算成长状态。
PetGrowth computePetGrowth(double rawKgLost) {
  final kgLost = rawKgLost < 0 ? 0.0 : rawKgLost;
  final totalKcal = kgLost * kKcalPerKg;

  // kg ↔ kcal 往返有浮点误差：恰好攒够也算孵化。
  if (totalKcal < kPetHatchKcal - 1e-6) {
    final left = kPetHatchKcal - totalKcal;
    return PetGrowth(
      kgLost: kgLost,
      stage: PetStage.egg,
      stageLevel: 0,
      levelProgress: (totalKcal / kPetHatchKcal).clamp(0.0, 1.0),
      kcalToNextLevel: left,
      kcalToNextStage: left,
    );
  }

  var stage = PetStage.baby;
  for (final s in PetStage.hatched) {
    if (kgLost >= s.floorKg) stage = s;
  }

  if (stage.isMax) {
    return PetGrowth(
      kgLost: kgLost,
      stage: stage,
      stageLevel: kPetLevelsPerStage,
      levelProgress: 1,
      kcalToNextLevel: null,
      kcalToNextStage: null,
    );
  }

  final perLevelKg = stage.perLevelKg!;
  final level = ((kgLost - stage.floorKg) / perLevelKg).floor() + 1;
  final stageLevel = level.clamp(1, kPetLevelsPerStage);
  final levelStartKg = stage.levelFloorKg(stageLevel);
  final levelProgress = ((kgLost - levelStartKg) / perLevelKg).clamp(0.0, 1.0);
  final toStage = (stage.ceilKg - kgLost) * kKcalPerKg;

  return PetGrowth(
    kgLost: kgLost,
    stage: stage,
    stageLevel: stageLevel,
    levelProgress: levelProgress,
    kcalToNextLevel: perLevelKg * (1 - levelProgress) * kKcalPerKg,
    kcalToNextStage: toStage < 0 ? 0 : toStage,
  );
}

/// 从体重日志换算累计减重（kg）。
///
/// [since] 为新热量标准 / 目标生效日时，只从该日起算：基准体重取生效日
/// 当天或之前最近一条，当前体重取最新一条；生效日前的减重不计入。
/// [since] 为 null 时沿用全历史（最早一条 − 最新一条）。
double petKgLostFromLogs({
  required List<({DateTime date, double weightKg})> logs,
  DateTime? since,
}) {
  if (logs.length < 2) return 0;

  if (since == null) {
    final lost = logs.first.weightKg - logs.last.weightKg;
    return lost < 0 ? 0.0 : lost;
  }

  DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
  final sinceDay = day(since);
  ({DateTime date, double weightKg})? baseline;
  for (final log in logs) {
    if (!day(log.date).isAfter(sinceDay)) baseline = log;
  }
  if (baseline == null) {
    for (final log in logs) {
      if (!day(log.date).isBefore(sinceDay)) {
        baseline = log;
        break;
      }
    }
  }
  if (baseline == null) return 0;

  final current = logs.last;
  if (!day(current.date).isAfter(day(baseline.date))) return 0;

  final lost = baseline.weightKg - current.weightKg;
  return lost < 0 ? 0.0 : lost;
}

/// 步数换算 kcal：每步 0.04 kcal。
double stepsToKcal(int steps) => steps * 0.04;
