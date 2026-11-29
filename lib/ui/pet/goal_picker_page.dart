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
import '../profile/goal_switch.dart';
import 'goal_scroll_layout.dart';
import 'goal_theme.dart';
import 'pet_sound_toggle.dart';
import 'scroll_clip_player.dart';

/// 「目标画轴」选择页：水墨画堂的房梁上，用吊绳并排挂着维持、减脂、增肌
/// 三幅立轴。进页面时三幅一起展开（可灵生成的展开动画），目标名横写在
/// 天头上并盖印。左右滑动是系统自带的翻页手感（跟手、惯性、吸附、到头
/// 回弹），正中那幅整幅在动（布面、流苏、画里的内容），两侧略小略暗；
/// 画轴只被滑动带着轻轻晃一下，不会来回荡。点两侧的画轴翻到那一幅，点正中
/// 那幅进入该目标的玩法（若与当前所选目标不同，先就地确认切换，取消则
/// 留在这里）。进玩法用 go，返回直接回「我的」。从玩法主页右上角齿轮图标
/// 进入。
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

/// 展开动画（卷着 → 完全展开，只播一次；由 [ScrollClipPlayer] 播）。
/// 声音（可灵原片里的，见 tool/picker_assets.py）。
String? _unrollSound(FitnessGoal g) =>
    GoalScrollLayout.unrollAnimated.contains(g.name)
    ? '$_kAssets/picker_unroll_${g.name}.m4a'
    : null;
const _kTapSound = '$_kAssets/picker_tap.m4a';
const _kHallSound = '$_kAssets/picker_hall.m4a';

String? _unrollAsset(FitnessGoal g) =>
    GoalScrollLayout.unrollAnimated.contains(g.name)
    ? '$_kAssets/picker_unroll_${g.name}.webp'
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

/// 展开的时长：跟可灵动画一致，再多留一点，让动画先停在最后一帧再换成
/// 循环动画或静态图。三幅一起展开，只错开一点点，不那么机械。
const _kUnrollMs = GoalScrollLayout.unrollMs + 120;
const _kUnrollStaggerMs = 60;

/// 转场结束后最多等展开动画解码多久；超时就改用代码画的展开。
const _kClipWaitMs = 500;

/// 每页占屏宽的比例：正中那幅两边各露出左右两幅的一半左右，三幅同时可见。
const _kViewport = 0.46;

/// 两侧画轴最多缩小 / 压暗多少（离正中一整页时）。
const _kSideScale = 0.9;
const _kSideDim = 0.22;

/// 摆动上限（弧度，约 1°）：只是被滑动带着轻轻晃一下。
const _kMaxSwing = 0.02;

enum _Phase {
  /// 卷着挂在房梁上（进页面、转场还没结束时）。
  rolled,
  unrolling,
  showing,
}

class GoalPickerPage extends ConsumerStatefulWidget {
  const GoalPickerPage({super.key});

  @override
  ConsumerState<GoalPickerPage> createState() => _GoalPickerPageState();
}

class _GoalPickerPageState extends ConsumerState<GoalPickerPage>
    with TickerProviderStateMixin {
  late final PageController _pages;
  late int _initial;
  _Phase _phase = _Phase.rolled;

  /// 三幅的展开动画播放器；为空时（没素材、超时、关闭动画）用代码画的
  /// 展开。
  Map<FitnessGoal, ScrollClipPlayer> _clips = const {};
  bool _clipsReady = false;
  bool _routeDone = false;
  bool _started = false;
  Timer? _clipWait;

  /// 展开进度（三幅共用一条时间线，按 [_kUnrollStaggerMs] 错开一点）。
  late final AnimationController _roll;

  /// 「题字逐字写出 + 盖印」，只在进页面时写一次。
  late final AnimationController _reveal;

  /// 驱动摆动的常驻节拍（每帧推进弹簧）。
  late final AnimationController _ambient;

  /// 被翻页带着的轻微摆动（弧度）：阻尼很大，晃一下就平稳停住，不来回荡。
  double _swing = 0;
  double _swingVel = 0;
  double _lastSwingT = 0;
  double? _lastPage;
  final _clock = Stopwatch()..start();

  bool _motionChecked = false;
  Timer? _revealTimer;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  double get _page => _pages.hasClients && _pages.position.haveDimensions
      ? _pages.page ?? _initial.toDouble()
      : _initial.toDouble();

  @override
  void initState() {
    super.initState();
    final activeGoal = ref.read(profileProvider)?.goal;
    _initial = activeGoal == null ? 1 : _kGoalOrder.indexOf(activeGoal);
    _pages = PageController(
      initialPage: _initial,
      viewportFraction: _kViewport,
    );
    _roll =
        AnimationController(
          vsync: this,
          duration: const Duration(
            milliseconds: _kUnrollMs + _kUnrollStaggerMs * 2,
          ),
        )..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            setState(() {
              _phase = _Phase.showing;
              // 展开动画播完了，放掉解好的帧。
              _disposeClips();
            });
          }
        });
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..addListener(_stepSwing);
    // dispose 里不能再用 ref。
    _sound = ref.read(petSoundProvider);
    _sound.loop(_kHallSound);
    _lifecycle = AppLifecycleListener(
      onHide: _sound.stopLoop,
      onShow: () => _sound.loop(_kHallSound),
    );
  }

  late final PetSound _sound;
  late final AppLifecycleListener _lifecycle;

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
        _loadClips();
        // 等进页面的转场滑完再展开，否则展开被转场挡住看不见。
        final route = ModalRoute.of(context)?.animation;
        if (route == null || route.isCompleted) {
          _onRouteDone();
        } else {
          void onDone(AnimationStatus status) {
            if (status != AnimationStatus.completed) return;
            route.removeStatusListener(onDone);
            if (mounted) _onRouteDone();
          }

          route.addStatusListener(onDone);
        }
      }
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _sound.stopLoop();
    _revealTimer?.cancel();
    _clipWait?.cancel();
    _disposeClips();
    _pages.dispose();
    _roll.dispose();
    _reveal.dispose();
    _ambient.dispose();
    super.dispose();
  }

  /// 转场期间就开始解码三幅的展开动画（每次进页面都从第一帧播）。
  void _loadClips() {
    final clips = {
      for (final g in _kGoalOrder)
        if (_unrollAsset(g) case final asset?) g: ScrollClipPlayer(asset),
    };
    if (clips.isEmpty) return;
    _clips = clips;
    Future.wait([for (final c in clips.values) c.load()]).then(
      (_) {
        if (!mounted || !identical(_clips, clips)) return;
        _clipsReady = clips.values.every((c) => c.ready);
        _maybeStart();
      },
      onError: (Object e) {
        debugPrint('picker unroll clips failed: $e');
      },
    );
  }

  void _disposeClips() {
    for (final c in _clips.values) {
      c.dispose();
    }
    _clips = const {};
  }

  void _onRouteDone() {
    _routeDone = true;
    _maybeStart();
  }

  /// 转场结束、展开动画也解好首帧就开始；解码太慢就不等了，用代码展开。
  void _maybeStart() {
    if (_started || !_routeDone || !mounted) return;
    if (_clipsReady) {
      _clipWait?.cancel();
      _unroll();
      return;
    }
    _clipWait ??= Timer(const Duration(milliseconds: _kClipWaitMs), () {
      if (!mounted || _started) return;
      setState(_disposeClips);
      _unroll();
    });
  }

  /// 三幅一起展开；展开到八成时开始写字、盖印。
  void _unroll() {
    _started = true;
    setState(() => _phase = _Phase.unrolling);
    // 三幅一起展开，只响正中那幅的声音，不叠三遍。
    final sound = _unrollSound(_kGoalOrder[_initial]);
    if (sound != null) _sound.asset(sound);
    // 展开时先把正中那幅的循环动画解好，接上时不卡。
    final loop = _loopAsset(_kGoalOrder[_initial]);
    if (loop != null) {
      unawaited(precacheImage(AssetImage(loop), context).catchError((_) {}));
    }
    _roll.forward(from: 0);
    _revealTimer?.cancel();
    _revealTimer = Timer(
      Duration(milliseconds: (_kUnrollMs * 0.8).round()),
      () {
        if (mounted && !_reduceMotion) _reveal.forward(from: 0);
      },
    );
  }

  /// 第 [index] 幅的展开进度 0–1：正对玩家的先动，两侧晚一点点。
  double _unrollOf(int index) {
    if (_phase == _Phase.showing) return 1;
    if (_phase == _Phase.rolled) return 0;
    final rank = (index - _initial).abs();
    final total = _roll.duration!.inMilliseconds;
    final start = _kUnrollStaggerMs * rank / total;
    final end = (_kUnrollStaggerMs * rank + _kUnrollMs) / total;
    return Interval(start, end).transform(_roll.value);
  }

  /// 推进摆动：翻页的速度轻推画轴往反方向偏一点，大阻尼把它平稳拉回。
  void _stepSwing() {
    final now = _clock.elapsedMicroseconds / 1e6;
    final dt = (now - _lastSwingT).clamp(0.0, 0.05);
    _lastSwingT = now;
    final page = _page;
    final last = _lastPage ?? page;
    _lastPage = page;
    if (dt == 0) return;
    final pageVel = (page - last) / dt;
    final acc = -14 * _swing - 6 * _swingVel - pageVel * 0.03;
    _swingVel += acc * dt;
    _swing = (_swing + _swingVel * dt).clamp(-_kMaxSwing, _kMaxSwing);
  }

  /// 很轻的穿堂风，几乎察觉不到。
  double _breeze(int index) {
    final t = _clock.elapsedMicroseconds / 1e6;
    final p = index * 1.7;
    return 0.0018 * (math.sin(t * 0.83 + p) + 0.5 * math.sin(t * 1.91 + p * 2));
  }

  /// 点正中那幅：就是当前目标 → 直接进玩法；别的目标 → 就地确认，取消
  /// 留在这里，确认后切换并进玩法。都用 go，返回时直接回「我的」。
  void _choose(FitnessGoal goal) {
    final profile = ref.read(profileProvider);
    if (profile == null) {
      context.push('/profile/edit?unlockGoal=${goal.name}');
    } else if (profile.goal == goal) {
      context.go('/profile/pet');
    } else {
      confirmAndSwitchGoal(context, ref, goal, thenGo: '/profile/pet');
    }
  }

  void _goTo(int index) => _pages.animateToPage(
    index,
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activeGoal = ref.watch(profileProvider)?.goal;
    // 刚打开喇叭：画堂的环境声接着响起来（关掉时 PetSound 自己全停）。
    ref.listen(petSoundEnabledProvider, (_, on) {
      if (on) _sound.loop(_kHallSound);
    });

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
        actions: const [
          PetSoundToggle(color: Color(0xFFF1E3BC)),
          SizedBox(width: 4),
        ],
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
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final pageW = w * _kViewport;
                var cardH = h * 0.72;
                var cardW = cardH * GoalScrollLayout.aspect;
                if (cardW > pageW * 0.92) {
                  cardW = pageW * 0.92;
                  cardH = cardW / GoalScrollLayout.aspect;
                }
                final top = h * 0.03;
                // 吊绳从画轴顶一直连到屏幕顶上的房梁（被标题栏挡住的那段
                // 也画，看不见没关系）。
                final cordLen = top + MediaQuery.paddingOf(context).top + 24;

                return AnimatedBuilder(
                  animation: Listenable.merge([_ambient, _roll, _reveal]),
                  builder: (context, _) {
                    final page = _page;
                    final front = page.round();
                    final settled = (page - front).abs() < 0.01;
                    return PageView.builder(
                      controller: _pages,
                      itemCount: _kGoalOrder.length,
                      // 翻页停稳后换成新的正中那幅播循环动画。
                      onPageChanged: (_) => setState(() {}),
                      itemBuilder: (context, i) {
                        final goal = _kGoalOrder[i];
                        final d = (page - i).abs().clamp(0.0, 1.0);
                        final scale = ui.lerpDouble(1, _kSideScale, d)!;
                        final isFront = i == front;
                        final swing = _reduceMotion ? 0.0 : _swing + _breeze(i);
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _sound.asset(_kTapSound, volume: 0.8);
                            if (!isFront) {
                              _goTo(i);
                            } else if (_phase == _Phase.showing) {
                              _choose(goal);
                            }
                          },
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: (pageW - cardW) / 2,
                                top: top,
                                width: cardW,
                                height: cardH,
                                child: Transform.scale(
                                  // 从天杆往下缩：三幅的天杆在同一高度。
                                  scale: scale,
                                  alignment: Alignment.topCenter,
                                  child: ColorFiltered(
                                    colorFilter: ColorFilter.mode(
                                      Colors.black.withValues(
                                        alpha: _kSideDim * d,
                                      ),
                                      BlendMode.srcATop,
                                    ),
                                    child: _GoalScroll(
                                      key: ValueKey('scroll-${goal.name}'),
                                      goal: goal,
                                      width: cardW,
                                      cordLen: cordLen / scale,
                                      phase: _phase,
                                      clip: _phase == _Phase.unrolling
                                          ? _clips[goal]
                                          : null,
                                      motion: !_reduceMotion,
                                      // 只让停稳的正中那幅播循环动画。
                                      animate: isFront && settled,
                                      unroll: _unrollOf(i),
                                      swing: swing,
                                      swayPhase:
                                          _ambient.value * 2 * math.pi * 10 + i,
                                      reveal: _reveal.value,
                                    ),
                                  ),
                                ),
                              ),
                              // 已选策略标记：挂在用户已选那幅的流苏下方。
                              Positioned(
                                left: 0,
                                right: 0,
                                top: top + cardH * 1.2 * scale,
                                child: _SelectedMark(
                                  visible:
                                      goal == activeGoal &&
                                      _phase == _Phase.showing,
                                  color: goal.accentColor,
                                  width: cardW * 0.5 * scale,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          // 分页点浮在画堂地板上；点一下也能翻到那一幅。
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: AnimatedBuilder(
                  animation: _pages,
                  builder: (context, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _kGoalOrder.length; i++)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _goTo(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            child: _PageDot(active: _page.round() == i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
/// - [phase] 决定画法：展开时播可灵的一次性展开动画，挂着时（[animate]）
///   播整幅循环动画；没有动画（或系统关闭动画）时用静态分层，按 [unroll]
///   0–1 展开；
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
    required this.clip,
    required this.motion,
    required this.animate,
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

  /// 展开阶段的动画播放器（按 [unroll] 播）；为空时用静态分层按进度展开。
  final ScrollClipPlayer? clip;

  /// 系统没关动画。
  final bool motion;

  /// 挂着时播整幅循环动画（只给停稳的正中那幅）。
  final bool animate;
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

    final player = motion ? clip : null;
    player?.seek(unroll);
    final loop = motion && phase == _Phase.showing && animate
        ? _loopAsset(goal)
        : null;

    // 天头上的题字：天杆下沿到画心上沿之间，夹在两条惊燕带中间。卷起时
    // 天头最后才卷进去，所以题字随展开进度淡出。
    final title = Positioned(
      left: width * 0.25,
      right: width * 0.25,
      top: height * 0.028,
      height: win.top - height * 0.028,
      child: _TianTouTitle(goal: goal, reveal: reveal),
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
        angle: math.sin(swayPhase + phase) * 0.04 - swing * 1.2,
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
          ..rotateY(swing * 1.0),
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
              if (player == null) ...[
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
                if (loop == null) ...[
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
              if (player != null || loop != null)
                Positioned.fromRect(
                  rect: Rect.fromLTRB(
                    GoalScrollLayout.loopRect.left * width,
                    GoalScrollLayout.loopRect.top * height,
                    GoalScrollLayout.loopRect.right * width,
                    GoalScrollLayout.loopRect.bottom * height,
                  ),
                  child: player != null
                      ? CustomPaint(
                          painter: ScrollClipPainter(
                            player: player,
                            progress: unroll,
                          ),
                        )
                      : Image.asset(
                          loop!,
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
