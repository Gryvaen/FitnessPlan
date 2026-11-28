import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../domain/spirit_pet.dart';
import 'pet_pose.dart';
import 'pet_rig.dart';
import 'pet_skeleton.dart';
import 'spirit_pet.dart';

part 'pet_mesh.dart';

// ── 配色（pet_design.md 第四节）──────────────────────────────────────────
const _firefly = Color(0xFFF2D16B);
const _sakura = Color(0xFFF3B5B0);
const _wind = Color(0xFF5FB3B3);
const _sparkOrange = Color(0xFFF08A3C);
const _silver = Color(0xFFE6ECF5);
const _gold = Color(0xFFE3B341);

/// 一帧渲染所需的全部上下文。
class PetFxContext {
  PetFxContext({
    required this.t,
    required this.growth,
    required this.mood,
    required this.mapper,
    required this.action,
    required this.actionP,
    required this.card,
    required List<PetEffect> effects,
  }) : _ids = {for (final e in effects) e.id};

  final double t;
  final PetGrowth growth;
  final PetMood mood;
  final PetMapper mapper;
  final PetAction? action;
  final double actionP;

  /// 卡片模式：只画静态层（地面、身体纹样、染色、光环、虚影），不跑粒子。
  final bool card;
  final Set<String> _ids;

  PetStage get stage => growth.stage;
  PetRig get rig => petRigOf(stage);
  double get s => mapper.scale;

  bool has(String id) => _ids.contains(id);

  int tier(String id) =>
      has(id) ? petEffectTier(stage, growth.stageLevel, id) : 0;

  /// 有动态特效的帧（卡片与「减少动画」时都没有粒子）。
  bool get animated => !card;

  bool get moving =>
      action == PetAction.bounce ||
      action == PetAction.pounce ||
      action == PetAction.chaseTail ||
      action == PetAction.trot;

  int get afterimageCopies => animated && moving ? tier('afterimage') : 0;

  /// 画布比例坐标 → 屏幕坐标。
  Offset at(Offset fraction) => mapper.map(rig.toDesign(fraction));

  double get canvasW => rig.rect.width * s;
  double get canvasH => rig.rect.height * s;

  /// 卡卡在屏幕上的外框。
  Rect get box => mapper.mapRect(rig.rect);
}

/// 0–1 的确定性伪随机：粒子由 (编号, 通道) 决定，无需保存状态。
double _rand(int i, int k) {
  final v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

double _wave(double t, double period, [double phase = 0]) =>
    0.5 + 0.5 * math.sin(2 * math.pi * t / period + phase);

/// 生命周期 0 → 1 内淡入淡出。
double _fade(double k) => math.sin(math.pi * k.clamp(0.0, 1.0));

Widget _asset(String asset) => Image.asset(
  asset,
  fit: BoxFit.fill,
  gaplessPlayback: true,
  filterQuality: FilterQuality.medium,
);

/// 以 [center] 为中心、宽 [width] 的贴图（高度按原图比例）。
Widget _sprite(
  String asset, {
  required Offset center,
  required double width,
  double opacity = 1,
  double rotation = 0,
  Color? tint,
}) {
  Widget img = Image.asset(
    asset,
    width: width,
    fit: BoxFit.fitWidth,
    gaplessPlayback: true,
    filterQuality: FilterQuality.medium,
  );
  if (tint != null) {
    img = ColorFiltered(
      colorFilter: ColorFilter.mode(tint, BlendMode.modulate),
      child: img,
    );
  }
  return Positioned(
    left: center.dx,
    top: center.dy,
    child: IgnorePointer(
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.rotate(angle: rotation, child: img),
        ),
      ),
    ),
  );
}

/// 地面贴图：下缘中点贴在 [bottomCenter]。
Widget _ground(
  String asset, {
  required Offset bottomCenter,
  required double width,
  double opacity = 1,
}) => Positioned(
  left: bottomCenter.dx,
  top: bottomCenter.dy,
  child: IgnorePointer(
    child: FractionalTranslation(
      translation: const Offset(-0.5, -1),
      child: Opacity(
        opacity: opacity,
        child: Image.asset(
          asset,
          width: width,
          fit: BoxFit.fitWidth,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  ),
);

/// 柔光点（萤火、火星、星点）。
Widget _glow(Offset c, double r, Color color, double opacity) => Positioned(
  left: c.dx - r,
  top: c.dy - r,
  width: r * 2,
  height: r * 2,
  child: IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0)),
            color.withValues(alpha: opacity.clamp(0.0, 1.0)),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.3, 1],
        ),
      ),
    ),
  ),
);

/// 四角星（星点、眼睛高光）。
class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

Widget _star(Offset c, double r, Color color, double opacity) => Positioned(
  left: c.dx - r,
  top: c.dy - r,
  width: r * 2,
  height: r * 2,
  child: IgnorePointer(
    child: Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: CustomPaint(painter: _StarPainter(color)),
    ),
  ),
);

// ── 背景层（在卡卡后面）──────────────────────────────────────────────────

List<Widget> petBackEffects(PetFxContext c) {
  final out = <Widget>[];
  final rect = c.rig.rect;
  final w = c.canvasW;
  final h = c.canvasH;
  final t = c.t;
  final feet = c.mapper.map(Offset(rect.center.dx, rect.bottom));

  // 圆满：身后浮现下一阶段的淡墨虚影。
  final next = c.stage.next;
  if (c.has('ghost') && next != null && !c.card) {
    final nr = petStageRect(next);
    final breathe = 1 + 0.012 * math.sin(2 * math.pi * t / 4);
    final gw = nr.width * c.s * breathe;
    final gh = nr.height * c.s * breathe;
    out.add(
      Positioned(
        left: feet.dx - gw / 2,
        top: feet.dy - gh,
        width: gw,
        height: gh,
        child: IgnorePointer(
          child: Opacity(
            opacity: c.card ? 0.14 : 0.10 + 0.06 * _wave(t, 4),
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                kPetInkColor,
                BlendMode.srcIn,
              ),
              child: _asset(petLayerAsset(next, 'ref')),
            ),
          ),
        ),
      ),
    );
  }

  // 青年：远处闪烁的银白星点。
  if (c.has('stars') && c.animated) {
    for (var i = 0; i < 6; i++) {
      final p = c.at(
        Offset(-0.15 + 1.3 * _rand(i, 31), -0.25 + 0.5 * _rand(i, 32)),
      );
      out.add(
        _star(p, 7 * c.s * 1.6, _silver, _wave(t, 2.2 + _rand(i, 33), i * 1.7)),
      );
    }
  }

  // 青年：身后飘过的靛蓝流云带。
  if (c.has('cloudBand')) {
    final k = c.animated ? (t / 16) % 1 : 0.5;
    final center = c.at(Offset(1.2 - 1.4 * k, 0.32));
    out.add(
      _sprite(
        petFxAsset(c.stage, 'cloud_band'),
        center: center,
        width: w * 0.95,
        opacity: 0.55 * (c.animated ? _fade(k) : 1),
      ),
    );
  }

  // 地面类（草窝、小草、花、流云、爪痕、墨池）。
  if (c.has('nest')) {
    out.add(
      _ground(
        petFxAsset(c.stage, 'nest'),
        bottomCenter: feet + Offset(0, h * 0.10),
        width: w * 1.15,
        opacity: 0.9,
      ),
    );
  }
  if (c.has('grass')) {
    for (final (x, scale) in [(0.10, 0.26), (0.86, 0.2)]) {
      out.add(
        _ground(
          petFxAsset(c.stage, 'grass'),
          bottomCenter: c.at(Offset(x, 1.0)),
          width: w * scale,
          opacity: 0.95,
        ),
      );
    }
  }
  if (c.has('flowers')) {
    out.add(
      _ground(
        petFxAsset(c.stage, 'flowers'),
        bottomCenter: feet + Offset(0, h * 0.04),
        width: w * 1.15,
        opacity: 0.9,
      ),
    );
  }
  if (c.has('groundCloud')) {
    final drift = c.animated ? math.sin(2 * math.pi * t / 9) * w * 0.03 : 0.0;
    out.add(
      _ground(
        petFxAsset(c.stage, 'cloud_wisp'),
        bottomCenter: feet + Offset(drift, h * 0.05),
        width: w * 1.1,
        opacity: 0.75,
      ),
    );
  }
  if (c.has('inkPool')) {
    out.add(
      _ground(
        petFxAsset(c.stage, 'ink_pool'),
        bottomCenter: feet + Offset(0, h * 0.06),
        width: w * 1.05,
        opacity: 0.45,
      ),
    );
    if (c.animated) {
      final k = (t / 3.2) % 1;
      out.add(
        _ground(
          petFxAsset(c.stage, 'ink_pool'),
          bottomCenter: feet + Offset(0, h * 0.06 * (1 + 0.4 * k)),
          width: w * 1.05 * (1 + 0.35 * k),
          opacity: 0.25 * (1 - k),
        ),
      );
    }
  }
  if (c.has('clawMarks')) {
    out.add(
      _sprite(
        petFxAsset(c.stage, 'claw_mark'),
        center: c.at(const Offset(0.12, 0.97)),
        width: w * 0.22,
        opacity: 0.35,
        rotation: -0.3,
      ),
    );
  }

  // 少年：脚下一圈风青旋风。
  if (c.has('whirlwind')) {
    final squash = c.animated
        ? 1 + 0.08 * math.sin(2 * math.pi * t / 1.8)
        : 1.0;
    out.add(
      _sprite(
        petFxAsset(c.stage, 'whirlwind'),
        center: c.at(const Offset(0.5, 0.86)),
        width: w * 1.15 * squash,
        opacity: 0.6,
        rotation: c.animated ? 0.06 * math.sin(2 * math.pi * t / 3) : 0,
      ),
    );
  }

  // 青年：一缕流云绕身盘旋（后半圈画在身后）。
  if (c.has('orbitCloud')) {
    out.addAll(_orbitCloud(c, front: false));
  }

  return out;
}

List<Widget> _orbitCloud(PetFxContext c, {required bool front}) {
  final angle = c.animated ? c.t * 0.45 : 1.2;
  final depth = math.sin(angle);
  if ((depth >= 0) != front) return const [];
  final p = c.at(Offset(0.5 + 0.6 * math.cos(angle), 0.62 + 0.10 * depth));
  return [
    _sprite(
      petFxAsset(c.stage, 'cloud_wisp'),
      center: p,
      width: c.canvasW * (0.42 + 0.08 * depth),
      opacity: 0.45 + 0.25 * depth.abs(),
    ),
  ];
}

// ── 前景层（在卡卡前面）──────────────────────────────────────────────────

List<Widget> petFrontEffects(PetFxContext c, PetPose pose) {
  if (!c.animated) return const [];
  final out = <Widget>[];
  final w = c.canvasW;
  final h = c.canvasH;
  final t = c.t;
  final head = c.rig.face.head;
  final dot = 9 * c.s * 1.4;

  // 幼崽：萤火（2 → 5 只）与绕身萤火环。
  final ff = c.tier('fireflies');
  if (ff > 0) {
    final n = ff == 1 ? 2 : 5;
    for (var i = 0; i < n; i++) {
      final p = c.at(
        Offset(
          0.5 + 0.62 * (_rand(i, 1) * 2 - 1) + 0.06 * math.sin(t * 0.7 + i),
          0.45 +
              0.45 * (_rand(i, 2) * 2 - 1) +
              0.06 * math.cos(t * 0.9 + 2 * i),
        ),
      );
      out.add(_glow(p, dot, _firefly, 0.35 + 0.65 * _wave(t, 2.3, i * 1.7)));
    }
  }
  if (c.has('fireflyRing')) {
    for (var i = 0; i < 6; i++) {
      final a = t * 0.6 + i * math.pi / 3;
      final p = c.at(
        Offset(0.5 + 0.62 * math.cos(a), 0.58 + 0.16 * math.sin(a)),
      );
      out.add(_glow(p, dot * 0.85, _firefly, math.sin(a) > 0 ? 0.95 : 0.45));
    }
  }

  // 幼崽：睡觉冒的泡泡里透出萤光。
  if (c.has('glowBubbles') &&
      (pose.eyes == PetEyes.art && c.stage == PetStage.baby ||
          pose.eyes == PetEyes.closed)) {
    final k = (t / 3.5) % 1;
    final mouth = c.rig.face.mouth.center;
    final p = c.at(mouth + Offset(0.12 * k, -0.42 * k));
    final r = w * (0.035 + 0.05 * k);
    out.add(
      _sprite(
        petFxAsset(c.stage, 'bubble'),
        center: p,
        width: r * 2,
        opacity: _fade(k),
      ),
    );
    out.add(_glow(p, r * 0.5, _firefly, 0.8 * _fade(k)));
  }

  // 幼年：蒲公英绒絮（4 → 8 粒），尾火飞出的火絮种子，头顶绒絮花环。
  final fl = c.tier('fluff');
  if (fl > 0) {
    final n = fl == 1 ? 4 : 8;
    for (var i = 0; i < n; i++) {
      final period = 7 + 3 * _rand(i, 3);
      final k = (t / period + _rand(i, 4)) % 1;
      final p = c.at(
        Offset(
          -0.2 + 1.4 * _rand(i, 5) + 0.06 * math.sin(t * 0.8 + i),
          -0.25 + 1.25 * k,
        ),
      );
      out.add(
        _sprite(
          petFxAsset(c.stage, 'fluff'),
          center: p,
          width: w * 0.09,
          opacity: 0.85 * _fade(k),
          rotation: t * 0.3 + i,
        ),
      );
    }
  }
  if (c.has('fireSeeds')) {
    final flame = c.rig.layer('flame')?.pivot ?? const Offset(0.85, 0.5);
    for (var i = 0; i < 3; i++) {
      final k = (t / 4 + i / 3) % 1;
      final p = c.at(
        flame +
            Offset(0.10 * k * (i - 1) + 0.03 * math.sin(t * 2 + i), -0.55 * k),
      );
      out.add(
        _sprite(
          petFxAsset(c.stage, 'fluff'),
          center: p,
          width: w * 0.07,
          opacity: _fade(k),
          rotation: t + i,
          tint: const Color(0xFFFFB27A),
        ),
      );
      out.add(_glow(p, dot * 0.6, _sparkOrange, 0.8 * _fade(k)));
    }
  }
  if (c.has('fluffWreath')) {
    for (var i = 0; i < 7; i++) {
      final a = t * 0.5 + i * 2 * math.pi / 7;
      final p = c.at(
        head + Offset(0.24 * math.cos(a), -0.30 + 0.06 * math.sin(a)),
      );
      out.add(
        _sprite(
          petFxAsset(c.stage, 'fluff'),
          center: p,
          width: w * 0.075,
          opacity: math.sin(a) > 0 ? 0.95 : 0.55,
          rotation: a,
        ),
      );
    }
  }
  if (c.has('flowers')) {
    for (var i = 0; i < 4; i++) {
      final k = (t / 5 + i / 4) % 1;
      final p = c.at(
        Offset(0.15 + 0.7 * _rand(i, 9) + 0.2 * k, 0.95 - 0.7 * k),
      );
      out.add(
        _sprite(
          petFxAsset(c.stage, 'petal'),
          center: p,
          width: w * 0.05,
          opacity: 0.9 * _fade(k),
          rotation: t * 1.5 + i,
        ),
      );
    }
  }

  // 少年：炸毛处迸出的火星，掠过的风线。
  if (c.has('furSparks')) {
    for (var i = 0; i < 4; i++) {
      final k = (t / 1.6 + i / 4) % 1;
      final a = _rand(i + (t / 1.6).floor() * 7, 11) * 2 * math.pi;
      final p = c.at(
        head + Offset(0.16 * math.cos(a), 0.10 * math.sin(a)) * (0.6 + 0.6 * k),
      );
      out.add(_glow(p, dot * (0.5 + 0.5 * _fade(k)), _sparkOrange, _fade(k)));
    }
  }
  if (c.has('windLines')) {
    for (var i = 0; i < 3; i++) {
      final k = (t / 3 + i / 3) % 1;
      final p = c.at(Offset(1.3 - 1.6 * k, 0.35 + 0.22 * i));
      out.add(
        _sprite(
          petFxAsset(c.stage, 'wind_line'),
          center: p,
          width: w * 0.5,
          opacity: 0.7 * _fade(k),
        ),
      );
    }
  }

  // 少年 Lv.8：火星拉出拖尾（叠在残影之上）。
  if (c.tier('afterimage') >= 2) {
    final flame = c.rig.layer('flame')?.pivot ?? const Offset(0.7, 0.25);
    for (var i = 0; i < 4; i++) {
      final k = (t / 1.2 + i / 4) % 1;
      final p = c.at(flame + Offset(0.08 * k, -0.18 * k - 0.05));
      out.add(_glow(p, dot * (1 - 0.6 * k), _sparkOrange, 1 - k));
    }
  }

  // 青年：尾火拖出的银白火星，前半圈流云。
  if (c.has('silverSparks')) {
    final flame = c.rig.layer('flame')?.pivot ?? const Offset(0.7, 0.45);
    for (var i = 0; i < 5; i++) {
      final k = (t / 1.8 + i / 5) % 1;
      final p = c.at(
        flame +
            Offset(
              0.12 + 0.28 * k,
              -0.04 + 0.08 * (_rand(i, 14) - 0.5) - 0.06 * k,
            ),
      );
      out.add(_glow(p, dot * 0.7, _silver, 1 - k));
    }
  }
  if (c.has('orbitCloud')) out.addAll(_orbitCloud(c, front: true));

  // 成年：缓缓上升的金色火羽。
  if (c.has('goldFeathers')) {
    for (var i = 0; i < 5; i++) {
      final period = 6 + 2 * _rand(i, 21);
      final k = (t / period + _rand(i, 22)) % 1;
      final p = c.at(
        Offset(
          -0.05 + 1.1 * _rand(i, 23) + 0.05 * math.sin(t * 1.1 + i),
          1.0 - 1.15 * k,
        ),
      );
      out.add(
        _sprite(
          petFxAsset(c.stage, 'gold_feather'),
          center: p,
          width: w * 0.07,
          opacity: 0.9 * _fade(k),
          rotation: 0.4 * math.sin(t + i),
        ),
      );
    }
  }

  // 打嗝时冒出的小火星。
  if (c.action == PetAction.burp && c.actionP > 0.35) {
    final k = ((c.actionP - 0.35) / 0.65).clamp(0.0, 1.0);
    out.add(
      _glow(
        c.at(c.rig.face.mouth.center + Offset(0.05 * k, -0.25 * k)),
        dot * 1.2,
        _sparkOrange,
        1 - k,
      ),
    );
  }

  // 进食：热量光点从右上方飞进嘴里。
  if (c.action == PetAction.eat && c.actionP < 0.5) {
    final k = Curves.easeIn.transform((c.actionP / 0.5).clamp(0.0, 1.0));
    final from = c.at(const Offset(1.15, -0.2));
    final to = c.at(c.rig.face.mouth.center);
    final arc = Offset(0, -h * 0.25 * math.sin(math.pi * k));
    final p = Offset.lerp(from, to, k)! + arc;
    final r = w * 0.07 * (1 - 0.5 * k);
    out.add(_glow(p, r * 1.6, const Color(0xFFD93A1F), 0.5));
    out.add(
      _sprite(petSharedAsset('orb.png'), center: p, width: r * 2, opacity: 1),
    );
  }

  // 睡着时的「z」用墨点代替：三颗渐大的淡墨圆点。
  if (c.action == PetAction.sleep ||
      (c.mood == PetMood.sleepy && c.stage != PetStage.baby)) {
    for (var i = 0; i < 3; i++) {
      final k = (t / 2.4 + i / 3) % 1;
      final p = c.at(head + Offset(0.12 + 0.12 * k, -0.18 - 0.3 * k));
      out.add(_glow(p, dot * (0.4 + 0.6 * k), kPetInkColor, 0.35 * _fade(k)));
    }
  }

  return out;
}

// ── 卡卡本体 ──────────────────────────────────────────────────────────────

/// 本阶段内等级越高尾火越大；心情决定亮度。
double _flameScale(PetFxContext c) {
  final g = c.growth;
  final level = g.stage == PetStage.adult
      ? 1.12
      : 0.82 + 0.26 * (g.stageLevel - 1) / 8;
  final mood = switch (c.mood) {
    PetMood.happy => 1.1,
    PetMood.normal => 1.0,
    PetMood.low => 0.8,
    PetMood.sleepy => 0.6,
  };
  return level * mood;
}

double _flameOpacity(PetFxContext c) => switch (c.mood) {
  PetMood.low => 0.7,
  PetMood.sleepy => 0.6,
  _ => 1.0,
};

/// 卡卡：所有部件叠在同一画布上，整体变换绕脚底中点。
/// [bare] 为 true 时只画部件（残影用）。
class PetRigView extends StatelessWidget {
  const PetRigView({
    super.key,
    required this.ctx,
    required this.pose,
    this.bare = false,
    this.opacity = 1,
  });

  final PetFxContext ctx;
  final PetPose pose;
  final bool bare;

  /// 残影用的整体透明度。
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final c = ctx;
    final rig = c.rig;
    final box = c.box;
    final w = box.width;
    final h = box.height;
    final foot = Offset(w * 0.5, h * 0.97);
    final root = Matrix4.identity()
      ..translateByDouble(foot.dx + pose.dx * h, foot.dy + pose.dy * h, 0, 1)
      ..rotateZ(pose.rotation)
      ..scaleByDouble(pose.scaleX, pose.scaleY, 1, 1)
      ..translateByDouble(-foot.dx, -foot.dy, 0, 1);

    Offset px(Offset fraction) => Offset(fraction.dx * w, fraction.dy * h);

    Widget rotated(PetLayer l, double angle, Widget child) {
      final pivot = l.pivot;
      if (pivot == null || angle == 0) return child;
      return Transform.rotate(
        angle: angle,
        alignment: Alignment.topLeft,
        origin: px(pivot),
        child: child,
      );
    }

    Widget layerImage(PetLayer l) {
      Widget img = _asset(l.asset(c.stage));
      if (bare) return img;
      if ((l.name == 'ear_l' || l.name == 'ear_r') &&
          (c.has('earBlush') || c.has('earInk'))) {
        final tint = c.has('earBlush') ? _sakura : _wind;
        final pv = l.pivot ?? const Offset(0.5, 0.5);
        img = ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => RadialGradient(
            center: Alignment(pv.dx * 2 - 1, pv.dy * 2 - 1),
            radius: 0.42,
            colors: [tint.withValues(alpha: 0), tint.withValues(alpha: 0.7)],
            stops: const [0.45, 1],
          ).createShader(bounds),
          child: img,
        );
      }
      return img;
    }

    double angleOf(String name) => switch (name) {
      'tail' => pose.tail,
      'ear_l' => pose.earL,
      'ear_r' => pose.earR,
      'leg_fl' => pose.legFront.clamp(-0.11, 0.11),
      'leg_fr' => (-pose.legFront).clamp(-0.11, 0.11),
      'leg_bl' => pose.legBack.clamp(-0.11, 0.11),
      'leg_br' => (-pose.legBack).clamp(-0.11, 0.11),
      _ => 0,
    };

    final tail = rig.layer('tail');
    final children = <Widget>[];

    // 身后：暖光（幼崽 Lv.8）、金色光轮（成年）。
    if (!bare && c.has('warmGlow')) {
      children.add(
        Positioned.fill(
          child: Opacity(
            opacity: 0.25 + 0.2 * (c.animated ? _wave(c.t, 3.4) : 0.5),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: w * 0.03,
                sigmaY: w * 0.03,
              ),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Color(0xFFF6B04A),
                  BlendMode.srcIn,
                ),
                child: _asset(petLayerAsset(c.stage, 'ref')),
              ),
            ),
          ),
        ),
      );
    }
    if (!bare && c.has('halo')) {
      final head = px(rig.face.head);
      final size = w * 0.82;
      children.add(
        Positioned(
          left: head.dx - size / 2,
          top: head.dy - size / 2 - h * 0.04,
          width: size,
          height: size,
          child: Transform.rotate(
            angle: c.animated ? c.t * 0.12 : 0,
            child: Opacity(
              opacity: 0.85,
              child: _asset(petFxAsset(c.stage, 'halo')),
            ),
          ),
        ),
      );
    }

    for (final l in rig.layers) {
      if (l.name == 'flame') {
        children.add(_flame(l, tail, px, rotated));
        continue;
      }
      children.add(
        Positioned.fill(child: rotated(l, angleOf(l.name), layerImage(l))),
      );
      if (l.name == 'body') {
        if (!bare) children.addAll(_bodyOverlays());
        children.add(
          Positioned.fill(
            child: CustomPaint(
              painter: _FacePainter(
                face: rig.face,
                eyes: pose.eyes,
                mouth: pose.mouth,
                glint: !bare && c.has('eyeGlint') && c.animated
                    ? _wave(c.t, 4.0) > 0.92
                    : false,
              ),
              child: pose.eyes == PetEyes.art
                  ? _asset(petLayerAsset(c.stage, 'eyes'))
                  : null,
            ),
          ),
        );
      }
    }

    Widget body = Stack(clipBehavior: Clip.none, children: children);
    if (!bare && c.has('goldSweep') && c.animated) {
      final k = (c.t / 8) % 1;
      if (k < 0.25) {
        final pos = -0.3 + 1.6 * (k / 0.25);
        body = ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _gold.withValues(alpha: 0),
              _gold.withValues(alpha: 0.28),
              _gold.withValues(alpha: 0),
            ],
            stops: [
              (pos - 0.08).clamp(0.0, 1.0),
              pos.clamp(0.0, 1.0),
              (pos + 0.08).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: body,
        );
      }
    }

    return Positioned(
      left: box.left,
      top: box.top,
      width: w,
      height: h,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Transform(transform: root, child: body),
        ),
      ),
    );
  }

  /// 尾火：跟着尾巴转，再绕自己的根部缩放；圆满时外圈描金。
  Widget _flame(
    PetLayer l,
    PetLayer? tail,
    Offset Function(Offset) px,
    Widget Function(PetLayer, double, Widget) rotated,
  ) {
    final c = ctx;
    final pivot = px(l.pivot ?? const Offset(0.5, 0.5));
    final scale = _flameScale(c) * pose.flame;
    Widget img = _asset(l.asset(c.stage));
    if (!bare && c.has('goldFlame')) {
      img = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            _gold.withValues(alpha: 0.75),
            _gold.withValues(alpha: 0.05),
          ],
        ).createShader(bounds),
        child: img,
      );
    }
    final layers = <Widget>[];
    final goldEdge = !bare && (c.has('ghost') || c.has('goldFlame'));
    if (goldEdge) {
      layers.add(
        Positioned.fill(
          child: Opacity(
            opacity: 0.45 + 0.4 * (c.animated ? _wave(c.t, 2.2) : 0.5),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: c.canvasW * 0.012,
                sigmaY: c.canvasW * 0.012,
              ),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(_gold, BlendMode.srcIn),
                child: _asset(l.asset(c.stage)),
              ),
            ),
          ),
        ),
      );
    }
    layers.add(
      Positioned.fill(
        child: Opacity(opacity: bare ? 1 : _flameOpacity(c), child: img),
      ),
    );
    Widget flame = Transform(
      transform: Matrix4.identity()
        ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
        ..scaleByDouble(scale, scale, 1, 1)
        ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1),
      child: Stack(clipBehavior: Clip.none, children: layers),
    );
    if (tail != null) flame = rotated(tail, pose.tail, flame);
    return Positioned.fill(child: flame);
  }

  List<Widget> _bodyOverlays() {
    final c = ctx;
    final out = <Widget>[];
    void overlay(String id, String asset) {
      if (!c.has(id)) return;
      out.add(
        Positioned.fill(
          child: Opacity(
            opacity: c.animated ? 0.6 + 0.4 * _wave(c.t, 3.0) : 0.9,
            child: _asset(petFxAsset(c.stage, asset)),
          ),
        ),
      );
    }

    overlay('bodyStars', 'body_stars');
    overlay('chestCloud', 'chest_cloud');
    overlay('ruffGold', 'ruff_gold');
    return out;
  }
}

/// 代码绘制的眼睛（闭眼 / 笑眼 / 圆点眼）与张嘴；原画眼睛由子组件 eyes.png 显示。
class _FacePainter extends CustomPainter {
  const _FacePainter({
    required this.face,
    required this.eyes,
    required this.mouth,
    required this.glint,
  });

  final PetFace face;
  final PetEyes eyes;
  final double mouth;
  final bool glint;

  @override
  void paint(Canvas canvas, Size size) =>
      _paintFace(canvas, size, face, eyes, mouth, glint);

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.eyes != eyes || old.mouth != mouth || old.glint != glint;
}

Rect _box(PetMark m, Size size, [double grow = 1]) => Rect.fromCenter(
  center: Offset(m.center.dx * size.width, m.center.dy * size.height),
  width: m.size.width * size.width * grow,
  height: m.size.height * size.height * grow,
);

void _paintFace(
  Canvas canvas,
  Size size,
  PetFace face,
  PetEyes eyes,
  double mouth,
  bool glint,
) {
  {
    final paper = Paint()..color = kPetPaperColor;
    final inkFill = Paint()..color = kPetInkColor;
    final eyeW = _box(face.eyes.first, size).width;
    final stroke = Paint()
      ..color = kPetInkColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.2, eyeW * 0.14);

    if (eyes != PetEyes.art) {
      for (final m in face.eyes) {
        final b = _box(m, size);
        // 盖住原画眼睛的纸色补丁
        canvas.drawOval(_box(m, size, 1.35), paper);
        final arcW = math.max(b.width, b.height) * 0.9;
        final arc = Rect.fromCenter(
          center: b.center,
          width: arcW,
          height: arcW * 0.55,
        );
        switch (eyes) {
          case PetEyes.closed:
            canvas.drawArc(arc, 0.15, math.pi - 0.3, false, stroke);
          case PetEyes.happy:
            canvas.drawArc(
              arc.shift(Offset(0, arc.height * 0.4)),
              math.pi + 0.15,
              math.pi - 0.3,
              false,
              stroke,
            );
          case PetEyes.dot:
            final r = math.min(b.width, b.height * 1.8) * 0.36;
            canvas.drawCircle(b.center, r, inkFill);
            canvas.drawCircle(
              b.center + Offset(r * 0.35, -r * 0.35),
              r * 0.28,
              Paint()..color = Colors.white.withValues(alpha: 0.9),
            );
          case PetEyes.art:
            break;
        }
      }
    }

    if (mouth > 0.02) {
      final m = _box(face.mouth, size);
      final mw = math.max(m.width, eyeW * 0.9) * (0.55 + 0.35 * mouth);
      final mh = mw * 0.85 * mouth;
      final r = Rect.fromCenter(center: m.center, width: mw, height: mh);
      canvas.drawOval(r.inflate(mw * 0.08), inkFill);
      canvas.drawOval(
        r.deflate(mw * 0.06),
        Paint()..color = const Color(0xFF8A3A2C),
      );
    }

    if (glint) {
      final b = _box(face.eyes.last, size);
      final r = b.width * 0.45;
      final c = b.topRight;
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r);
      canvas.drawPath(path, Paint()..color = _silver);
    }
  }
}

// ── 蛋 ────────────────────────────────────────────────────────────────────

List<Widget> petEggBack(PetFxContext c) => const [];

/// 蛋：上下两半壳 + 裂纹光。孵化进度越高，裂纹光越亮、露出越长、晃得越勤。
Widget petEgg(PetFxContext c, PetPose pose) {
  const rig = kPetEggRig;
  final box = c.mapper.mapRect(rig.rect);
  final w = box.width;
  final h = box.height;
  final progress = c.growth.hatchProgress;

  var rotation = pose.rotation;
  if (c.animated && c.action == null && progress > 0.33) {
    final period = progress > 0.66 ? 2.6 : 4.5;
    final k = (c.t % period) / 0.9;
    if (k < 1) rotation += 0.06 * math.sin(4 * math.pi * k) * (1 - k);
  }
  final foot = Offset(w * 0.5, h * 0.98);
  final root = Matrix4.identity()
    ..translateByDouble(foot.dx, foot.dy, 0, 1)
    ..rotateZ(rotation)
    ..translateByDouble(-foot.dx, -foot.dy, 0, 1);

  final reveal = 0.15 + 0.85 * progress;
  final glowOpacity =
      (0.2 + 0.8 * progress) * (c.animated ? 0.75 + 0.25 * _wave(c.t, 1.8) : 1);

  return Positioned(
    left: box.left,
    top: box.top,
    width: w,
    height: h,
    child: IgnorePointer(
      child: Transform(
        transform: root,
        child: Stack(
          children: [
            Positioned.fill(
              child: _asset(petLayerAsset(PetStage.egg, 'shell_bottom')),
            ),
            Positioned.fill(
              child: _asset(petLayerAsset(PetStage.egg, 'shell_top')),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: glowOpacity.clamp(0.0, 1.0),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [0, reveal, (reveal + 0.08).clamp(0.0, 1.0)],
                  ).createShader(bounds),
                  child: _asset(petLayerAsset(PetStage.egg, 'glow')),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
