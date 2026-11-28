import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../../../domain/spirit_pet.dart';
import 'pet_fx.dart';
import 'pet_pose.dart';
import 'pet_rig.dart';
import 'pet_skeleton.dart';

export 'pet_rig.dart' show kPetPaperColor, kPetInkColor;

/// 卡卡的两种展示：个人页英雄卡里的小缩略图（只有呼吸、眨眼与静态特效），
/// 以及境界主页的完整舞台（入场动作、点击回弹、全部动态特效）。
enum PetViewMode { card, stage }

/// 减脂宠物「卡卡」。部件图共用一张画布（见 tool/pet_assets.py），由一个
/// [Ticker] 驱动的纯函数 [petPoseAt] 算出每帧姿态；系统关闭动画时静止。
class SpiritPet extends StatefulWidget {
  const SpiritPet({
    super.key,
    required this.growth,
    required this.mood,
    this.mode = PetViewMode.stage,
    this.entryAction,
    this.footFraction = 0.72,
    this.showEffects = true,
    this.onPoke,
    this.skinned = false,
  });

  final PetGrowth growth;
  final PetMood mood;
  final PetViewMode mode;

  /// 舞台模式下，路由转场结束后自动播放的动作。
  final PetAction? entryAction;

  /// 舞台模式下脚底落在可用高度的什么位置（0 顶 – 1 底）。
  final double footFraction;
  final bool showEffects;

  /// 舞台模式下点击卡卡（已自带回弹）。
  final VoidCallback? onPoke;

  /// 用骨骼蒙皮渲染（验证中：只有 [petSkeletonOf] 不为空的阶段生效，
  /// 其余阶段仍是部件刚性旋转）。
  final bool skinned;

  @override
  State<SpiritPet> createState() => SpiritPetState();
}

/// 点击回弹：欠阻尼弹簧，约 0.6s 落定。
const _pokeSpring = SpringDescription(mass: 1, stiffness: 260, damping: 9);
const _entryDelay = Duration(milliseconds: 420);

class SpiritPetState extends State<SpiritPet>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _clock = ValueNotifier<double>(0);
  Duration _elapsedBase = Duration.zero;

  PetAction? _action;
  double _actionStart = 0;
  SpringSimulation? _poke;
  double _pokeStart = 0;
  bool _entered = false;
  Timer? _entryTimer;

  // 骨骼蒙皮
  PetImageSet? _images;
  PetJiggle? _jiggle;
  double _lastStep = 0;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  double get _t => _clock.value;

  /// 当前正在播放的动作（测试 / 调试用）。
  PetAction? get action => _action;

  void _onTick(Duration elapsed) {
    final t = (_elapsedBase + elapsed).inMicroseconds / 1e6;
    final a = _action;
    if (a != null && t - _actionStart > petActionSeconds(a)) {
      setState(() => _action = null);
    }
    final jiggle = _jiggle;
    if (jiggle != null && widget.mode == PetViewMode.stage) {
      jiggle.step(t, t - _lastStep, _skeletonFrameAt);
    }
    _lastStep = t;
    _clock.value = t;
  }

  /// 任意时刻的姿态（动作进度与点击回弹都按该时刻算），供蒙皮的
  /// 尾巴 / 耳朵滞后与弹簧求加速度使用。
  PetPose _poseAt(double time) {
    final a = _action;
    final p = a == null
        ? 0.0
        : ((time - _actionStart) / petActionSeconds(a)).clamp(0.0, 1.0);
    final pokeSim = _poke;
    final dt = time - _pokeStart;
    final poke = pokeSim == null || dt < 0 || dt > 1.2 ? 0.0 : pokeSim.x(dt);
    return petPoseAt(
      t: time,
      stage: widget.growth.stage,
      mood: widget.mood,
      action: a,
      actionP: p,
      poke: poke,
    );
  }

  PetSkeletonFrame _skeletonFrameAt(double time) => petDriveSkeleton(
    _poseAt,
    time,
    canvasHeight: petRigOf(widget.growth.stage).rect.height,
    idleLook: widget.mode == PetViewMode.stage,
  );

  bool get _wantsMesh =>
      widget.skinned &&
      !widget.growth.isEgg &&
      petSkeletonOf(widget.growth.stage) != null;

  void _syncMesh() {
    final stage = widget.growth.stage;
    if (!_wantsMesh) {
      _images?.dispose();
      _images = null;
      _jiggle = null;
      return;
    }
    final paths = petMeshAssets(stage);
    if (_images == null || _images!.paths.join() != paths.join()) {
      _images?.dispose();
      _images = PetImageSet(paths)
        ..resolve(createLocalImageConfiguration(context), () {
          if (mounted) setState(() {});
        });
    }
    if (_jiggle?.skeleton != petSkeletonOf(stage)) {
      _jiggle = PetJiggle(petSkeletonOf(stage)!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
    _syncMesh();
    if (!_entered) {
      _entered = true;
      final a = widget.entryAction;
      if (a != null && widget.mode == PetViewMode.stage) {
        _entryTimer = Timer(_entryDelay, () {
          if (mounted) play(a);
        });
      }
    }
  }

  @override
  void didUpdateWidget(SpiritPet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.growth.stage != widget.growth.stage) _action = null;
    if (oldWidget.skinned != widget.skinned ||
        oldWidget.growth.stage != widget.growth.stage) {
      _syncMesh();
    }
  }

  void _syncTicker() {
    final run = !_reduceMotion && TickerMode.valuesOf(context).enabled;
    if (run && !_ticker.isActive) {
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _elapsedBase = Duration(microseconds: (_t * 1e6).round());
      _ticker.stop();
    }
  }

  /// 播放一个动作（打断正在播放的）。系统关闭动画时忽略。
  void play(PetAction action) {
    if (_reduceMotion) return;
    setState(() {
      _action = action;
      _actionStart = _t;
    });
  }

  void _onTap() {
    if (!_reduceMotion) {
      setState(() {
        _poke = SpringSimulation(_pokeSpring, 1, 0, 0);
        _pokeStart = _t;
      });
    }
    widget.onPoke?.call();
  }

  @override
  void dispose() {
    _entryTimer?.cancel();
    _images?.dispose();
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final mapper = PetMapper.forView(
          stage: widget.growth.stage,
          mode: widget.mode,
          size: size,
          footFraction: widget.footFraction,
        );
        final stage = ValueListenableBuilder<double>(
          valueListenable: _clock,
          builder: (context, t, _) => _frame(t, mapper, size),
        );
        if (widget.mode == PetViewMode.card) return stage;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _onTap,
          child: stage,
        );
      },
    );
  }

  Widget _frame(double t, PetMapper mapper, Size size) {
    final growth = widget.growth;
    final a = _action;
    final p = a == null
        ? 0.0
        : ((t - _actionStart) / petActionSeconds(a)).clamp(0.0, 1.0);
    final pokeSim = _poke;
    final poke = pokeSim == null
        ? 0.0
        : (t - _pokeStart > 1.2 ? 0.0 : pokeSim.x(t - _pokeStart));
    PetPose poseAt(double time, double progress) => petPoseAt(
      t: time,
      stage: growth.stage,
      mood: widget.mood,
      action: a,
      actionP: progress,
      poke: poke,
    );

    final ctx = PetFxContext(
      t: t,
      growth: growth,
      mood: widget.mood,
      mapper: mapper,
      action: a,
      actionP: p,
      card: widget.mode == PetViewMode.card,
      effects: widget.showEffects
          ? petEffectsFor(growth.stage, growth.stageLevel)
          : const [],
    );

    final images = _images;
    if (_wantsMesh && images != null && images.ready) {
      final pose = _poseAt(t);
      final sk = petSkeletonOf(growth.stage)!;
      final world = petSolveSkeleton(sk, _skeletonFrameAt(t), _jiggle?.offsets);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          ...petBackEffects(ctx),
          PetMeshView(ctx: ctx, pose: pose, world: world, images: images),
          ...petFrontEffects(ctx, pose),
        ],
      );
    }

    if (growth.isEgg) {
      return Stack(
        clipBehavior: Clip.none,
        children: [...petEggBack(ctx), petEgg(ctx, poseAt(t, p))],
      );
    }

    final rigWidget = PetRigView(ctx: ctx, pose: poseAt(t, p));
    final ghosts = <Widget>[];
    final copies = ctx.afterimageCopies;
    for (var k = copies; k >= 1; k--) {
      final lagT = t - 0.07 * k;
      final lagP = a == null
          ? 0.0
          : ((lagT - _actionStart) / petActionSeconds(a)).clamp(0.0, 1.0);
      ghosts.add(
        PetRigView(
          ctx: ctx,
          pose: poseAt(lagT, lagP),
          bare: true,
          opacity: 0.22 / k,
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ...petBackEffects(ctx),
        ...ghosts,
        rigWidget,
        ...petFrontEffects(ctx, poseAt(t, p)),
      ],
    );
  }
}

/// 设计空间（统一 1024² 坐标）→ 屏幕坐标的映射。
class PetMapper {
  const PetMapper(this.scale, this.anchorDesign, this.anchorScreen);

  /// 卡片：按本阶段外框铺满（裁掉多余部分），小阶段也看得清。
  /// 舞台：小阶段画得小一些（最小视口 820），脚底落在 [footFraction]。
  factory PetMapper.forView({
    required PetStage stage,
    required PetViewMode mode,
    required Size size,
    double footFraction = 0.72,
  }) {
    final rect = petStageRect(stage);
    if (mode == PetViewMode.card) {
      final frame = rect.inflate(math.max(rect.width, rect.height) * 0.06);
      final s = math.max(size.width / frame.width, size.height / frame.height);
      return PetMapper(
        s,
        frame.center,
        Offset(size.width / 2, size.height / 2),
      );
    }
    final side = math.max(820.0, math.max(rect.width, rect.height) * 1.45);
    final s = math.min(size.width, size.height) / side;
    return PetMapper(
      s,
      Offset(rect.center.dx, rect.bottom),
      Offset(size.width / 2, size.height * footFraction),
    );
  }

  final double scale;
  final Offset anchorDesign;
  final Offset anchorScreen;

  Offset map(Offset design) => (design - anchorDesign) * scale + anchorScreen;

  Rect mapRect(Rect design) =>
      Rect.fromPoints(map(design.topLeft), map(design.bottomRight));
}
