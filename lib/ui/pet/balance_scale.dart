import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../domain/maintain_balance.dart';
import 'goal_theme.dart';

/// 「日月同衡」水墨天秤的素材（由 tool/libra_assets.py 生成）。
const kBalanceAssetDir = 'assets/maintain';
const kBalanceBeamAsset = '$kBalanceAssetDir/beam.png';
const kBalanceBaseAsset = '$kBalanceAssetDir/base.png';
const kBalancePanAsset = '$kBalanceAssetDir/pan.png';
const kBalanceMoonAsset = '$kBalanceAssetDir/moon.png';
const kBalanceSunAsset = '$kBalanceAssetDir/sun.png';
const kBalanceSealAsset = '$kBalanceAssetDir/seal.png';
const kBalanceBackgroundAsset = '$kBalanceAssetDir/maintain_bg.jpg';
const kBalanceHallSound = '$kBalanceAssetDir/scale_hall.m4a';
const kBalanceCrackSound = '$kBalanceAssetDir/scale_crack.m4a';

const kBalanceAssets = [
  kBalanceBeamAsset,
  kBalanceBaseAsset,
  kBalancePanAsset,
  kBalanceMoonAsset,
  kBalanceSunAsset,
  kBalanceSealAsset,
];

/// 宣纸底色（取自背景图底部）。
const kBalancePaperColor = Color(0xFFF5EFE5);
const kBalanceInkColor = Color(0xFF1B2A24);

// ── 素材锚点（相对各自图片宽高的比例，见 tool/libra_assets.py 输出）────
const _beamAspect = 10.3333; // 宽 / 高，支点在图片正中
const _beamRingL = Offset(0.0274, 0.6958);
const _beamRingR = Offset(0.9754, 0.675);
const _panAspect = 0.8242;
const _panHook = Offset(0.5, 0.0345);
const _panRimY = 0.8654;
const _baseAspect = 0.5306;
const _baseTipY = 0.0053;

// ── 版式（相对天秤宽度 W）──────────────────────────────────────────
const _beamWidth = 0.80;
const _pivotY = 0.17;
const _panWidth = 0.29;
const _baseWidth = 0.40;

/// 吊盘挂环挂在横梁圆环下缘（相对横梁宽度）。
const _hookDrop = 0.012;

/// 天秤整体宽高比（宽 / 高）。
const kBalanceScaleAspect = 1 / (_pivotY + _baseWidth / _baseAspect + 0.02);

/// 宽为 [width] 的天秤在倾角 [angle] 时，左右吊盘挂环中心的位置
/// （坐标原点为天秤左上角）。正角度 = 右盘下沉。
(Offset, Offset) balanceHookPoints(double angle, double width) {
  final beamW = width * _beamWidth;
  final beamH = beamW / _beamAspect;
  final pivot = Offset(width / 2, width * _pivotY);
  final c = math.cos(angle);
  final s = math.sin(angle);
  Offset hang(Offset ring) {
    final dx = (ring.dx - 0.5) * beamW;
    final dy = (ring.dy - 0.5) * beamH;
    return pivot +
        Offset(dx * c - dy * s, dx * s + dy * c) +
        Offset(0, beamW * _hookDrop);
  }

  return (hang(_beamRingL), hang(_beamRingR));
}

/// 水墨天秤：砚台立柱 + 书法横梁 + 两只始终竖直下垂的吊盘。
/// 左盘盛新月（亏），右盘盛赭日（盈），日月大小随 [leftShare]/[rightShare]。
///
/// [tiltRadians] 变化时横梁以欠阻尼弹簧摆动后落定；[sway] 为 true 时
/// 另有极轻的待机微摆（系统关闭动画时自动停用）。
///
/// [onSwing] 仅在活弹簧开始时调用（入场延迟后的松手、点按拨偏、竖滑松手、以及倾角再变）；
/// 待机微摆、拖动过程、缩略图（[sway] 为 false）和关闭动画时都不调用。
class BalanceScale extends StatefulWidget {
  const BalanceScale({
    super.key,
    required this.tiltRadians,
    this.leftShare = 0,
    this.rightShare = 0,
    this.leftCaption,
    this.rightCaption,
    this.leftValue,
    this.rightValue,
    this.sway = true,
    this.onSwing,
  });

  final double tiltRadians;
  final double leftShare;
  final double rightShare;
  final String? leftCaption;
  final String? rightCaption;
  final String? leftValue;
  final String? rightValue;
  final bool sway;
  final VoidCallback? onSwing;

  @override
  State<BalanceScale> createState() => _BalanceScaleState();
}

// ── 摆动手感（按需微调）────────────────────────────────────────────
/// 主页天秤：低阻尼（阻尼比 ≈ 0.13），周期约 1.15s，来回 3–4 次后落定。
const _liveSpring = SpringDescription(mass: 1, stiffness: 30, damping: 1.4);

/// 缩略图：接近临界阻尼，平稳落到倾角。
const _calmSpring = SpringDescription(mass: 1, stiffness: 50, damping: 13);

/// 入场时横梁先被拨偏这么多（约 8.6°）再松手：振幅与倾角无关，
/// 接近持平时也看得见摆，满倾时也不会甩出画面。
const _entryOffset = 0.15;

/// 竖滑跟手时允许略超结算最大倾角，松手再弹回 [tiltRadians]。
const _dragTiltLimit = kBalanceMaxTiltRadians * 1.2;

/// Keep the beam within its visual envelope, including spring overshoot.
const _motionTiltLimit = kBalanceMaxTiltRadians + _entryOffset;
const _maxAngularVelocity = 1.0;

/// 滑过天秤高度的这一比例 ≈ [_entryOffset] 弧度。
const _dragHeightForEntry = 0.20;

/// 入场摆动延迟，等路由转场结束。
const _entryDelay = Duration(milliseconds: 350);

/// 吊盘摆荡：盘角 = −k·横梁角速度，并限制在 ±6°。
const _panSwingGain = 0.12;
const _panSwingMax = 6 * math.pi / 180;

const _swayAmplitude = 0.4 * math.pi / 180;

class _BalanceScaleState extends State<BalanceScale>
    with TickerProviderStateMixin {
  late final AnimationController _angle = AnimationController.unbounded(
    vsync: this,
  )..addListener(_enforceAngleBounds);
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  Timer? _entryTimer;
  bool _entered = false;
  bool _correctingBounds = false;

  double get _targetTilt => widget.tiltRadians.isFinite
      ? widget.tiltRadians.clamp(
          -kBalanceMaxTiltRadians,
          kBalanceMaxTiltRadians,
        )
      : 0;

  /// −1 左半下拉使角度更负；+1 右半下拉使角度更正；0 未在拖。
  int _dragSide = 0;
  double _dragOriginAngle = 0;
  double _dragPixels = 0;
  double _radPerPixel = 0;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSway();
    if (!_entered) {
      _entered = true;
      _enter();
    } else if (_reduceMotion) {
      _entryTimer?.cancel();
      _dragSide = 0;
      _angle.value = _targetTilt;
    }
  }

  /// 首次出现：横梁先偏向轻的一侧，转场结束后松手，来回摆几次落定。
  void _enter() {
    final target = _targetTilt;
    if (_reduceMotion) {
      _angle.value = target;
    } else if (!widget.sway) {
      _springTo(target, _calmSpring);
    } else {
      final dir = target < 0 ? -1.0 : 1.0;
      _angle.value = target - dir * _entryOffset;
      _entryTimer = Timer(_entryDelay, () {
        if (!mounted) return;
        _springTo(target, _liveSpring);
      });
    }
  }

  @override
  void didUpdateWidget(BalanceScale old) {
    super.didUpdateWidget(old);
    if (old.tiltRadians != widget.tiltRadians) {
      _entryTimer?.cancel();
      if (_reduceMotion) {
        _dragSide = 0;
        _angle.value = _targetTilt;
      } else if (_dragSide == 0) {
        _springTo(_targetTilt, widget.sway ? _liveSpring : _calmSpring);
      }
    }
    if (old.sway != widget.sway) _syncSway();
  }

  /// Stop at a physical boundary and release inward from rest. Correct the
  /// controller itself so re-grabbing and pan motion never inherit overshoot.
  void _enforceAngleBounds() {
    if (_correctingBounds || _angle.value.abs() <= _motionTiltLimit) return;
    _correctingBounds = true;
    try {
      _angle.stop();
      _angle.value = _angle.value.clamp(-_motionTiltLimit, _motionTiltLimit);
      if (_dragSide == 0 && !_reduceMotion) {
        _springTo(
          _targetTilt,
          widget.sway ? _liveSpring : _calmSpring,
          velocity: 0,
          notifySwing: false,
        );
      }
    } finally {
      _correctingBounds = false;
    }
  }

  void _springTo(
    double target,
    SpringDescription spring, {
    double? velocity,
    bool notifySwing = true,
  }) {
    final requestedVelocity = velocity ?? _angle.velocity;
    final safeVelocity = requestedVelocity.isFinite
        ? requestedVelocity.clamp(-_maxAngularVelocity, _maxAngularVelocity)
        : 0.0;
    if (notifySwing && identical(spring, _liveSpring)) widget.onSwing?.call();
    _angle.animateWith(
      SpringSimulation(spring, _angle.value, target, safeVelocity),
    );
  }

  /// 点按：横梁拨向轻的一侧再松手，活弹簧带回 [tiltRadians]。
  /// 入场定时尚未到点时取消它；正在摆也能再拨一次。
  void _pluck() {
    _entryTimer?.cancel();
    final target = _targetTilt;
    final dir = target < 0 ? -1.0 : 1.0;
    _angle.value = target - dir * _entryOffset;
    _springTo(target, _liveSpring);
  }

  void _onDragStart(DragStartDetails details, double width) {
    _entryTimer?.cancel();
    _angle.stop();
    final height = width / kBalanceScaleAspect;
    _dragSide = details.localPosition.dx < width / 2 ? -1 : 1;
    _dragOriginAngle = _angle.value;
    _dragPixels = 0;
    _radPerPixel = height > 0
        ? _entryOffset / (_dragHeightForEntry * height)
        : 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_dragSide == 0) return;
    _dragPixels += details.primaryDelta ?? details.delta.dy;
    _angle.value = (_dragOriginAngle + _dragSide * _dragPixels * _radPerPixel)
        .clamp(-_dragTiltLimit, _dragTiltLimit);
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dragSide == 0) return;
    final vRad = _dragSide * (details.primaryVelocity ?? 0) * _radPerPixel;
    _dragSide = 0;
    _springTo(_targetTilt, _liveSpring, velocity: vRad);
  }

  void _onDragCancel() {
    if (_dragSide == 0) return;
    _dragSide = 0;
    _springTo(_targetTilt, _liveSpring, velocity: 0);
  }

  void _syncSway() {
    final on = widget.sway && !MediaQuery.disableAnimationsOf(context);
    if (on && !_sway.isAnimating) {
      _sway.repeat();
    } else if (!on && _sway.isAnimating) {
      _sway
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _entryTimer?.cancel();
    _angle.dispose();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var w = constraints.maxWidth;
        if (constraints.hasBoundedHeight) {
          w = math.min(w, constraints.maxHeight * kBalanceScaleAspect);
        }
        Widget scale = SizedBox(
          width: w,
          height: w / kBalanceScaleAspect,
          child: AnimatedBuilder(
            animation: Listenable.merge([_angle, _sway]),
            builder: (context, _) => _buildScale(
              context,
              w,
              _angle.value +
                  math.sin(_sway.value * 2 * math.pi) * _swayAmplitude,
              (-_panSwingGain * _angle.velocity).clamp(
                -_panSwingMax,
                _panSwingMax,
              ),
            ),
          ),
        );
        if (widget.sway && !_reduceMotion) {
          scale = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _pluck,
            onVerticalDragStart: (d) => _onDragStart(d, w),
            onVerticalDragUpdate: _onDragUpdate,
            onVerticalDragEnd: _onDragEnd,
            onVerticalDragCancel: _onDragCancel,
            child: scale,
          );
        }
        return Center(child: scale);
      },
    );
  }

  Widget _buildScale(
    BuildContext context,
    double w,
    double angle,
    double panSwing,
  ) {
    final beamW = w * _beamWidth;
    final beamH = beamW / _beamAspect;
    final pivot = Offset(w / 2, w * _pivotY);
    final panW = w * _panWidth;
    final panH = panW / _panAspect;
    final baseW = w * _baseWidth;
    final (leftHook, rightHook) = balanceHookPoints(angle, w);

    Widget img(String asset, double width) => Image.asset(
      asset,
      width: width,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );

    /// 一只吊盘（连同日月和标签）绕挂环摆荡。
    Widget pan(
      Offset hook,
      String orbAsset,
      double share,
      String? caption,
      String? value,
      Color captionColor,
    ) {
      final groupW = panW * 1.4;
      final hookY = panH * _panHook.dy;
      final orbW = panW * (0.22 + 0.30 * share.clamp(0.0, 1.0));
      final rimY = panH * _panRimY;
      return Positioned(
        left: hook.dx - groupW / 2,
        top: hook.dy - hookY,
        width: groupW,
        height: panH + 48,
        child: Transform.rotate(
          angle: panSwing,
          alignment: Alignment.topLeft,
          origin: Offset(groupW / 2, hookY),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (share > 0)
                Positioned(
                  left: (groupW - orbW) / 2,
                  top: rimY - orbW * 0.72,
                  child: img(orbAsset, orbW),
                ),
              Positioned(
                left: (groupW - panW) / 2,
                top: 0,
                child: img(kBalancePanAsset, panW),
              ),
              if (caption != null || value != null)
                Positioned(
                  left: 0,
                  right: 0,
                  top: panH + 4,
                  child: _PanLabel(
                    caption: caption,
                    value: value,
                    color: captionColor,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: pivot.dx - baseW / 2,
          top: pivot.dy - baseW / _baseAspect * _baseTipY + beamH * 0.12,
          child: img(kBalanceBaseAsset, baseW),
        ),
        Positioned(
          left: pivot.dx - beamW / 2,
          top: pivot.dy - beamH / 2,
          child: Transform.rotate(
            angle: angle,
            child: img(kBalanceBeamAsset, beamW),
          ),
        ),
        pan(
          leftHook,
          kBalanceMoonAsset,
          widget.leftShare,
          widget.leftCaption,
          widget.leftValue,
          kBalanceDeficitColor,
        ),
        pan(
          rightHook,
          kBalanceSunAsset,
          widget.rightShare,
          widget.rightCaption,
          widget.rightValue,
          kBalanceSurplusColor,
        ),
      ],
    );
  }
}

class _PanLabel extends StatelessWidget {
  const _PanLabel({
    required this.caption,
    required this.value,
    required this.color,
  });

  final String? caption;
  final String? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (caption != null)
          Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(color: color),
          ),
        if (value != null)
          Text(
            value!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: kBalanceInkColor,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}
