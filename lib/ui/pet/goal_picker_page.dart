import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import '../theme/app_theme.dart';
import 'goal_scroll_layout.dart';
import 'goal_theme.dart';

/// 「目标画轴」选择页：水墨画堂的房梁上，用两根吊绳挂着一幅立轴——维持、
/// 减脂、增肌一次只挂一幅。左右滑动时，当前这幅卷起收走，下一幅再展开出来
/// （可灵生成的卷起 / 展开动画）；挂着的时候整幅都在动（布面、流苏、画里
/// 的内容），被手势带着像钟摆一样荡。目标名横写在天头上，盖一方印。点画轴
/// 进入该目标的玩法（若与当前所选目标不同，展示「尚未开启」页——见
/// [GoalHomeScreen]）。从玩法主页右上角齿轮图标进入。
const _kGoalOrder = [FitnessGoal.maintain, FitnessGoal.cut, FitnessGoal.bulk];

/// 画轴的各层素材（见 tool/picker_assets.py）。三幅共用一个轴框，只有画心
/// 和流苏颜色不同。
const _kAssets = 'assets/goals';
String _artAsset(FitnessGoal g) => '$_kAssets/picker_art_${g.name}.jpg';
String _tasselAsset(FitnessGoal g) => '$_kAssets/picker_tassel_${g.name}.png';

/// 挂着时的整幅循环动画（布面起伏、流苏摆动、画里的内容）。首帧就是静态
/// 分层拼出来的样子，所以盖在静态画轴上切换时不会跳。
String? _loopAsset(FitnessGoal g) => GoalScrollLayout.animated.contains(g.name)
    ? '$_kAssets/picker_scroll_${g.name}.webp'
    : null;

/// 展开动画（卷着 → 完全展开）和卷起动画（反过来），都只播一次。
String? _unrollAsset(FitnessGoal g) =>
    GoalScrollLayout.unrollAnimated.contains(g.name)
    ? '$_kAssets/picker_unroll_${g.name}.webp'
    : null;
String? _rollupAsset(FitnessGoal g) =>
    GoalScrollLayout.unrollAnimated.contains(g.name)
    ? '$_kAssets/picker_rollup_${g.name}.webp'
    : null;

/// 每幅画轴的印章字：维持「衡」、减脂「卡」、增肌「力」。
String _sealChar(FitnessGoal g) => switch (g) {
  FitnessGoal.maintain => '衡',
  FitnessGoal.cut => '卡',
  FitnessGoal.bulk => '力',
};

/// 题字的飘逸行书（志莽行书，OFL；只裁出「维持减脂增肌」六个字）。
const _kTitleFont = 'ZhiMangXing';

/// 画轴吊绳的颜色。
const _kCordColor = Color(0xFF3B2A1E);

/// 展开 / 卷起的时长：跟可灵动画一致，再多留一点，让动画先停在最后一帧，
/// 再换成下一段。
const _kUnrollMs = GoalScrollLayout.unrollMs + 120;
const _kRollupMs = GoalScrollLayout.rollupMs + 80;

/// 拖动时画轴跟手横移的最大距离（有阻尼）。
const _kMaxDrag = 40.0;

enum _Phase {
  /// 卷着挂在房梁上（进页面、转场还没结束时）。
  rolled,
  unrolling,
  showing,
  rollingUp,
}

class GoalPickerPage extends ConsumerStatefulWidget {
  const GoalPickerPage({super.key});

  @override
  ConsumerState<GoalPickerPage> createState() => _GoalPickerPageState();
}

class _GoalPickerPageState extends ConsumerState<GoalPickerPage>
    with TickerProviderStateMixin {
  late int _index;
  _Phase _phase = _Phase.rolled;

  /// 卷起后要换到的那一幅（-1 / +1）。
  int _pendingStep = 0;

  /// 每次展开 / 卷起换一个 key，让只播一次的动画从头播。
  int _clipRun = 0;

  /// 当前画轴的展开进度 0–1（展开时往 1 走，卷起时往 0 走）。
  late final AnimationController _roll;

  /// 「题字逐字写出 + 盖印」。
  late final AnimationController _reveal;

  /// 驱动摆动的常驻节拍（每帧推进弹簧）。
  late final AnimationController _ambient;

  /// 松手后画轴弹回原位。
  late final AnimationController _snapBack;
  double _snapFrom = 0;

  /// 手指拖动的原始距离，和画轴实际跟手的横移（有阻尼）。
  double _dragRaw = 0;
  double _dragDx = 0;

  /// 画轴挂在房梁上的摆动（弧度，正值为顺时针）：拖动时被带着荡，松手后
  /// 像钟摆一样来回几下慢慢停住；切换时再给一下冲量。
  double _swing = 0;
  double _swingVel = 0;
  double _lastSwingT = 0;
  double _lastDragDx = 0;
  final _clock = Stopwatch()..start();

  bool _motionChecked = false;
  Timer? _revealTimer;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  FitnessGoal get _goal => _kGoalOrder[_index];

  @override
  void initState() {
    super.initState();
    final activeGoal = ref.read(profileProvider)?.goal;
    _index = activeGoal == null ? 1 : _kGoalOrder.indexOf(activeGoal);
    _roll = AnimationController(vsync: this)..addStatusListener(_onRollStatus);
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..addListener(_stepSwing);
    _snapBack =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 320),
        )..addListener(() {
          final t = Curves.easeOutBack.transform(_snapBack.value);
          setState(() => _dragDx = _snapFrom * (1 - t));
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion) {
      // 系统关闭动画：画轴直接展开好、题字和印章直接显示，什么都不摆。
      _ambient.stop();
      _revealTimer?.cancel();
      _roll.value = 1;
      _reveal.value = 1;
      _phase = _Phase.showing;
      _swing = _swingVel = 0;
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
    if (!_motionChecked) {
      _motionChecked = true;
      if (!_reduceMotion) {
        // 等进页面的转场滑完再展开，否则展开被转场挡住看不见。
        final route = ModalRoute.of(context)?.animation;
        if (route == null || route.isCompleted) {
          _unroll();
        } else {
          void onDone(AnimationStatus status) {
            if (status != AnimationStatus.completed) return;
            route.removeStatusListener(onDone);
            if (mounted) _unroll();
          }

          route.addStatusListener(onDone);
        }
      }
    }
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _roll.dispose();
    _reveal.dispose();
    _ambient.dispose();
    _snapBack.dispose();
    super.dispose();
  }

  /// 当前这幅从卷着展开；展开到八成时开始写字、盖印。
  void _unroll() {
    setState(() {
      _phase = _Phase.unrolling;
      _clipRun++;
    });
    _reveal.value = 0;
    _roll.duration = const Duration(milliseconds: _kUnrollMs);
    _roll.forward(from: 0);
    _revealTimer?.cancel();
    _revealTimer = Timer(
      Duration(milliseconds: (_kUnrollMs * 0.8).round()),
      () {
        if (mounted && !_reduceMotion) _reveal.forward(from: 0);
      },
    );
  }

  void _onRollStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _phase == _Phase.unrolling) {
      setState(() => _phase = _Phase.showing);
    } else if (status == AnimationStatus.dismissed &&
        _phase == _Phase.rollingUp) {
      // 卷好了：换成下一幅，再展开。
      _index = (_index + _pendingStep) % _kGoalOrder.length;
      if (_index < 0) _index += _kGoalOrder.length;
      _unroll();
    }
  }

  /// 换到相邻的一幅（[step] = +1 下一幅，-1 上一幅）：先卷起，再展开。
  void _switchBy(int step) {
    if (_phase != _Phase.showing) return;
    if (_reduceMotion) {
      setState(() {
        _index = (_index + step) % _kGoalOrder.length;
        if (_index < 0) _index += _kGoalOrder.length;
      });
      return;
    }
    _revealTimer?.cancel();
    // 收画的人往上一提：给摆动一下冲量。
    _swingVel += 0.18 * step;
    setState(() {
      _pendingStep = step;
      _phase = _Phase.rollingUp;
      _clipRun++;
    });
    _roll.duration = const Duration(milliseconds: _kRollupMs);
    _roll.reverse(from: 1);
  }

  void _switchTo(int index) {
    if (index == _index) return;
    final n = _kGoalOrder.length;
    final forward = (index - _index + n) % n;
    _switchBy(forward == 1 ? 1 : -1);
  }

  void _onDragStart(DragStartDetails details) {
    _snapBack.stop();
    _dragRaw = _dragDx;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_phase != _Phase.showing) return;
    _dragRaw += details.delta.dx;
    // 有阻尼的跟手：越拖越拖不动，最多 [_kMaxDrag]。
    final dx = _kMaxDrag * _tanh(_dragRaw / (_kMaxDrag * 3));
    setState(() => _dragDx = dx);
  }

  void _onDragEnd(DragEndDetails details, double width) {
    final vx = details.velocity.pixelsPerSecond.dx;
    final far = _dragRaw.abs() > width * 0.25;
    final fast = vx.abs() > 500;
    if (_phase == _Phase.showing && (far || fast)) {
      // 手指往左划 → 下一幅；往右划 → 上一幅。
      final dir = fast ? vx : _dragRaw;
      _switchBy(dir < 0 ? 1 : -1);
    }
    _dragRaw = 0;
    _snapFrom = _dragDx;
    _snapBack.forward(from: 0);
  }

  static double _tanh(double x) {
    final e = math.exp(2 * x);
    return (e - 1) / (e + 1);
  }

  /// 推进挂轴摆动：拖动的速度推着画轴往反方向荡（惯性），弹簧把它拉回，
  /// 阻尼小，所以会来回荡几下才停。周期约 2 秒，像长绳吊着的一幅绢。
  void _stepSwing() {
    final now = _clock.elapsedMicroseconds / 1e6;
    final dt = (now - _lastSwingT).clamp(0.0, 0.05);
    _lastSwingT = now;
    if (dt == 0) return;
    final dragVel = (_dragDx - _lastDragDx) / dt;
    _lastDragDx = _dragDx;
    final acc = -9 * _swing - 0.9 * _swingVel - dragVel * 0.004;
    _swingVel += acc * dt;
    _swing = (_swing + _swingVel * dt).clamp(-0.09, 0.09);
  }

  /// 穿堂风：几个不成整数倍的频率叠在一起，时强时弱，不是匀速的来回。
  double _breeze() {
    final t = _clock.elapsedMicroseconds / 1e6;
    return 0.0042 *
        (math.sin(t * 0.83) +
            0.55 * math.sin(t * 1.91 + 1.2) +
            0.3 * math.sin(t * 3.37 + 0.4));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activeGoal = ref.watch(profileProvider)?.goal;
    final goal = _goal;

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
          // 水墨画堂背景（香炉的烟、竹影、纱帘在动），中央墙面本身就是
          // 留白，只压一层很薄的暗色，让画轴更突出。
          RepaintBoundary(
            child: Image.asset(
              GoalScrollLayout.animatedHall && !_reduceMotion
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
          // 随当前目标变色的极淡环境光。
          IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.05),
                  radius: 1.0,
                  colors: [
                    goal.accentColor.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                // 一次只挂一幅：高度留出地杆下面的流苏、已选标记和分页点。
                var cardH = h * 0.72;
                var cardW = cardH * GoalScrollLayout.aspect;
                if (cardW > w * 0.62) {
                  cardW = w * 0.62;
                  cardH = cardW / GoalScrollLayout.aspect;
                }
                final top = h * 0.03;
                // 吊绳从画轴顶一直连到屏幕顶上的房梁（被标题栏挡住的那段
                // 也画，看不见没关系）。
                final cordLen = top + MediaQuery.paddingOf(context).top + 24;
                final swing = _reduceMotion ? 0.0 : _swing + _breeze();

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: _onDragStart,
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: (d) => _onDragEnd(d, w),
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_ambient, _roll, _reveal]),
                    builder: (context, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: (w - cardW) / 2 + _dragDx,
                          top: top,
                          width: cardW,
                          height: cardH,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _phase == _Phase.showing
                                ? () => context.push(
                                    '/profile/pet/goal/${goal.name}',
                                  )
                                : null,
                            child: _GoalScroll(
                              key: ValueKey('scroll-${goal.name}'),
                              goal: goal,
                              width: cardW,
                              cordLen: cordLen,
                              phase: _phase,
                              clipRun: _clipRun,
                              motion: !_reduceMotion,
                              unroll: _rollProgress(),
                              swing: swing,
                              swayPhase: _ambient.value * 2 * math.pi * 10,
                              reveal: _reveal.value,
                            ),
                          ),
                        ),
                        // 已选策略标记：只有当前这幅就是用户已选的目标时才有，
                        // 挂在流苏下方。
                        Positioned(
                          left: 0,
                          right: 0,
                          top: top + cardH * 1.2,
                          child: _SelectedMark(
                            visible:
                                goal == activeGoal && _phase == _Phase.showing,
                            color: goal.accentColor,
                            width: cardW * 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // 分页点浮在画堂地板上；点一下也能换到那一幅。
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
                    for (var i = 0; i < _kGoalOrder.length; i++)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _switchTo(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: _PageDot(active: _index == i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 代码版展开 / 卷起用的进度：展开时缓出，卷起时缓入。
  double _rollProgress() {
    final v = _roll.value;
    return switch (_phase) {
      _Phase.rolled => 0,
      _Phase.showing => 1,
      _Phase.unrolling => Curves.easeInOutCubic.transform(v),
      _Phase.rollingUp => Curves.easeInOutCubic.transform(v),
    };
  }
}

/// 已选策略的印记：一道目标色的横条。[visible] 为 false 时淡出。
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

/// 一幅挂轴：两根吊绳从房梁垂下，系在天杆两端的环上；轴上是画心、轴框、
/// 地杆、两条流苏，天头上横写目标名并盖印。
///
/// - [phase] 决定画法：展开 / 卷起时播可灵的一次性动画，挂着时播整幅循环
///   动画；没有动画（或系统关闭动画）时用静态分层，按 [unroll] 0–1 展开；
/// - [swing]：整幅绕房梁上的吊点摆动的角度（弧度）；
/// - [swayPhase]：代码流苏自己的摆动相位（只在没有动画时用）；
/// - [reveal] 0–1：题字逐字写出、最后盖印。
class _GoalScroll extends StatelessWidget {
  const _GoalScroll({
    super.key,
    required this.goal,
    required this.width,
    required this.cordLen,
    required this.phase,
    required this.clipRun,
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
  final _Phase phase;

  /// 每次展开 / 卷起递增：一次性动画按它换 key，从头播。
  final int clipRun;

  /// 系统没关动画。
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
    // 卷着时整幅卷在地杆上、紧贴着天杆；展开时地杆带着卷往下走。
    final shownBodyH = ui.lerpDouble(height * 0.022, bodyH, unroll)!;
    // 还卷着的部分让地杆看起来更粗（像一卷绢）。
    final rollBulk = 1 + (1 - unroll) * 0.9;

    final win = Rect.fromLTRB(
      layout.left * width,
      layout.top * height,
      layout.right * width,
      layout.bottom * height,
    );

    final clip = !motion
        ? null
        : switch (phase) {
            _Phase.unrolling => _unrollAsset(goal),
            _Phase.rollingUp => _rollupAsset(goal),
            _Phase.showing => _loopAsset(goal),
            _Phase.rolled => null,
          };

    // 天头上的题字：天杆下沿到画心上沿之间，夹在两条惊燕带中间。卷起时
    // 天头最后才卷进去，所以题字随展开进度淡出。
    final title = Positioned(
      left: width * 0.25,
      right: width * 0.25,
      top: height * 0.028,
      height: win.top - height * 0.028,
      child: Opacity(
        opacity: phase == _Phase.rollingUp
            ? (unroll / 0.35).clamp(0.0, 1.0)
            : 1,
        child: _TianTouTitle(goal: goal, reveal: reveal),
      ),
    );

    final body = SizedBox(
      width: width,
      height: bodyH,
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: win,
            child: Image.asset(_artAsset(goal), fit: BoxFit.cover),
          ),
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
              if (clip == null || phase == _Phase.showing) ...[
                // 静态分层。挂着播循环动画时也留在下面：动画解出第一帧前
                // 不会空一下（两者第一帧相同）。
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
                if (clip == null) ...[
                  tassel(GoalScrollLayout.rodLeft * width + capInset, 0),
                  tassel(GoalScrollLayout.rodRight * width - capInset, 0.9),
                ],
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
              ],
              if (clip != null)
                Positioned.fromRect(
                  rect: Rect.fromLTRB(
                    GoalScrollLayout.loopRect.left * width,
                    GoalScrollLayout.loopRect.top * height,
                    GoalScrollLayout.loopRect.right * width,
                    GoalScrollLayout.loopRect.bottom * height,
                  ),
                  child: Image.asset(
                    clip,
                    // 一次性动画每次都要从头播。
                    key: ValueKey('$clip#$clipRun'),
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                  ),
                ),
              title,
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

/// 天头上横写的目标名（飘逸的行书）+ 右下角一方印。中文逐字写出（像毛笔
/// 落墨），最后印章「盖」下去；其他语言用 App 字体整行淡入（行书只裁了
/// 这六个汉字）。
class _TianTouTitle extends StatelessWidget {
  const _TianTouTitle({required this.goal, required this.reveal});

  final FitnessGoal goal;
  final double reveal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final color = Color.lerp(goal.accentColor, const Color(0xFF1B2A24), 0.35);
    final title = goal.label(l10n);

    return LayoutBuilder(
      builder: (context, c) {
        final chars = zh ? title.characters.toList() : [title];
        // 写字占时间线的前 80%，按字数均分；最后 20% 盖印。
        double inkOf(int i) =>
            (reveal / 0.8 * chars.length - i).clamp(0.0, 1.0);
        final fontSize = zh
            ? math.min(c.maxHeight * 0.5, c.maxWidth / 2.8)
            : math.min(c.maxHeight * 0.3, c.maxWidth / 5);
        final style = TextStyle(
          fontFamily: zh ? _kTitleFont : AppTheme.displayFontFamily,
          fontSize: fontSize,
          height: 1.0,
          fontWeight: zh ? FontWeight.w400 : FontWeight.w600,
          color: color,
        );
        final stamp = ((reveal - 0.8) / 0.2).clamp(0.0, 1.0);
        return Center(
          // 字数多的语言 / 窄屏时整体缩小，不溢出天头。
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < chars.length; i++)
                  Opacity(
                    opacity: inkOf(i),
                    child: Text(chars[i], style: style),
                  ),
                SizedBox(width: fontSize * 0.12),
                Opacity(
                  opacity: stamp,
                  child: Transform.scale(
                    // 从大到小「压」下来。
                    scale: 1 + (1 - Curves.easeOutBack.transform(stamp)) * 0.6,
                    child: InkSeal(_sealChar(goal), size: fontSize * 0.42),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
