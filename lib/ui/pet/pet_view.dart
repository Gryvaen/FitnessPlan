import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/pet/pet_clips.dart';
import '../../domain/pet.dart';
import '../../providers/pet_providers.dart';
import '../../providers/pet_sound_providers.dart';
import 'pet_clip_player.dart';

const kPetPaperColor = Color(0xFFF5EFE5);
const kPetInkColor = Color(0xFF1B2A24);

/// 卡卡的两种展示：个人页英雄卡里的缩略图（静态，裁到卡卡本身），以及
/// 宠物主页的舞台（逐帧动画、点一下有反应）。
enum PetViewMode { card, stage }

/// 卡卡（外部唯一入口）。
///
/// - 蛋：蛋壳 + 随孵化进度变亮的光，舞台上隔几秒晃一晃，点一下也晃；
/// - 这一级的动画片段已就绪：[PetClipPlayer]；
/// - 还没有片段（或还没下载完）：静态图 + 轻微呼吸。
///
/// 系统关闭动画时一律静止。
class PetView extends ConsumerWidget {
  const PetView({
    super.key,
    required this.growth,
    this.mode = PetViewMode.stage,
    this.entry,
    this.footFraction = 0.62,
    this.onClipStart,
    this.playerKey,
  });

  final PetGrowth growth;
  final PetViewMode mode;

  /// 舞台模式下进来先播的片段。
  final PetClip? entry;

  /// 舞台模式下脚底落在可用高度的什么位置（0 顶 – 1 底）。
  final double footFraction;

  final ValueChanged<PetClip>? onClipStart;

  /// 用来从外部 [PetClipPlayerState.play]。
  final GlobalKey<PetClipPlayerState>? playerKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = growth.stage;
    final level = growth.stageLevel;
    final still = Image.asset(
      petStillAsset(stage, level),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );

    Widget body;
    if (mode == PetViewMode.card) {
      body = growth.isEgg ? _EggArt(growth: growth, animate: false) : still;
    } else if (growth.isEgg) {
      body = _EggArt(growth: growth, animate: true);
    } else {
      final source = ref.watch(petClipSourceProvider((stage, level))).value;
      body = source == null
          ? _Breathing(child: still)
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => playerKey?.currentState?.play(PetClip.poke),
              child: PetClipPlayer(
                key: playerKey,
                source: source,
                still: still,
                entry: entry,
                onClipStart: (clip) {
                  // 片段自己的声音（可灵原片里的）；没开声音时 PetSound
                  // 什么都不做。
                  final audio = source.audioPath(clip);
                  if (audio != null) {
                    final sound = ref.read(petSoundProvider);
                    audio.startsWith('assets/')
                        ? sound.asset(audio)
                        : sound.file(audio);
                  }
                  onClipStart?.call(clip);
                },
              ),
            );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return mode == PetViewMode.card
            ? _cardLayout(size, body)
            : _stageLayout(size, body);
      },
    );
  }

  /// 英雄卡：把卡卡本身（静态图的墨迹范围）放大到填满卡片，居中。
  Widget _cardLayout(Size size, Widget body) {
    final box = petStillBox(growth.stage, growth.stageLevel);
    final pad = math.max(box.width, box.height) * 0.08;
    final frame = box.inflate(pad);
    final side = math.min(size.width / frame.width, size.height / frame.height);
    final left = size.width / 2 - frame.center.dx * side;
    final top = size.height / 2 - frame.center.dy * side;
    return ClipRect(
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            width: side,
            height: side,
            child: body,
          ),
        ],
      ),
    );
  }

  /// 舞台：正方形画布，脚底（画布 80% 处）落在 [footFraction]。
  Widget _stageLayout(Size size, Widget body) {
    final side = math.min(size.width * 0.92, size.height * 0.62);
    return Stack(
      children: [
        Positioned(
          left: (size.width - side) / 2,
          top: size.height * footFraction - side * kPetGroundFraction,
          width: side,
          height: side,
          child: body,
        ),
      ],
    );
  }
}

/// 没有动画片段时的轻微呼吸：脚底不动，身体每 3.6 秒起伏约 1.5%。
class _Breathing extends StatefulWidget {
  const _Breathing({required this.child});

  final Widget child;

  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final s = math.sin(_c.value * 2 * math.pi);
        return Transform(
          alignment: const Alignment(0, kPetGroundFraction * 2 - 1),
          transform: Matrix4.diagonal3Values(1 - 0.006 * s, 1 + 0.015 * s, 1),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// 蛋：蛋壳 + 孵化光（越接近孵化越亮）。舞台上每隔几秒晃一下，点一下也晃。
class _EggArt extends StatefulWidget {
  const _EggArt({required this.growth, required this.animate});

  final PetGrowth growth;
  final bool animate;

  @override
  State<_EggArt> createState() => _EggArtState();
}

class _EggArtState extends State<_EggArt> with SingleTickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _timer;
  final _random = math.Random();

  bool get _canAnimate =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (_canAnimate) _schedule();
  }

  void _schedule() {
    _timer = Timer(Duration(milliseconds: 2600 + _random.nextInt(3000)), () {
      if (!mounted) return;
      _wobble.forward(from: 0);
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = 0.15 + 0.85 * widget.growth.hatchProgress;
    final egg = Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: glow.clamp(0.0, 1.0),
          child: Image.asset(kPetEggGlowAsset, fit: BoxFit.contain),
        ),
        AnimatedBuilder(
          animation: _wobble,
          builder: (context, child) {
            final t = _wobble.value;
            // 衰减摆动：左右晃三下停住。
            final angle = math.sin(t * 3 * 2 * math.pi) * (1 - t) * 0.12;
            return Transform.rotate(
              angle: angle,
              alignment: const Alignment(0, kPetGroundFraction * 2 - 1),
              child: child,
            );
          },
          child: Image.asset(
            petStillAsset(PetStage.egg, 0),
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
    if (!widget.animate) return egg;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _canAnimate ? () => _wobble.forward(from: 0) : null,
      child: egg,
    );
  }
}
