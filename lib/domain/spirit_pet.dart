/// 减脂宠物「卡卡」：把境界进度换算成宠物的成长阶段、等级、心情、
/// 逐层叠加特效与随机动作。纯逻辑，不依赖 Flutter。
///
/// 成长仍然沿用境界体系（见 cultivation.dart）：五个大境界 = 五个成长阶段，
/// 每阶段 9 层 = 9 级；化神期 = 成年满级 Lv.37。累计道行不足
/// [kPetHatchKcal] 时还是一颗蛋。
library;

import 'dart:math' as math;

import 'cultivation.dart';

/// 累计这么多 kcal 后蛋孵化（约两三天的缺口）。
const double kPetHatchKcal = 1000;

/// 满级。
const int kPetMaxLevel = 37;

enum PetStage {
  egg,
  baby,
  child,
  teen,
  youth,
  adult;

  /// 资源目录名（`assets/cultivation/pet/<folder>/`）。
  String get folder => name;

  PetStage? get next => this == adult ? null : PetStage.values[index + 1];
}

PetStage petStageForRealm(CultivationRealm realm) => switch (realm) {
  CultivationRealm.qiRefining => PetStage.baby,
  CultivationRealm.foundation => PetStage.child,
  CultivationRealm.coreFormation => PetStage.teen,
  CultivationRealm.nascentSoul => PetStage.youth,
  CultivationRealm.divineTransformation => PetStage.adult,
};

/// 某一时刻卡卡的成长状态。
class PetGrowth {
  const PetGrowth({
    required this.stage,
    required this.level,
    required this.stageLevel,
    required this.hatchProgress,
  });

  factory PetGrowth.fromProgress(CultivationProgress progress) {
    final totalKcal = progress.kgLost * kKcalPerKg;
    if (progress.realm == CultivationRealm.qiRefining &&
        // kg ↔ kcal 往返有浮点误差：恰好攒够也算孵化。
        totalKcal < kPetHatchKcal - 1e-6) {
      return PetGrowth(
        stage: PetStage.egg,
        level: 0,
        stageLevel: 0,
        hatchProgress: (totalKcal / kPetHatchKcal).clamp(0.0, 1.0),
      );
    }
    final stage = petStageForRealm(progress.realm);
    if (stage == PetStage.adult) {
      return const PetGrowth(
        stage: PetStage.adult,
        level: kPetMaxLevel,
        stageLevel: kCultivationLayers,
        hatchProgress: 1,
      );
    }
    return PetGrowth(
      stage: stage,
      level: (stage.index - 1) * kCultivationLayers + progress.layer,
      stageLevel: progress.layer,
      hatchProgress: 1,
    );
  }

  /// 调试 / 预览：直接按阶段与阶段内等级构造。
  factory PetGrowth.preview(PetStage stage, int stageLevel) {
    if (stage == PetStage.egg) {
      return PetGrowth(
        stage: stage,
        level: 0,
        stageLevel: 0,
        hatchProgress: (stageLevel / kCultivationLayers).clamp(0.0, 1.0),
      );
    }
    if (stage == PetStage.adult) {
      return const PetGrowth(
        stage: PetStage.adult,
        level: kPetMaxLevel,
        stageLevel: kCultivationLayers,
        hatchProgress: 1,
      );
    }
    final l = stageLevel.clamp(1, kCultivationLayers);
    return PetGrowth(
      stage: stage,
      level: (stage.index - 1) * kCultivationLayers + l,
      stageLevel: l,
      hatchProgress: 1,
    );
  }

  final PetStage stage;

  /// 全局等级：蛋 0，幼崽 1–9 … 青年 28–36，成年 37。
  final int level;

  /// 阶段内等级 1–9（蛋为 0，成年为 9）。
  final int stageLevel;

  /// 蛋的孵化进度 0–1；孵化后恒为 1。
  final double hatchProgress;

  bool get isEgg => stage == PetStage.egg;

  /// 阶段内圆满（Lv.9 预告下一形态）；成年本身就是满级。
  bool get isStageComplete =>
      stage != PetStage.egg &&
      stage != PetStage.adult &&
      stageLevel >= kCultivationLayers;

  @override
  bool operator ==(Object other) =>
      other is PetGrowth &&
      other.stage == stage &&
      other.level == level &&
      other.hatchProgress == hatchProgress;

  @override
  int get hashCode => Object.hash(stage, level, hatchProgress);
}

// ── 心情 ──────────────────────────────────────────────────────────────────

enum PetMood { happy, normal, low, sleepy }

/// 今日心情：放纵或今日为负 → 蔫；今天还没有任何贡献，或深夜 → 睡；
/// 缺口达到 [happyKcal] → 开心；其余平常。
PetMood petMoodFor({
  required double todayKcal,
  required bool cheatToday,
  required int hour,
  double happyKcal = 300,
}) {
  if (cheatToday || todayKcal < 0) return PetMood.low;
  if (hour >= 23 || hour < 6) return PetMood.sleepy;
  if (todayKcal == 0) return PetMood.sleepy;
  if (todayKcal >= happyKcal) return PetMood.happy;
  return PetMood.normal;
}

// ── 逐层叠加特效 ──────────────────────────────────────────────────────────

/// 特效的渲染类型（每种对应一个通用渲染器）。
enum PetFxKind {
  particles,
  ground,
  bodyOverlay,
  aura,
  tint,
  afterimage,
  ghost,
  eyeGlint,
}

/// 一层特效：达到 [minLevel]（阶段内等级）后出现并一直保留。
class PetEffect {
  const PetEffect(this.minLevel, this.id, this.kind);

  final int minLevel;

  /// 渲染器据此决定具体画法，例如 `fireflies`、`nest`。
  final String id;
  final PetFxKind kind;

  @override
  String toString() => 'PetEffect($minLevel, $id)';
}

/// 各阶段的 9 层特效（与 design/goal/Cut/pet/pet_design.md 第四节一致）。
/// 同一 [PetEffect.id] 在更高等级再次出现表示「增强」（例如萤火 2 → 5 只），
/// 渲染器按 [petEffectTier] 取强度。
const Map<PetStage, List<PetEffect>> kPetLevelEffects = {
  PetStage.baby: [
    PetEffect(1, 'spark', PetFxKind.tint),
    PetEffect(2, 'fireflies', PetFxKind.particles),
    PetEffect(3, 'fireflies', PetFxKind.particles),
    PetEffect(4, 'nest', PetFxKind.ground),
    PetEffect(5, 'glowBubbles', PetFxKind.particles),
    PetEffect(6, 'bodyStars', PetFxKind.bodyOverlay),
    PetEffect(7, 'fireflyRing', PetFxKind.particles),
    PetEffect(8, 'warmGlow', PetFxKind.aura),
    PetEffect(9, 'ghost', PetFxKind.ghost),
  ],
  PetStage.child: [
    PetEffect(1, 'candle', PetFxKind.tint),
    PetEffect(2, 'fluff', PetFxKind.particles),
    PetEffect(3, 'fluff', PetFxKind.particles),
    PetEffect(4, 'grass', PetFxKind.ground),
    PetEffect(5, 'earBlush', PetFxKind.tint),
    PetEffect(6, 'fireSeeds', PetFxKind.particles),
    PetEffect(7, 'fluffWreath', PetFxKind.particles),
    PetEffect(8, 'flowers', PetFxKind.ground),
    PetEffect(9, 'ghost', PetFxKind.ghost),
  ],
  PetStage.teen: [
    PetEffect(1, 'twinFlame', PetFxKind.tint),
    PetEffect(2, 'furSparks', PetFxKind.particles),
    PetEffect(3, 'windLines', PetFxKind.particles),
    PetEffect(4, 'clawMarks', PetFxKind.ground),
    PetEffect(5, 'earInk', PetFxKind.tint),
    PetEffect(6, 'afterimage', PetFxKind.afterimage),
    PetEffect(7, 'whirlwind', PetFxKind.aura),
    PetEffect(8, 'afterimage', PetFxKind.afterimage),
    PetEffect(9, 'ghost', PetFxKind.ghost),
  ],
  PetStage.youth: [
    PetEffect(1, 'comet', PetFxKind.tint),
    PetEffect(2, 'groundCloud', PetFxKind.ground),
    PetEffect(3, 'cloudBand', PetFxKind.particles),
    PetEffect(4, 'silverSparks', PetFxKind.particles),
    PetEffect(5, 'chestCloud', PetFxKind.bodyOverlay),
    PetEffect(6, 'orbitCloud', PetFxKind.aura),
    PetEffect(7, 'stars', PetFxKind.particles),
    PetEffect(8, 'eyeGlint', PetFxKind.eyeGlint),
    PetEffect(9, 'ghost', PetFxKind.ghost),
  ],
  PetStage.adult: [
    PetEffect(1, 'goldFlame', PetFxKind.tint),
    PetEffect(1, 'halo', PetFxKind.aura),
    PetEffect(1, 'goldFeathers', PetFxKind.particles),
    PetEffect(1, 'inkPool', PetFxKind.ground),
    PetEffect(1, 'ruffGold', PetFxKind.bodyOverlay),
    PetEffect(1, 'goldSweep', PetFxKind.aura),
  ],
};

/// 阶段内等级 [stageLevel] 时生效的全部特效（累计叠加，同 id 只保留一条）。
List<PetEffect> petEffectsFor(PetStage stage, int stageLevel) {
  final seen = <String>{};
  final out = <PetEffect>[];
  for (final e in kPetLevelEffects[stage] ?? const <PetEffect>[]) {
    if (e.minLevel <= stageLevel && seen.add(e.id)) out.add(e);
  }
  return out;
}

/// 同一 id 已解锁到第几档（1 起）；未解锁为 0。例如幼崽 Lv.3 的萤火是第 2 档。
int petEffectTier(PetStage stage, int stageLevel, String id) {
  var tier = 0;
  for (final e in kPetLevelEffects[stage] ?? const <PetEffect>[]) {
    if (e.id == id && e.minLevel <= stageLevel) tier++;
  }
  return tier;
}

/// 刚好在 [stageLevel] 这一级新解锁 / 增强的特效（升级提示用）。
List<PetEffect> petEffectsUnlockedAt(PetStage stage, int stageLevel) => [
  for (final e in kPetLevelEffects[stage] ?? const <PetEffect>[])
    if (e.minLevel == stageLevel) e,
];

// ── 随机动作 ──────────────────────────────────────────────────────────────

enum PetAction {
  /// 蛋自己晃。
  wobble,
  bounce,
  tilt,
  tailWag,
  stretch,
  chaseTail,
  pounce,
  trot,
  burp,
  mope,
  yawn,
  sleep,

  /// 每日首次进入：接住热量光点。
  eat,
}

class _ActionRule {
  const _ActionRule(this.action, this.weight, this.stages, this.moods);

  final PetAction action;
  final int weight;
  final Set<PetStage> stages;
  final Set<PetMood> moods;
}

const _hatched = {
  PetStage.baby,
  PetStage.child,
  PetStage.teen,
  PetStage.youth,
  PetStage.adult,
};
const _fromTeen = {PetStage.teen, PetStage.youth, PetStage.adult};
const _awake = {PetMood.happy, PetMood.normal};

const _rules = [
  _ActionRule(PetAction.bounce, 3, _hatched, _awake),
  _ActionRule(PetAction.tilt, 3, _hatched, {PetMood.normal, PetMood.happy}),
  _ActionRule(PetAction.tailWag, 3, _hatched, {PetMood.happy}),
  _ActionRule(PetAction.stretch, 2, _fromTeen, {PetMood.normal}),
  _ActionRule(PetAction.chaseTail, 2, _fromTeen, {PetMood.happy}),
  _ActionRule(PetAction.pounce, 3, {PetStage.teen}, _awake),
  _ActionRule(PetAction.trot, 3, {PetStage.youth}, _awake),
  _ActionRule(PetAction.burp, 4, _hatched, {PetMood.low}),
  _ActionRule(PetAction.mope, 3, _hatched, {PetMood.low}),
  _ActionRule(PetAction.yawn, 3, _hatched, {PetMood.sleepy, PetMood.normal}),
  _ActionRule(PetAction.sleep, 4, _hatched, {PetMood.sleepy}),
];

/// 进入页面时抽一个动作。蛋只会晃；不会连续两次抽到同一个动作（只剩一种
/// 可选时除外）；[cheatToday] 时优先打嗝。
PetAction pickPetAction({
  required math.Random random,
  required PetStage stage,
  required PetMood mood,
  PetAction? last,
}) {
  if (stage == PetStage.egg) return PetAction.wobble;
  final pool = [
    for (final r in _rules)
      if (r.stages.contains(stage) && r.moods.contains(mood)) r,
  ];
  if (pool.isEmpty) return PetAction.bounce;
  final fresh = pool.where((r) => r.action != last).toList();
  final candidates = fresh.isEmpty ? pool : fresh;
  final total = candidates.fold<int>(0, (s, r) => s + r.weight);
  var pick = random.nextInt(total);
  for (final r in candidates) {
    pick -= r.weight;
    if (pick < 0) return r.action;
  }
  return candidates.last.action;
}

/// 进入宠物主页时播放的动作：当天第一次进来、且今天已经攒到了热量
/// （[todayKcal] > 0）就先「进食」；否则随机抽一个（不重复上一次）。
PetAction petEntryAction({
  required math.Random random,
  required PetGrowth growth,
  required PetMood mood,
  required double todayKcal,
  required bool fedToday,
  PetAction? last,
}) {
  if (!growth.isEgg && !fedToday && todayKcal > 0) return PetAction.eat;
  return pickPetAction(
    random: random,
    stage: growth.stage,
    mood: mood,
    last: last,
  );
}
