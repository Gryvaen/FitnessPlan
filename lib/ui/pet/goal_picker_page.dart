import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import '../theme/app_theme.dart';
import 'goal_scroll_layout.dart';
import 'goal_theme.dart';

/// 「目标画轴」选择页：水墨画堂中同屏悬挂着维持/减脂/增肌三幅立轴，排布成
/// 一个虚拟圆柱的截面——三幅卷轴始终都在同一屏内、互不遮挡，中央那幅正对
/// 玩家（最大最亮），两侧的随夹角向外倾斜、往圆柱背面收，像绕着一个转轴
/// 排开（而不是叠在中央卷轴后方）。左右滑动时角度连续变化，越过任一端会
/// 循环回另一端（[_wrappedDelta]，周期 3）。手指拖拽实时跟手，松手按拖拽
/// 距离/速度 spring 回中央或切到下一幅；也可直接点击左右卷轴。点进中央那
/// 幅即可查看该目标体系（若与当前所选目标一致，进入真实玩法；否则展示
/// 「尚未开启」占位页——见 [GoalHomeScreen]）。从玩法主页右上角齿轮
/// 图标进入。
const _kGoalOrder = [FitnessGoal.maintain, FitnessGoal.cut, FitnessGoal.bulk];
const _kPeriod = 3.0;

/// 画轴的各层素材（见 tool/picker_assets.py）。三幅共用一个轴框，只有画心
/// 和流苏颜色不同；目标名和标语由代码竖排写在画心右上角的留白里。
const _kAssets = 'assets/goals';
String _artAsset(FitnessGoal g) => '$_kAssets/picker_art_${g.name}.jpg';

/// 整幅挂轴的循环动画（可灵生成：布面起伏、流苏摆动、画里的内容）。首帧
/// 就是静态分层拼出来的样子，所以盖在静态画轴上切换时不会跳。
String? _scrollLoopAsset(FitnessGoal g) =>
    GoalScrollLayout.animated.contains(g.name)
    ? '$_kAssets/picker_scroll_${g.name}.webp'
    : null;
String _tasselAsset(FitnessGoal g) => '$_kAssets/picker_tassel_${g.name}.png';

/// 每幅画轴的印章字：维持「衡」、减脂「卡」、增肌「力」。
String _sealChar(FitnessGoal g) => switch (g) {
  FitnessGoal.maintain => '衡',
  FitnessGoal.cut => '卡',
  FitnessGoal.bulk => '力',
};

/// 印章盖在题字下面；减脂那幅山顶很高（火尾的尾火就在题字下方），印章
/// 改盖在画心右下角。
bool _sealUnderTitle(FitnessGoal g) => g != FitnessGoal.cut;

/// 盖印动画：[reveal] 的最后 20% 从大到小「压」下来。
Widget _stampedSeal(FitnessGoal goal, double size, double reveal) {
  final stamp = ((reveal - 0.8) / 0.2).clamp(0.0, 1.0);
  return Opacity(
    opacity: stamp,
    child: Transform.scale(
      scale: 1 + (1 - Curves.easeOutBack.transform(stamp)) * 0.6,
      child: InkSeal(_sealChar(goal), size: size),
    ),
  );
}

/// 画轴吊绳的颜色。
const _kCordColor = Color(0xFF3B2A1E);

/// 进入页面（路由转场结束后）三幅画轴从卷着的状态依次向下展开：中央那幅
/// 先展开，两侧随后，相邻错开 160ms。每幅的时长跟可灵的展开动画一致（再
/// 多留一点，让动画先停在最后一帧，再换成循环动画或静态图）。
const _kUnrollMs = GoalScrollLayout.unrollMs + 120;
const _kUnrollStaggerMs = 160;

/// 可灵生成的展开动画（卷着 → 完全展开，只播一次），没有时用代码展开。
String? _unrollAsset(FitnessGoal g) =>
    GoalScrollLayout.unrollAnimated.contains(g.name)
    ? '$_kAssets/picker_unroll_${g.name}.webp'
    : null;

/// 题字的飘逸行书（志莽行书，OFL；只裁出「维持减脂增肌」六个字）。
const _kTitleFont = 'ZhiMangXing';

/// 圆柱式轮播：三幅卷轴铺在圆柱朝向用户的前弧面上，而不是组成闭合
/// 的三角柱。中央卷轴正对用户，左右两幅退到约 ±60°；滑动时整组
/// 卷轴沿前弧面连续滚动。
const _kAnglePerStep = math.pi / 3; // 60°
const _kPerspective = 0.0016;

/// 圆柱半径相对「卷轴基准宽度」的倍数：正三边形内切圆半径公式
/// `w / (2·tan(π/n))`（n=3）保证均分时相邻卷轴刚好不重叠，这里再放大
/// 一些换取更明显的空间层次（也是 spec 允许的「如需更大空间可增大半径」）。
const _kRadiusMultiplier = 2.2;
// 轮播跨过前弧面边缘时，卷轴会淡到几乎不可见，再从另一侧出现，
// 让循环看起来像绕过用户身后，而不是瞬移。
const _kMinOpacity = 0.05;

/// 把 `index - page` 换算成周期 [_kPeriod] 下最短的有符号夹角步数，
/// 范围 (-period/2, period/2]——这样左右滑动越过任一端会自然循环到另一端，
/// 而不是停在头尾。
double _wrappedDelta(double index, double page) {
  var d = index - page;
  final half = _kPeriod / 2;
  while (d > half) {
    d -= _kPeriod;
  }
  while (d <= -half) {
    d += _kPeriod;
  }
  return d;
}

class GoalPickerPage extends ConsumerStatefulWidget {
  const GoalPickerPage({super.key});

  @override
  ConsumerState<GoalPickerPage> createState() => _GoalPickerPageState();
}

class _GoalPickerPageState extends ConsumerState<GoalPickerPage>
    with TickerProviderStateMixin {
  /// 连续的「页码」，对 [_kPeriod] 取模后对应 [_kGoalOrder] 下标；非整数表示
  /// 正在两幅之间过渡。拖拽时直接改写，松手后由 [_springController] 驱动着
  /// 弹簧滑向最近的整数。
  late double _page;
  int _settledIndex = 0;
  double? _pendingTarget;

  late final AnimationController _springController;

  /// 单个常驻 ticker 驱动粒子漂浮 + 卷轴呼吸浮动，避免每个粒子/每张卷轴各开
  /// 一个 AnimationController。
  late final AnimationController _ambient;

  /// 新卷轴居中「定格」时短促播放一次的强调动画（缩放回弹），
  /// 呼应「选中反馈」，但不做弹窗或系统 toast。
  late final AnimationController _settlePop;

  /// 进入页面时的画轴展开（三幅共用一条时间线，按下标错开）。
  late final AnimationController _unroll;

  /// 正对玩家的那幅「题字逐字写出 + 盖印」（每次换到新的一幅都重播）。
  late final AnimationController _reveal;

  /// 每幅画轴挂在房梁上的摆动（弧度，正值为顺时针）：轮播滑动时带动，
  /// 松手后像钟摆一样来回几下慢慢停住。三幅吊绳长短略有不同，所以各自的
  /// 节奏不一样，不会整齐划一地摆。由 [_ambient] 每帧推进的阻尼弹簧。
  final _swing = List.filled(_kGoalOrder.length, 0.0);
  final _swingVel = List.filled(_kGoalOrder.length, 0.0);
  static const _swingK = [8.2, 9.4, 8.8];
  double _lastSwingT = 0;
  double? _lastSwingPage;
  final _clock = Stopwatch()..start();
  bool _motionChecked = false;
  Timer? _revealTimer;

  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final activeGoal = ref.read(profileProvider)?.goal;
    final initialIndex = activeGoal == null
        ? 1
        : _kGoalOrder.indexOf(activeGoal);
    _settledIndex = initialIndex;
    _page = initialIndex.toDouble();
    _springController =
        AnimationController(
            vsync: this,
            lowerBound: -100,
            upperBound: 100,
            value: _page,
          )
          ..addListener(() {
            setState(() => _page = _springController.value);
          })
          ..addStatusListener((status) {
            if (status != AnimationStatus.completed) return;
            final target = _pendingTarget;
            if (target == null) return;
            // 定格后把 _page 折回 [0, period) 附近，避免拖拽很久后数值无限
            // 增长；折回值与 target 相差整数个周期，视觉上无缝（_wrappedDelta
            // 只关心 mod period 的结果）。
            final settled = ((target % _kPeriod) + _kPeriod) % _kPeriod;
            final settledIndex = settled.round() % _kGoalOrder.length;
            _springController.value = settled;
            if (settledIndex != _settledIndex) {
              setState(() => _settledIndex = settledIndex);
              _settlePop.forward(from: 0);
              if (!MediaQuery.disableAnimationsOf(context)) {
                _reveal.forward(from: 0);
              }
            }
          });
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..addListener(_stepSwing);
    _settlePop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _unroll = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: _kUnrollMs + _kUnrollStaggerMs * (_kGoalOrder.length - 1),
      ),
    );
    _particles = List.generate(
      12,
      (i) => _Particle.random(math.Random(i * 97 + 13)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      // 系统关闭动画：画轴直接展开好、题字和印章直接显示，什么都不摆。
      _ambient.stop();
      _settlePop.value = 1;
      _unroll.value = 1;
      _reveal.value = 1;
      _swing.fillRange(0, _swing.length, 0);
      _swingVel.fillRange(0, _swingVel.length, 0);
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
    if (!_motionChecked) {
      _motionChecked = true;
      if (!reduce) {
        // 等进页面的转场滑完再展开，否则展开被转场挡住看不见。
        final route = ModalRoute.of(context)?.animation;
        if (route == null || route.isCompleted) {
          _startUnroll();
        } else {
          void onDone(AnimationStatus status) {
            if (status != AnimationStatus.completed) return;
            route.removeStatusListener(onDone);
            if (mounted) _startUnroll();
          }

          route.addStatusListener(onDone);
        }
      }
    }
  }

  @override
  void dispose() {
    _springController.dispose();
    _ambient.dispose();
    _settlePop.dispose();
    _revealTimer?.cancel();
    _unroll.dispose();
    _reveal.dispose();
    super.dispose();
  }

  void _startUnroll() {
    _unroll.forward();
    // 中央那幅展开到八成时开始写字、盖印。
    _revealTimer = Timer(
      Duration(milliseconds: (_kUnrollMs * 0.8).round()),
      () {
        if (mounted && !MediaQuery.disableAnimationsOf(context)) {
          _reveal.forward(from: 0);
        }
      },
    );
  }

  /// 推进挂轴摆动：轮播的速度像风一样推着画轴往反方向荡（惯性），弹簧
  /// 把它拉回，阻尼小，所以会来回荡几下才停。周期约 2 秒，像长绳吊着的
  /// 一幅绢。
  void _stepSwing() {
    final now = _clock.elapsedMicroseconds / 1e6;
    final dt = (now - _lastSwingT).clamp(0.0, 0.05);
    _lastSwingT = now;
    final last = _lastSwingPage ?? _page;
    _lastSwingPage = _page;
    if (dt == 0) return;
    final pageVel = (_page - last) / dt;
    for (var i = 0; i < _swing.length; i++) {
      final acc = -_swingK[i] * _swing[i] - 0.9 * _swingVel[i] - pageVel * 0.42;
      _swingVel[i] += acc * dt;
      _swing[i] = (_swing[i] + _swingVel[i] * dt).clamp(-0.09, 0.09);
    }
  }

  /// 穿堂风：几个不成整数倍的频率叠在一起，时强时弱，不是匀速的来回。
  double _breeze(int index) {
    final t = _clock.elapsedMicroseconds / 1e6;
    final p = index * 1.7;
    return 0.0042 *
        (math.sin(t * 0.83 + p) +
            0.55 * math.sin(t * 1.91 + p * 2) +
            0.3 * math.sin(t * 3.37 + p * 0.5));
  }

  /// 第 [index] 幅的展开进度 0–1：正对玩家的那幅先展开，两侧随后。
  double _unrollOf(int index) {
    final front = _settledIndex;
    final rank = index == front
        ? 0
        : index == (front + 1) % _kGoalOrder.length
        ? 1
        : 2;
    final total = _unroll.duration!.inMilliseconds;
    final start = _kUnrollStaggerMs * rank / total;
    final end = (_kUnrollStaggerMs * rank + _kUnrollMs) / total;
    return Interval(
      start,
      end,
      curve: Curves.easeInOutCubic,
    ).transform(_unroll.value);
  }

  void _springTo(double target, {double velocity = 0}) {
    _pendingTarget = target;
    _springController.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 280, damping: 26),
        _page,
        target,
        velocity,
      ),
    );
  }

  double? _dragSpacingPx;

  void _onDragStart(DragStartDetails details) {
    // 新手势开始时取消上一段 spring，避免旧动画继续覆盖手指当前的位置。
    _springController.stop();
    _pendingTarget = null;
    _springController.value = _page;
  }

  void _onDragUpdate(DragUpdateDetails details, double spacingPx) {
    // 手指向左拖（delta.dx 为负）让卷轴向左滚动，下一幅从右侧进入。
    // 页面坐标与视觉滚动方向相反，因此这里减去手指位移。
    setState(() {
      _page -= details.delta.dx / spacingPx;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final spacingPx = _dragSpacingPx;
    if (spacingPx == null) return;
    final vx = details.velocity.pixelsPerSecond.dx;
    double target;
    if (vx.abs() > 400) {
      target = vx < 0 ? _page.floor() + 1 : _page.ceil() - 1;
    } else {
      target = _page.roundToDouble();
    }
    // _page 与手指位移方向相反，所以 page velocity 也要反向换算。
    _springTo(target, velocity: -vx / spacingPx);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activeGoal = ref.watch(profileProvider)?.goal;
    final frontIndex =
        ((_page.round() % _kGoalOrder.length) + _kGoalOrder.length) %
        _kGoalOrder.length;
    final frontGoal = _kGoalOrder[frontIndex];

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: const Color(0xFFF1E3BC),
        title: Text(
          l10n.petPickerTitle,
          style: const TextStyle(
            color: Color(0xFFF1E3BC),
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1 — 固定不动的水墨画堂背景，不随画轴滑动。中央墙面本身
          // 就是留白，只压一层很薄的暗色，让画轴更突出。
          RepaintBoundary(
            child: Image.asset(
              GoalScrollLayout.animatedHall &&
                      !MediaQuery.disableAnimationsOf(context)
                  ? '$_kAssets/picker_hall.webp'
                  : '$_kAssets/picker_hall.jpg',
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.12),
            ),
          ),
          // 随聚焦目标变色的极淡环境光——「灵气」而非霓虹光效。
          IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.05),
                  radius: 1.0,
                  colors: [
                    frontGoal.accentColor.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Layer 2 — 窗光里缓缓飘起的几粒尘埃，数量克制。
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambient,
              builder: (context, _) => CustomPaint(
                painter: _ParticlePainter(
                  particles: _particles,
                  t: _ambient.value,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          // Layer 3 — 三幅同屏悬挂的立轴，绕虚拟圆柱排开：中央正对玩家、
          // 最大最亮，两侧随夹角向外倾斜、缩小变暗，互不遮挡；循环滑动。
          // 高度拉满整个安全区——信息卡/分页点不再单独占一行，改成浮在
          // 卷轴下方（见 Layer 4），这样卷轴能用到全部竖直空间。
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  // 拖满约 0.55 倍屏宽切换一整幅，手感接近卷轴自身宽度。
                  _dragSpacingPx = w * 0.55;

                  // 卷轴用满这块区域的整段高度（减去顶部给已选徽记预留
                  // 的空间，否则徽记一出现就会把内容顶到底部溢出）；宽度
                  // 严格按画轴素材比例反推。信息卡是浮在卷轴下方的悬浮
                  // 卡片（Layer 4），不再挤占竖直空间。
                  const selectedMarkBudget = 6 + 10.0;
                  final maxCardH = h - selectedMarkBudget;
                  // 细长的立轴：高度留出地杆下面的流苏和已选标记，宽度由
                  // 素材比例决定，两侧画轴并排挂在旁边。
                  var cardH = maxCardH * 0.74;
                  var cardW = cardH * GoalScrollLayout.aspect;
                  // 窄屏时避免两侧卷轴被完全裁掉；正常手机宽度会
                  // 走上面的满高分支。
                  final maxCardW = w * 0.74;
                  if (cardW > maxCardW) {
                    cardW = maxCardW;
                    cardH = cardW / GoalScrollLayout.aspect;
                  }
                  // 前弧面不使用三角形内切圆半径，否则第三张会被推到
                  // 圆柱背面；这里按卷轴宽度控制左右间距。
                  final radius = cardW * 0.6 * _kRadiusMultiplier;
                  // 吊绳从画轴顶一直连到屏幕顶上的房梁（被标题栏挡住的
                  // 那段也画，看不见没关系）。
                  final cordLen =
                      (h - cardH) / 2 + MediaQuery.paddingOf(context).top + 24;

                  // 圆柱背面（|t| 更大）的先画，正对玩家的后画（在最
                  // 上层），避免出现绘制顺序导致的瞬间穿插。
                  final order = List.generate(_kGoalOrder.length, (i) => i)
                    ..sort((a, b) {
                      final ta = _wrappedDelta(a.toDouble(), _page).abs();
                      final tb = _wrappedDelta(b.toDouble(), _page).abs();
                      return tb.compareTo(ta);
                    });
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: _onDragStart,
                    onHorizontalDragUpdate: (d) =>
                        _onDragUpdate(d, _dragSpacingPx!),
                    onHorizontalDragEnd: _onDragEnd,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([
                        _ambient,
                        _settlePop,
                        _unroll,
                        _reveal,
                      ]),
                      builder: (context, _) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final index in order)
                            _buildScrollCard(
                              context,
                              index: index,
                              cardW: cardW,
                              cardH: cardH,
                              radius: radius,
                              cordLen: cordLen,
                              activeGoal: activeGoal,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Layer 4 — 分页点浮在画堂地板上。目标名和标语竖排写在画心里
          // （见 [_GoalScroll]），不需要单独的信息卡，卷轴能拉满整屏高度。
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _kGoalOrder.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _PageDot(active: frontIndex == i),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollCard(
    BuildContext context, {
    required int index,
    required double cardW,
    required double cardH,
    required double radius,
    required double cordLen,
    required FitnessGoal? activeGoal,
  }) {
    final goal = _kGoalOrder[index];
    // t 是前弧面轮播的最短有符号步数（周期 3），越过任一端会自动从另一端
    // 接上；三幅卷轴之间保持圆柱式前弧面角度。
    final t = _wrappedDelta(index.toDouble(), _page);
    final theta = t * _kAnglePerStep;
    final isFront = t.abs() < 0.02;
    // 标记的是「当前选择的策略」（用户档案里的目标），不是「轮播当前转到
    // 谁面前」——哪怕把这幅卷轴滑到一边，只要它是已选策略，横线也要跟着。
    final isSelected = goal == activeGoal;
    // 圆柱前弧面的深度同时控制缩放、呼吸浮动和边缘淡出；到 ±90° 时
    // 卷轴几乎不可见，因此跨过循环边界不会显得像瞬移。
    final depthFactor = (math.cos(theta).clamp(0.0, 1.0)).toDouble();
    final opacity = ui.lerpDouble(_kMinOpacity, 1.0, depthFactor)!;

    // 挂轴摆动：轮播带起的钟摆 + 一阵阵很轻的穿堂风（每幅相位不同）。
    final swing = MediaQuery.disableAnimationsOf(context)
        ? 0.0
        : _swing[index] * (0.5 + depthFactor * 0.5) + _breeze(index);

    final popScale = isFront ? (0.96 + 0.04 * _settlePop.value) : 1.0;
    // 只取圆柱朝向用户的前弧面：x 沿弧线移动，z 只做很小的景深变化。
    // 中央卷轴额外保持最大比例，确保视觉上最近；三张卷轴始终在屏幕这一侧。
    final x = radius * math.sin(theta);
    final z = -radius * 0.34 * math.cos(theta);
    final arcScale = ui.lerpDouble(0.76, 1.0, depthFactor)!;
    final scale = arcScale * popScale;

    return Positioned.fill(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: opacity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 显式写入前弧面坐标，避免链式 translateZ 把卷轴排成
                  // 闭合圆柱；卷轴本身仍绕 Y 轴旋转并保持切线朝向。
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, _kPerspective)
                      ..rotateY(theta)
                      ..setTranslationRaw(x, 0.0, z)
                      ..scaleByDouble(scale, scale, scale, 1),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (isFront) {
                          context.push('/profile/pet/goal/${goal.name}');
                        } else {
                          _springTo(_page + t);
                        }
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (isFront) ...[
                            // 实体投影——比辉光更「压得住」的接触阴影，让中央
                            // 卷轴明确浮在两侧卷轴前面，而不只是「更大更亮」。
                            // 跟着展开的长度往下长：阴影是整块画在盒子下面的，
                            // 画轴还卷着时会从后面透出来。
                            SizedBox(
                              width: cardW * 0.85,
                              height: cardH,
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Container(
                                  width: cardW * 0.85,
                                  height: cardH * 0.94 * _unrollOf(index),
                                  decoration: BoxDecoration(
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.55,
                                        ),
                                        blurRadius: 46,
                                        spreadRadius: -6,
                                        offset: const Offset(0, 18),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                          _GoalScroll(
                            goal: goal,
                            width: cardW,
                            // 缩小的那幅绳子也要够到房梁。
                            cordLen: cordLen / scale,
                            swing: swing,
                            reveal: isFront ? _reveal.value : 1,
                            // 只让正对玩家的那幅动起来，两侧静止省电。
                            animate:
                                isFront &&
                                !MediaQuery.disableAnimationsOf(context),
                            motion: !MediaQuery.disableAnimationsOf(context),
                            unroll: _unrollOf(index),
                            // 流苏约 2 秒摆一个来回；三幅相位错开。
                            swayPhase:
                                _ambient.value * 2 * math.pi * 10 + index,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 已选策略标记：只有用户档案里已选目标对应的那幅才有，
                  // 挂在流苏下方，只在它正对玩家时显现，一滑走就淡出。
                  // 放在 3D 变换之外，保持水平、不随画轴旋转。
                  if (isSelected) ...[
                    SizedBox(height: cardH * 0.2),
                    _SelectedMark(
                      visible: isFront,
                      color: goal.accentColor,
                      width: cardW * 0.5,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 已选策略的印记：一枚小圆牌 + 对勾，呼应卷轴画面里本来就有的朱红印章，
/// 而不是网页式的胶囊标签。[visible] 为 false 时（卷轴滑离焦点）淡出+
/// 缩小，而不是直接消失，避免生硬跳变。
class _SelectedMark extends StatelessWidget {
  const _SelectedMark({
    required this.visible,
    required this.color,
    required this.width,
  });

  final bool visible;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: visible ? 1 : 0,
      child: Align(
        alignment: Alignment.center,
        child: Transform.translate(
          // 画轴素材左右透明边距略有差异，向左做很小的视觉中心校正。
          offset: Offset(-width * 0.08, 0),
          child: Container(
            width: width,
            height: 6,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(99),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.65),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageDot extends StatelessWidget {
  const _PageDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: active ? 18 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: active ? 0.9 : 0.4),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

/// 一粒环境尘埃的静态参数，由固定种子生成，保证跨帧稳定
/// （不是每帧重新随机）。[_ParticlePainter] 按 [t]（0..1 循环）把它换算成
/// 屏幕坐标。
class _Particle {
  const _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.phase,
    required this.sway,
  });

  final double x;
  final double y;
  final double size;
  final double speed;
  final double phase;
  final double sway;

  factory _Particle.random(math.Random r) {
    return _Particle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      size: 1.0 + r.nextDouble() * 1.6,
      speed: 0.35 + r.nextDouble() * 0.5,
      phase: r.nextDouble() * 2 * math.pi,
      sway: 8 + r.nextDouble() * 16,
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.particles, required this.t});

  final List<_Particle> particles;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      // 缓慢向上漂移，越过顶部后从底部循环出现。
      final travel = (p.y - t * p.speed) % 1.0;
      final dy = travel * size.height;
      final sway = math.sin(t * 2 * math.pi * p.speed * 3 + p.phase) * p.sway;
      final dx = (p.x * size.width + sway).clamp(0.0, size.width);
      final fade = (math.sin(travel * math.pi)).clamp(0.0, 1.0);
      // 暖白色，像窗光里的浮尘。
      final paint = Paint()
        ..color = const Color(0xFFF3E6C8).withValues(alpha: 0.35 * fade);
      canvas.drawCircle(Offset(dx, dy), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) =>
      oldDelegate.t != t;
}

/// 一幅挂轴：两根吊绳从房梁垂下，系在天杆两端的环上；轴上是画心（正对
/// 玩家时播放循环动画，有的话）、竖排题字和印章、轴框、地杆和两条流苏。
///
/// - [unroll] 0–1：从上往下展开，画心和绫随着露出来，地杆和流苏跟着往下走；
/// - [swing]：整幅绕房梁上的吊点摆动的角度（弧度）；
/// - [swayPhase]：流苏自己的摆动相位，叠加在 [swing] 上（流苏比画轴慢半拍）；
/// - [reveal] 0–1：题字逐字写出、最后盖印。
class _GoalScroll extends StatelessWidget {
  const _GoalScroll({
    required this.goal,
    required this.width,
    required this.cordLen,
    required this.animate,
    required this.motion,
    required this.unroll,
    required this.swing,
    required this.swayPhase,
    required this.reveal,
  });

  final FitnessGoal goal;
  final double width;

  /// 吊绳长度：从天杆的环往上到房梁。
  final double cordLen;

  /// 播放整幅挂轴的循环动画（有的话；展开完才开始）。
  final bool animate;

  /// 系统没关动画：展开时可以播可灵的展开动画。
  final bool motion;
  final double unroll;
  final double swing;
  final double swayPhase;
  final double reveal;

  @override
  Widget build(BuildContext context) {
    const layout = GoalScrollLayout.window;
    final height = width / GoalScrollLayout.aspect;
    final bodyH = height * GoalScrollLayout.rodTop;
    final rodH = height - bodyH;
    // 一开始整幅卷在地杆上、紧贴着天杆，展开时地杆带着卷往下走。
    final shownBodyH = ui.lerpDouble(height * 0.022, bodyH, unroll)!;
    // 还卷着的部分让地杆看起来更粗（像一卷绢），展开完恢复原样。
    final rollBulk = 1 + (1 - unroll) * 0.9;

    final win = Rect.fromLTRB(
      layout.left * width,
      layout.top * height,
      layout.right * width,
      layout.bottom * height,
    );

    // 正对玩家、已经展开完、有动画：整幅挂轴换成可灵的循环动画，盖在
    // 静态分层上（静态的留在下面，动画解出第一帧前也不会空一下）。
    final loop = animate && unroll >= 1 ? _scrollLoopAsset(goal) : null;
    // 展开过程中：整幅由可灵的展开动画来画（首帧就是卷着的样子，末帧就是
    // 展开好的静态图），代码分层先藏起来。
    final unrolling = motion && unroll > 0 && unroll < 1
        ? _unrollAsset(goal)
        : null;
    final clip = unrolling ?? loop;

    // 题字和印章：静态时画在画心里（随展开露出）；播放动画时要叠在动画
    // 上面，否则会被盖住。
    List<Widget> lettering(double windowBottom) => [
      Positioned.fromRect(
        rect: win,
        child: _ScrollTitle(goal: goal, windowWidth: win.width, reveal: reveal),
      ),
      if (!_sealUnderTitle(goal))
        Positioned(
          right: width - win.right + win.width * 0.07,
          bottom: windowBottom - win.bottom + win.width * 0.07,
          child: _stampedSeal(goal, win.width * 0.13, reveal),
        ),
    ];

    final body = SizedBox(
      width: width,
      height: bodyH,
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: win,
            child: Image.asset(_artAsset(goal), fit: BoxFit.cover),
          ),
          if (loop == null) ...lettering(bodyH),
          Positioned.fill(
            child: Image.asset('$_kAssets/picker_frame.png', fit: BoxFit.fill),
          ),
        ],
      ),
    );

    final tasselH = height * 0.16;
    final tasselW = tasselH * GoalScrollLayout.tasselAspect;
    // 挂在地杆两端的轴头上（轴头在杆端和绫边之间）。
    final capInset =
        (GoalScrollLayout.silkLeft - GoalScrollLayout.rodLeft) / 2 * width;
    Widget tassel(double centerX, double phase) => Positioned(
      left: centerX - tasselW / 2,
      top: shownBodyH + rodH * 0.55,
      width: tasselW,
      height: tasselH,
      child: Transform.rotate(
        // 自己的轻摆，再加上画轴摆动的反向滞后：画轴往一边荡，流苏
        // 先留在原地，看起来就是被带着甩起来。
        angle: math.sin(swayPhase + phase) * 0.05 - swing * 1.6,
        alignment: Alignment.topCenter,
        child: Image.asset(_tasselAsset(goal), fit: BoxFit.contain),
      ),
    );

    final rings = [
      Offset(
        GoalScrollLayout.ringLeft * width,
        GoalScrollLayout.ringY * height,
      ),
      Offset(
        GoalScrollLayout.ringRight * width,
        GoalScrollLayout.ringY * height,
      ),
    ];

    return Transform.rotate(
      // 绕房梁上的吊点摆：吊点在画轴顶部正上方 [cordLen] 处。
      angle: swing,
      alignment: Alignment.topCenter,
      origin: Offset(0, -cordLen),
      // 摆的同时绕吊绳轻轻扭一点，看起来是一幅有厚度的绢在空中荡。
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(swing * 1.8),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _CordPainter(rings: rings, length: cordLen),
                ),
              ),
              if (unrolling == null)
                Positioned(
                  left: 0,
                  top: 0,
                  width: width,
                  height: shownBodyH,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      minHeight: bodyH,
                      maxHeight: bodyH,
                      child: body,
                    ),
                  ),
                ),
              // 动画里有自己的流苏，播放时不再画代码流苏。
              if (clip == null) ...[
                tassel(GoalScrollLayout.rodLeft * width + capInset, 0),
                tassel(GoalScrollLayout.rodRight * width - capInset, 0.9),
              ],
              if (unrolling == null)
                Positioned(
                  left: 0,
                  top: shownBodyH - rodH * (rollBulk - 1) / 2,
                  width: width,
                  height: rodH * rollBulk,
                  child: Image.asset(
                    '$_kAssets/picker_rod.png',
                    fit: BoxFit.fill,
                  ),
                ),
              if (clip != null) ...[
                Positioned.fromRect(
                  rect: Rect.fromLTRB(
                    GoalScrollLayout.loopRect.left * width,
                    GoalScrollLayout.loopRect.top * height,
                    GoalScrollLayout.loopRect.right * width,
                    GoalScrollLayout.loopRect.bottom * height,
                  ),
                  child: Image.asset(
                    clip,
                    fit: BoxFit.fill,
                    // 展开动画的最后一帧和循环动画的首帧是同一张，切换时
                    // 留着上一张，不会闪空。
                    gaplessPlayback: true,
                  ),
                ),
                ...lettering(height),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 两根从天杆的环直上房梁的细绳。
class _CordPainter extends CustomPainter {
  const _CordPainter({required this.rings, required this.length});

  final List<Offset> rings;
  final double length;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _kCordColor.withValues(alpha: 0.85)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (final r in rings) {
      canvas.drawLine(r, Offset(r.dx, r.dy - length), paint);
    }
  }

  @override
  bool shouldRepaint(_CordPainter old) =>
      old.length != length || old.rings != rings;
}

/// 画心右上角的竖排题字：目标名（飘逸的行书）+ 印章（见 [_sealUnderTitle]）。
/// 中文逐字竖排；其他语言整行转 90° 竖着放、用 App 字体（行书只裁了这六个
/// 汉字）。[reveal] 0–1 时一个字一个字写出来（像毛笔落墨），最后印章「盖」
/// 下去。
class _ScrollTitle extends StatelessWidget {
  const _ScrollTitle({
    required this.goal,
    required this.windowWidth,
    required this.reveal,
  });

  final FitnessGoal goal;
  final double windowWidth;
  final double reveal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final vertical = Localizations.localeOf(context).languageCode == 'zh';
    final color = Color.lerp(goal.accentColor, const Color(0xFF1B2A24), 0.3);
    final title = goal.label(l10n);

    // 写字占时间线的前 80%，按字数均分；最后 20% 盖印。
    final glyphs = vertical ? title.characters.length : 1;
    double inkOf(int i) => (reveal / 0.8 * glyphs - i).clamp(0.0, 1.0);

    final Widget titleColumn;
    if (vertical) {
      final style = TextStyle(
        fontFamily: _kTitleFont,
        fontSize: windowWidth * 0.27,
        height: 1.0,
        color: color,
      );
      final chars = title.characters.toList();
      titleColumn = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < chars.length; i++)
            Opacity(
              opacity: inkOf(i),
              child: Text(chars[i], style: style),
            ),
        ],
      );
    } else {
      titleColumn = Opacity(
        opacity: inkOf(0),
        child: RotatedBox(
          quarterTurns: 1,
          child: Text(
            title,
            style: TextStyle(
              fontFamily: AppTheme.displayFontFamily,
              fontSize: windowWidth * 0.16,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        top: windowWidth * 0.07,
        right: windowWidth * 0.07,
      ),
      child: Align(
        alignment: Alignment.topRight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            titleColumn,
            if (_sealUnderTitle(goal)) ...[
              SizedBox(height: windowWidth * 0.05),
              _stampedSeal(goal, windowWidth * 0.15, reveal),
            ],
          ],
        ),
      ),
    );
  }
}
