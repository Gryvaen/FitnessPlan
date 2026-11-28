import 'dart:math' as math;

import '../../../domain/spirit_pet.dart';

/// 眼睛的画法：原画眼睛，或由代码在纸色补丁上画的闭眼 / 笑眼 / 圆点眼。
enum PetEyes { art, closed, happy, dot }

/// 某一帧所有部件的变换。长度单位是「画布高度」的比例，角度是弧度。
class PetPose {
  const PetPose({
    this.dx = 0,
    this.dy = 0,
    this.rotation = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.tail = 0,
    this.flame = 1,
    this.earL = 0,
    this.earR = 0,
    this.legFront = 0,
    this.legBack = 0,
    this.eyes = PetEyes.art,
    this.mouth = 0,
  });

  /// 整体位移（画布高度的比例；负 dy = 向上）。
  final double dx;
  final double dy;

  /// 整体绕脚底中点旋转。
  final double rotation;

  /// 整体挤压拉伸（绕脚底中点）。scaleX 为负表示转身。
  final double scaleX;
  final double scaleY;

  final double tail;

  /// 尾火缩放倍数（在等级大小之上）。
  final double flame;
  final double earL;
  final double earR;

  /// 前腿 / 后腿摆角：前左与后右同相，前右与后左反相（小跑步态）。
  final double legFront;
  final double legBack;
  final PetEyes eyes;

  /// 张嘴程度 0–1（进食、打哈欠）。
  final double mouth;

  PetPose copyWith({
    double? dx,
    double? dy,
    double? rotation,
    double? scaleX,
    double? scaleY,
    double? tail,
    double? flame,
    double? earL,
    double? earR,
    double? legFront,
    double? legBack,
    PetEyes? eyes,
    double? mouth,
  }) => PetPose(
    dx: dx ?? this.dx,
    dy: dy ?? this.dy,
    rotation: rotation ?? this.rotation,
    scaleX: scaleX ?? this.scaleX,
    scaleY: scaleY ?? this.scaleY,
    tail: tail ?? this.tail,
    flame: flame ?? this.flame,
    earL: earL ?? this.earL,
    earR: earR ?? this.earR,
    legFront: legFront ?? this.legFront,
    legBack: legBack ?? this.legBack,
    eyes: eyes ?? this.eyes,
    mouth: mouth ?? this.mouth,
  );
}

/// 每个动作的时长（秒）。
double petActionSeconds(PetAction a) => switch (a) {
  PetAction.wobble => 1.6,
  PetAction.bounce => 1.2,
  PetAction.tilt => 1.6,
  PetAction.tailWag => 1.6,
  PetAction.stretch => 1.8,
  PetAction.chaseTail => 1.6,
  PetAction.pounce => 1.6,
  PetAction.trot => 2.4,
  PetAction.burp => 1.6,
  PetAction.mope => 2.4,
  PetAction.yawn => 2.0,
  PetAction.sleep => 3.0,
  PetAction.eat => 2.6,
};

/// 平时的眼睛：幼崽原画是闭眼睡相，醒着时改画圆点眼；犯困时都闭眼。
PetEyes petRestingEyes(PetStage stage, PetMood mood) {
  if (stage == PetStage.baby) {
    return mood == PetMood.sleepy ? PetEyes.art : PetEyes.dot;
  }
  if (mood == PetMood.sleepy) return PetEyes.closed;
  return PetEyes.art;
}

/// 原画眼睛本来就是闭着的阶段不眨眼（幼崽睡相、成年眯眼笑）。
bool _canBlink(PetStage stage, PetEyes resting) =>
    resting == PetEyes.dot ||
    (resting == PetEyes.art && stage != PetStage.adult);

double _hop(double p) => math.sin(math.pi * p.clamp(0.0, 1.0));

/// 计算第 [t] 秒的姿态。[action] 播放中时 [actionP] 为 0–1 的进度；
/// [poke] 为点击回弹的位移（1 = 刚按下，0 = 已回弹）。
PetPose petPoseAt({
  required double t,
  required PetStage stage,
  required PetMood mood,
  PetAction? action,
  double actionP = 0,
  double poke = 0,
}) {
  final sleepy = mood == PetMood.sleepy;
  final low = mood == PetMood.low;
  final resting = petRestingEyes(stage, mood);

  // ── 待机：呼吸、尾巴轻摆、尾火跳动、偶尔抖耳、眨眼 ──
  final breathPeriod = sleepy ? 5.0 : 3.4;
  final breath = math.sin(2 * math.pi * t / breathPeriod);
  final breathAmp = sleepy ? 0.02 : 0.012;
  var pose = PetPose(
    scaleY: 1 + breathAmp * breath - (low ? 0.025 : 0),
    scaleX: 1 - breathAmp * 0.5 * breath,
    tail:
        (sleepy ? 0.03 : 0.06) * math.sin(2 * math.pi * t / 2.8) -
        (low ? 0.12 : 0),
    flame:
        1 +
        0.05 * math.sin(2 * math.pi * t * 1.7) +
        0.03 * math.sin(2 * math.pi * t * 3.1 + 1),
    eyes: resting,
  );
  final twitch = (t % 5.3) < 0.25 ? _hop((t % 5.3) / 0.25) : 0.0;
  pose = pose.copyWith(
    earL: -0.10 * twitch + (low ? 0.18 : 0),
    earR: 0.04 * twitch - (low ? 0.18 : 0),
  );
  if (_canBlink(stage, resting) && (t % 4.1) < 0.13) {
    pose = pose.copyWith(eyes: PetEyes.closed);
  }

  if (stage == PetStage.egg) {
    pose = pose.copyWith(scaleX: 1, scaleY: 1, eyes: PetEyes.art);
  }

  // ── 动作 ──
  if (action != null) {
    pose = _applyAction(pose, stage, action, actionP.clamp(0.0, 1.0));
  }

  // ── 点击：先压扁再回弹 ──
  if (poke != 0) {
    pose = pose.copyWith(
      scaleY: pose.scaleY * (1 - 0.14 * poke),
      scaleX: pose.scaleX * (1 + 0.09 * poke),
      eyes: poke > 0.15 && stage != PetStage.egg ? PetEyes.happy : pose.eyes,
    );
  }
  return pose;
}

PetPose _applyAction(PetPose pose, PetStage stage, PetAction a, double p) {
  final env = _hop(p); // 0 → 1 → 0
  final happyEyes = stage == PetStage.baby ? PetEyes.dot : PetEyes.happy;
  switch (a) {
    case PetAction.wobble:
      return pose.copyWith(
        rotation: 0.12 * math.sin(6 * math.pi * p) * (1 - p),
      );
    case PetAction.bounce:
      final phase = (p * 2) % 1;
      final hop = _hop(phase);
      final land = math.pow(1 - hop, 8).toDouble();
      return pose.copyWith(
        dy: -0.14 * hop,
        scaleY: pose.scaleY * (1 + 0.05 * hop - 0.10 * land * env),
        scaleX: pose.scaleX * (1 - 0.03 * hop + 0.07 * land * env),
        eyes: happyEyes,
      );
    case PetAction.tilt:
      return pose.copyWith(
        rotation: 0.13 * env,
        earL: pose.earL - 0.12 * env,
        earR: pose.earR - 0.12 * env,
      );
    case PetAction.tailWag:
      return pose.copyWith(
        tail: pose.tail + 0.32 * math.sin(6 * math.pi * p) * env,
        flame: pose.flame * (1 + 0.15 * env),
        eyes: happyEyes,
      );
    case PetAction.stretch:
      return pose.copyWith(
        scaleY: pose.scaleY * (1 + 0.10 * env),
        scaleX: pose.scaleX * (1 - 0.05 * env),
        eyes: PetEyes.closed,
      );
    case PetAction.chaseTail:
      return pose.copyWith(
        scaleX: pose.scaleX * math.cos(2 * math.pi * p),
        dy: -0.04 * env,
        tail: pose.tail + 0.25 * math.sin(4 * math.pi * p),
        eyes: happyEyes,
      );
    case PetAction.pounce:
      if (p < 0.4) {
        final c = _hop(p / 0.8);
        return pose.copyWith(
          dy: 0.03 * c,
          scaleY: pose.scaleY * (1 - 0.07 * c),
          rotation: -0.05 * c,
          tail: pose.tail + 0.2 * math.sin(10 * math.pi * p),
          legFront: 0.05 * c,
          legBack: -0.05 * c,
        );
      }
      final q = ((p - 0.4) / 0.6).clamp(0.0, 1.0);
      final jump = _hop(q);
      return pose.copyWith(
        dx: -0.10 * jump,
        dy: -0.16 * jump,
        rotation: -0.10 * jump,
        legFront: -0.10 * jump,
        legBack: 0.10 * jump,
        eyes: happyEyes,
      );
    case PetAction.trot:
      final step = math.sin(8 * math.pi * p) * env;
      return pose.copyWith(
        dx: 0.03 * math.sin(2 * math.pi * p),
        dy: -0.012 * math.sin(8 * math.pi * p).abs() * env,
        legFront: 0.10 * step,
        legBack: -0.10 * step,
        tail: pose.tail + 0.08 * step,
      );
    case PetAction.burp:
      final swell = p < 0.35 ? _hop(p / 0.7) : 0.0;
      final pop = p >= 0.35 && p < 0.6 ? _hop((p - 0.35) / 0.25) : 0.0;
      return pose.copyWith(
        scaleX: pose.scaleX * (1 + 0.06 * swell),
        scaleY: pose.scaleY * (1 + 0.06 * pop),
        mouth: 0.4 * pop,
        eyes: PetEyes.closed,
      );
    case PetAction.mope:
      return pose.copyWith(
        dy: 0.03 * env,
        scaleY: pose.scaleY * (1 - 0.05 * env),
        earL: pose.earL + 0.15 * env,
        earR: pose.earR - 0.15 * env,
        tail: pose.tail - 0.10 * env,
        eyes: PetEyes.closed,
      );
    case PetAction.yawn:
      return pose.copyWith(
        scaleY: pose.scaleY * (1 + 0.04 * env),
        mouth: env,
        eyes: PetEyes.closed,
      );
    case PetAction.sleep:
      return pose.copyWith(
        eyes: stage == PetStage.baby ? PetEyes.art : PetEyes.closed,
      );
    case PetAction.eat:
      final open = p > 0.3 && p < 0.55 ? _hop((p - 0.3) / 0.25) : 0.0;
      final after = p > 0.6 ? _hop((p - 0.6) / 0.4) : 0.0;
      return pose.copyWith(
        mouth: open,
        dy: -0.06 * after,
        scaleY: pose.scaleY * (1 + 0.04 * after),
        eyes: p > 0.55 ? happyEyes : pose.eyes,
      );
  }
}
