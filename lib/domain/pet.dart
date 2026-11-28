/// 减脂宠物「卡卡」：心情与动画片段的挑选规则。纯逻辑，不依赖 Flutter。
///
/// 成长（时期、等级）见 pet_growth.dart。每一级的动画是一组逐帧片段
/// （见 design/goal/Cut/pet/anim/animation_spec.md）：
/// - 待机在两个姿势之间来回走：P0 循环 [PetClip.idle]，[PetClip.idleGo]
///   走到 P1，[PetClip.idleBack] 回到 P0；
/// - 其余片段都从 P0 出发、回到 P0。
library;

import 'dart:math' as math;

export 'pet_growth.dart';

// ── 心情 ──────────────────────────────────────────────────────────────────

enum PetMood { happy, normal, low, sleepy }

/// 今日心情：放纵或今日为负 → 蔫；今天还没有任何贡献，或深夜 → 睡；
/// 结余达到 [happyKcal] → 开心；其余平常。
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

// ── 动画片段 ──────────────────────────────────────────────────────────────

enum PetClip {
  /// P0 待机循环。
  idle,

  /// P0 → P1。
  idleGo,

  /// P1 → P0。
  idleBack,

  /// 这一级专属的四个动作。
  act1,
  act2,
  act3,
  act4,

  /// 当天第一次进来、接住热量。
  eat,

  /// 被点了一下。
  poke,
  sleepy,
  low;

  /// 资源文件名（`idle_go.webp` …）。
  String get fileName =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

  /// 结束时停在 P1（只能接 [idleBack]）。
  bool get endsAtP1 => this == idleGo;

  static const acts = [act1, act2, act3, act4];
}

/// 进入宠物主页时先播的片段：当天第一次进来、且今天已经攒到了热量就
/// 「进食」；心情蔫 / 犯困播对应片段；否则随机一个专属动作（不重复上一次）。
/// 只在 [available] 里挑；一个都挑不出时返回 null（直接待机）。
PetClip? petEntryClip({
  required math.Random random,
  required Set<PetClip> available,
  required PetMood mood,
  required double todayKcal,
  required bool fedToday,
  PetClip? last,
}) {
  PetClip? ifHas(PetClip c) => available.contains(c) ? c : null;
  if (!fedToday && todayKcal > 0) {
    if (ifHas(PetClip.eat) case final c?) return c;
  }
  final mooded = switch (mood) {
    PetMood.low => ifHas(PetClip.low),
    PetMood.sleepy => ifHas(PetClip.sleepy),
    _ => null,
  };
  if (mooded != null) return mooded;
  return _pickAct(random, available, last);
}

PetClip? _pickAct(math.Random random, Set<PetClip> available, PetClip? last) {
  final acts = [
    for (final a in PetClip.acts)
      if (available.contains(a)) a,
  ];
  if (acts.isEmpty) return null;
  final fresh = acts.where((a) => a != last).toList();
  final pool = fresh.isEmpty ? acts : fresh;
  return pool[random.nextInt(pool.length)];
}

/// 待机的下一段。
///
/// - 停在 P1（上一段是 [PetClip.idleGo]）：只能接 [PetClip.idleBack]；
/// - 距上一次专属动作已经过了 [actDue]（8–15 秒，由调用方随机）：插播一个
///   专属动作，不重复上一次；
/// - 否则在「再循环一次 P0」和「去 P1」之间随机。
///
/// 只在 [available] 里挑；什么都没有时返回 null（显示静态图）。
PetClip? petNextIdle({
  required math.Random random,
  required Set<PetClip> available,
  required PetClip? current,
  required bool actDue,
  PetClip? lastAct,
}) {
  if (current?.endsAtP1 ?? false) {
    return available.contains(PetClip.idleBack) ? PetClip.idleBack : null;
  }
  if (actDue) {
    if (_pickAct(random, available, lastAct) case final a?) return a;
  }
  final canGo =
      available.contains(PetClip.idleGo) &&
      available.contains(PetClip.idleBack);
  final hasIdle = available.contains(PetClip.idle);
  if (canGo && hasIdle) {
    // 刚从 P1 回来就先在 P0 多待一会儿。
    final goChance = current == PetClip.idleBack ? 0.25 : 0.5;
    return random.nextDouble() < goChance ? PetClip.idleGo : PetClip.idle;
  }
  if (canGo) return PetClip.idleGo;
  if (hasIdle) return PetClip.idle;
  return null;
}
