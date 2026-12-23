import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/pet/pet_clips.dart';
import '../../data/repositories/pet_memory.dart';
import '../../domain/maintain_balance.dart';
import '../../domain/models.dart';
import '../../domain/pet.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../l10n/network_failure_l10n.dart';
import '../../providers/app_providers.dart';
import '../../route_observer.dart';
import '../ink/ink_icon.dart';
import '../profile/goal_switch.dart';
import '../theme/app_theme.dart';
import 'balance_scale.dart';
import 'goal_theme.dart';
import 'pet_clip_player.dart';
import 'pet_labels.dart';
import 'pet_sound_toggle.dart';
import 'pet_view.dart';

part 'maintain_home.dart';

/// [RouteAware.didPopNext] runs when the covering route *starts* popping;
/// that page's [State.dispose] (and [PetSound.stopLoop]) waits until the
/// transition ends. Resume after [ModalRoute.secondaryAnimation] is dismissed.
void _resumeHallWhenUncovered(State state, VoidCallback loop) {
  void resume() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (state.mounted) loop();
    });
  }

  final secondary = ModalRoute.of(state.context)?.secondaryAnimation;
  if (secondary == null || secondary.status == AnimationStatus.dismissed) {
    resume();
    return;
  }
  late final AnimationStatusListener listener;
  listener = (status) {
    if (status != AnimationStatus.dismissed) return;
    secondary.removeStatusListener(listener);
    resume();
  };
  secondary.addStatusListener(listener);
}

/// 目标玩法入口：始终展示当前用户所选目标（减脂/增肌/维持）对应的
/// 玩法（[GoalHomeScreen]）；用户尚未建立档案（选目标）时展示
/// 通用的 [_PetLockedView]。三大体系互不打扰——切换目标会自动
/// 切换到相应的画轴，见 [GoalPickerPage]。
class PetHomePage extends ConsumerWidget {
  const PetHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(profileProvider)?.goal;
    if (goal == null) return const _PetLockedView(targetGoal: null);
    return GoalHomeScreen(goal: goal);
  }
}

/// 某一个目标的玩法页：仅当 [goal] 与用户当前所选目标一致时展示真实
/// 内容（减脂 = 宠物卡卡；维持 = 阴阳天秤 + 心境；增肌 = 玩法尚在设计中的占位页），否则展示
/// 该目标专属美术的「尚未开启」页。由 [PetHomePage]（当前目标）与
/// [GoalPickerPage]（画轴选择页，可能点进非当前目标）共用。
class GoalHomeScreen extends ConsumerWidget {
  const GoalHomeScreen({super.key, required this.goal});

  final FitnessGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeGoal = ref.watch(profileProvider)?.goal;
    if (activeGoal != goal) return _PetLockedView(targetGoal: goal);
    return switch (goal) {
      FitnessGoal.cut => const _PetCutHome(),
      FitnessGoal.maintain => const _MaintainHome(),
      FitnessGoal.bulk => _ComingSoonHome(goal: goal),
    };
  }
}

class _PetCutHome extends ConsumerStatefulWidget {
  const _PetCutHome();

  @override
  ConsumerState<_PetCutHome> createState() => _PetCutHomeState();
}

class _PetCutHomeState extends ConsumerState<_PetCutHome> with RouteAware {
  bool _collapsed = false;
  final _playerKey = GlobalKey<PetClipPlayerState>();
  final _random = math.Random();
  bool _entryChosen = false;
  PetClip? _entry;
  bool _showMeal = false;
  Timer? _mealTimer;
  PetStage? _packsChecked;
  late final PetSound _sound;
  late final AppLifecycleListener _lifecycle;

  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  @override
  void initState() {
    super.initState();
    // dispose 里不能再用 ref。
    _sound = ref.read(petSoundProvider);
    _sound.loop(kPetHallSound);
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (mounted && _routeIsCurrent) _sound.stopLoop();
      },
      onShow: () {
        if (mounted && _routeIsCurrent) _sound.loop(kPetHallSound);
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _lifecycle.dispose();
    _sound.stopLoop();
    _mealTimer?.cancel();
    super.dispose();
  }

  @override
  void didPopNext() {
    _resumeHallWhenUncovered(this, () => _sound.loop(kPetHallSound));
  }

  void _toggle() => setState(() => _collapsed = !_collapsed);

  /// 比上次进来时升了级：响一声磬。第一次进来只记下等级。
  void _checkLevelUp(PetGrowth growth) {
    final memory = _memory;
    if (memory == null) return;
    final heard = memory.heardLevel;
    if (heard != null && growth.level > heard) {
      ref.read(petSoundProvider).asset(kPetLevelUpSound);
    }
    if (heard != growth.level) memory.setHeardLevel(growth.level);
  }

  void _onDragEnd(DragEndDetails details) {
    final v = details.primaryVelocity ?? 0;
    if (v > 150) setState(() => _collapsed = true);
    if (v < -150) setState(() => _collapsed = false);
  }

  PetMemory? get _memory {
    try {
      return PetMemory(ref.read(sharedPreferencesProvider));
    } catch (_) {
      // Tests and previews without SharedPreferences: no memory, still plays.
      return null;
    }
  }

  /// 进门片段只选一次：当天第一次进来且有热量可吃 → 进食，否则按心情 /
  /// 随机一个专属动作。
  PetClip? _chooseEntry(PetGrowth growth, PetMood mood, double todayKcal) {
    if (growth.isEgg) return null;
    final memory = _memory;
    final now = DateTime.now();
    final clip = petEntryClip(
      random: _random,
      available: petClipsFor(growth.stage, growth.stageLevel).keys.toSet(),
      mood: mood,
      todayKcal: todayKcal,
      fedToday: memory?.fedOn(now) ?? false,
      last: memory?.lastAct,
    );
    if (clip == PetClip.eat) {
      memory?.remember(clip!, now);
      if (!MediaQuery.disableAnimationsOf(context)) {
        _showMeal = true;
        _mealTimer = Timer(const Duration(milliseconds: 3200), () {
          if (mounted) setState(() => _showMeal = false);
        });
      }
    }
    return clip;
  }

  void _onClipStart(PetClip clip) {
    if (PetClip.acts.contains(clip)) _memory?.remember(clip, DateTime.now());
  }

  /// 动画包：第一次进来、这个时期还有没下载的动画时，问用户要不要下载；
  /// 同意过就自动下载当前时期（快长到下一个时期时连下一个时期一起），
  /// 只保留这两个时期。拒绝过就不再问，侧边留一个「下载动画」入口。
  void _syncPacks(PetGrowth growth, PetStage stage, int? missing) {
    if (missing == null || _packsChecked == stage) return;
    _packsChecked = stage;
    final memory = _memory;
    final consent = memory?.packConsent;
    final next = stage.next;
    final wantNext =
        next != null && growth.isStageComplete && growth.levelProgress >= 0.7;
    final stages = [stage, if (wantNext) next];
    final repo = ref.read(petPackRepositoryProvider);
    // debug 版不清理：tool/push_pet_packs.sh 推进来的各级要一直留着，
    // 方便在 pet lab 里来回切换。
    if (!kDebugMode) {
      repo.prune({stage, ?next}).catchError((_) {});
    }
    if (consent == PetPackConsent.accepted) {
      ref
          .read(petPackDownloadProvider.notifier)
          .start(stages, userInitiated: false);
      return;
    }
    if (consent == null && missing > 0 && memory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _askForPacks(memory, stages);
      });
    }
  }

  Future<void> _askForPacks(PetMemory memory, List<PetStage> stages) async {
    final l10n = context.l10n;
    final yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.petPackAskTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.petPackAskLater),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.petPackAskDownload),
          ),
        ],
      ),
    );
    if (yes == null) return;
    await memory.setPackConsent(
      yes ? PetPackConsent.accepted : PetPackConsent.declined,
    );
    if (yes) ref.read(petPackDownloadProvider.notifier).start(stages);
  }

  /// 侧边「下载动画」：拒绝过、或上次没下完时用户自己点。
  void _downloadPacks(PetStage stage) {
    _memory?.setPackConsent(PetPackConsent.accepted);
    ref.read(petPackDownloadProvider.notifier).start([stage]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // 刚打开喇叭：画堂的环境声接着响起来（关掉时 PetSound 自己全停）。
    ref.listen(petSoundEnabledProvider, (_, on) {
      if (on) _sound.loop(kPetHallSound);
    });
    final growth = ref.watch(petGrowthProvider);
    final stepsKcal = stepsToKcal(ref.watch(petStepsTodayProvider));
    final dietKcal = ref.watch(petDietKcalTodayProvider);
    final cheatPenaltyKcal = ref.watch(petCheatPenaltyTodayProvider);
    final todayKcal = stepsKcal + dietKcal + cheatPenaltyKcal;
    final mood = petMoodFor(
      todayKcal: todayKcal,
      cheatToday: cheatPenaltyKcal < 0,
      hour: DateTime.now().hour,
    );
    if (!_entryChosen) {
      _entryChosen = true;
      _entry = _chooseEntry(growth, mood, todayKcal);
      _checkLevelUp(growth);
    }
    // 蛋孵出来就是团子：蛋的时候问的、下的都是团子的动画。
    final packStage = growth.isEgg ? PetStage.baby : growth.stage;
    final missing = ref.watch(petPackMissingBytesProvider(packStage)).value;
    final download = ref.watch(petPackDownloadProvider);
    _syncPacks(growth, packStage, missing);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: kPetPaperColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: kPetInkColor,
        // 宠物主页是从画轴选择流进入的，退出时直接回到 Me，
        // 不再返回画轴选择页。
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(l10n.petPageTitle),
        ),
        actions: const [PetSoundToggle(), SizedBox(width: 4)],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            petSharedAsset('background.jpg'),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          PetView(
            growth: growth,
            entry: _entry,
            footFraction: 0.6,
            playerKey: _playerKey,
            onClipStart: _onClipStart,
          ),
          if (_showMeal)
            _MealToast(
              key: const ValueKey('pet-meal-toast'),
              text: '${formatSignedKcal(todayKcal)} kcal',
            ),
          Positioned(
            // Clear the AppBar's own hit-test area (it still absorbs taps
            // across its full height while transparent) — anchor to the
            // real status-bar inset rather than a guessed constant, or taps
            // near the top of the first icon land on the AppBar instead.
            top: kToolbarHeight + MediaQuery.paddingOf(context).top + 12,
            right: 14,
            child: Column(
              children: [
                _SideAction(
                  glyph: InkGlyph.chart,
                  label: l10n.petSideHistory,
                  onTap: () => context.push('/profile/pet/history'),
                ),
                const SizedBox(height: 12),
                _SideAction(
                  glyph: InkGlyph.petStats,
                  label: l10n.petSideStats,
                  onTap: () => context.push('/profile/pet/stats'),
                ),
                const SizedBox(height: 12),
                _SideAction(
                  glyph: InkGlyph.trophy,
                  label: l10n.petSideGuide,
                  onTap: () => context.push('/profile/pet/guide'),
                ),
                const SizedBox(height: 12),
                _SideAction(
                  glyph: InkGlyph.settings,
                  label: l10n.petSideSettings,
                  onTap: () => context.push('/profile/pet/settings'),
                ),
                if (download.running || (missing ?? 0) > 0) ...[
                  const SizedBox(height: 12),
                  _SideAction(
                    key: const ValueKey('pet-pack-download'),
                    glyph: InkGlyph.download,
                    label: download.running
                        ? l10n.petPackDownloading(
                            '${(download.progress * 100).round()}',
                          )
                        : download.failed
                        ? l10n.petPackRetry
                        : l10n.petPackDownload(formatMegabytes(missing ?? 0)),
                    progress: download.running ? download.progress : null,
                    onTap: download.running
                        ? () {}
                        : () => _downloadPacks(packStage),
                  ),
                  if (download.failed && download.failure != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        download.failure!.describe(l10n),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
                if (kDebugMode) ...[
                  const SizedBox(height: 12),
                  _SideAction(
                    glyph: InkGlyph.meditation,
                    label: 'Pet lab',
                    onTap: () => context.push('/profile/pet/lab'),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              onVerticalDragEnd: _onDragEnd,
              child: _GrowthPanel(
                collapsed: _collapsed,
                growth: growth,
                stepsKcal: stepsKcal,
                dietKcal: dietKcal,
                cheatPenaltyKcal: cheatPenaltyKcal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 进食时从卡卡头顶升起、淡出的「+N kcal」。
class _MealToast extends StatelessWidget {
  const _MealToast({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Positioned(
      left: 0,
      right: 0,
      top: size.height * 0.22,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 2600),
          builder: (context, k, child) => Opacity(
            opacity: k < 0.15 ? k / 0.15 : (k > 0.75 ? (1 - k) / 0.25 : 1),
            child: Transform.translate(
              offset: Offset(0, -28 * k),
              child: child,
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.sectionTitle?.copyWith(
              color: const Color(0xFFC0662B),
              fontFamily: AppTheme.displayFontFamily,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SideAction extends StatelessWidget {
  const _SideAction({
    super.key,
    required this.glyph,
    required this.label,
    required this.onTap,
    this.progress,
  });

  final InkGlyph glyph;
  final String label;
  final VoidCallback onTap;

  /// 不为 null 时在图标外画一圈下载进度。
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (progress != null)
                  SizedBox.square(
                    dimension: 40,
                    child: CircularProgressIndicator(
                      value: progress! > 0 ? progress : null,
                      strokeWidth: 2.5,
                      color: const Color(0xFFC0662B),
                      backgroundColor: const Color(
                        0xFF1B2A24,
                      ).withValues(alpha: 0.1),
                    ),
                  ),
                InkIcon(
                  glyph,
                  size: progress == null ? 27 : 20,
                  color: const Color(0xFF1B2A24),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GrowthPanel extends StatelessWidget {
  const _GrowthPanel({
    required this.collapsed,
    required this.growth,
    required this.stepsKcal,
    required this.dietKcal,
    required this.cheatPenaltyKcal,
  });

  final bool collapsed;
  final PetGrowth growth;
  final double stepsKcal;
  final double dietKcal;
  final double cheatPenaltyKcal;

  String _nextCaption(AppLocalizations l10n) {
    final kcal = formatKcal(growth.kcalToNextLevel ?? 0);
    if (growth.isEgg) return l10n.petHatchCaption(kcal);
    if (growth.isStageComplete) {
      return l10n.petNextStageCaption(
        formatKcal(growth.kcalToNextStage ?? 0),
        growth.stage.next!.label(l10n),
      );
    }
    return l10n.petNextLevelCaption(kcal, '${growth.level + 1}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stage = growth.stage;

    return AnimatedSlide(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      offset: collapsed ? const Offset(0, 1) : Offset.zero,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          20 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.72),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1B2A24).withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Text(
              petTitle(l10n, growth),
              style: Theme.of(context).textTheme.sectionTitle?.copyWith(
                color: stage.textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            if (stage.hasLevels)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= kPetLevelsPerStage; i++) ...[
                    if (i > 1) const SizedBox(width: 6),
                    _LayerDot(
                      state: i < growth.stageLevel
                          ? _DotState.done
                          : i == growth.stageLevel
                          ? _DotState.current
                          : _DotState.future,
                      color: stage.textColor,
                    ),
                  ],
                ],
              ),
            const SizedBox(height: 14),
            if (growth.isMax) ...[
              Text(
                l10n.petMaxCaption,
                style: Theme.of(
                  context,
                ).textTheme.bodyText?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.petMaxSubcaption(formatKg(growth.kgLost)),
                style: Theme.of(context).textTheme.meta?.copyWith(
                  color: const Color(0xFF1B2A24).withValues(alpha: 0.6),
                ),
              ),
            ] else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: const Color(0xFF1B2A24).withValues(alpha: 0.10),
                      ),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: growth.levelProgress.clamp(0.0, 1.0),
                        child: ColoredBox(color: stage.textColor),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _nextCaption(l10n),
                style: Theme.of(
                  context,
                ).textTheme.bodyText?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.petLostCaption(formatKg(growth.kgLost)),
                style: Theme.of(context).textTheme.meta?.copyWith(
                  color: const Color(0xFF1B2A24).withValues(alpha: 0.6),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: const Color(0xFF1B2A24).withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      InkIcon(
                        InkGlyph.walk,
                        size: 14,
                        color: const Color(0xFF1B2A24).withValues(alpha: 0.65),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.petStepsContribution(formatSignedKcal(stepsKcal)),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: const Color(
                            0xFF1B2A24,
                          ).withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(width: 16),
                      InkIcon(
                        InkGlyph.food,
                        size: 14,
                        color: const Color(0xFF1B2A24).withValues(alpha: 0.65),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.petDietContribution(formatSignedKcal(dietKcal)),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: const Color(
                            0xFF1B2A24,
                          ).withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                  if (cheatPenaltyKcal != 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.petCheatPenalty(formatSignedKcal(cheatPenaltyKcal)),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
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

enum _DotState { done, current, future }

class _LayerDot extends StatelessWidget {
  const _LayerDot({required this.state, required this.color});

  final _DotState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (state == _DotState.current) {
      return Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
      );
    }
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == _DotState.done
            ? color
            : const Color(0xFF1B2A24).withValues(alpha: 0.14),
      ),
    );
  }
}

/// 玩法「尚未开启」页。[targetGoal] 为 null 时用于用户尚未建立档案
/// （从未选过任何目标）的通用场景，沿用原有减脂向文案与背景；不为 null
/// 时用于从 [GoalPickerPage] 点进一个与当前目标不同的画轴，
/// 展示该目标专属美术 + 「当前你的目标是 X，Y 玩法只对选择 Y 目标的
/// 用户开放」的说明。
class _PetLockedView extends ConsumerWidget {
  const _PetLockedView({required this.targetGoal});

  final FitnessGoal? targetGoal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final goal = targetGoal;
    final activeGoal = ref.watch(profileProvider)?.goal;
    final bgAsset = goal?.backgroundAsset ?? 'assets/goals/locked_bg.jpg';
    final titleText = goal == null
        ? l10n.petLockedTitle
        : l10n.petGoalLockedTitle(goal.label(l10n));
    final bodyText = goal == null
        ? l10n.petLockedBody
        : l10n.petGoalLockedBody(
            goal.label(l10n),
            activeGoal?.label(l10n) ?? '—',
          );
    // With a profile, another goal's page switches to it directly (same flow
    // as the nutrition tabs); without one, the editor sets it up first.
    final canSwitch = goal != null && activeGoal != null;
    final ctaText = canSwitch
        ? l10n.switchGoalAction(goal.label(l10n))
        : goal == null
        ? l10n.petLockedCta
        : l10n.petGoalLockedCta;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: kPetPaperColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: kPetInkColor,
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(goal?.label(l10n) ?? l10n.petPageTitle),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bgAsset, fit: BoxFit.cover),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: kToolbarHeight + MediaQuery.paddingOf(context).top + 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.6, 1],
                  // 浅色宣纸背景上用纸色淡出，让返回键和标题在深色
                  // 房梁（通用锁定页）上也看得清。
                  colors: [
                    kPetPaperColor.withValues(alpha: 0.75),
                    kPetPaperColor.withValues(alpha: 0.35),
                    kPetPaperColor.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.55),
                      border: Border.all(
                        color: kPetInkColor.withValues(alpha: 0.15),
                      ),
                    ),
                    child: const InkIcon(
                      InkGlyph.lock,
                      size: 30,
                      color: Color(0xFF5C6B65),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    titleText,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.sectionTitle?.copyWith(
                      color: kPetInkColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    bodyText,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyText?.copyWith(
                      color: kPetInkColor.withValues(alpha: 0.78),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 26),
                  FilledButton(
                    key: const ValueKey('petLockedCta'),
                    onPressed: () {
                      if (canSwitch) {
                        confirmAndSwitchGoal(context, ref, goal);
                        return;
                      }
                      // 预选要解锁的目标；保存后由 ProfileEditPage 直接
                      // go 到玩法主页，避免再一层层退回画轴/锁定页。
                      final unlock = goal ?? FitnessGoal.cut;
                      GoRouter.of(
                        context,
                      ).push('/profile/edit?unlockGoal=${unlock.name}');
                    },
                    child: Text(ctaText),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 增肌的占位主页：目标已生效（用户当前就是这个目标），但具体
/// 玩法还在设计中（见对话记录 —— 用户明确表示先只做 UI）。
/// 展示该目标专属美术 + 「打磨中」文案 + 齿轮入口，其余（历史/成长图鉴）
/// 按钮暂不展示，因为对应玩法尚不存在。
class _ComingSoonHome extends StatelessWidget {
  const _ComingSoonHome({required this.goal});

  final FitnessGoal goal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: kPetPaperColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: kPetInkColor,
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(goal.label(l10n)),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(goal.backgroundAsset, fit: BoxFit.cover),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: kToolbarHeight + MediaQuery.paddingOf(context).top + 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.6, 1],
                  // 浅色宣纸背景上用纸色淡出，让返回键和标题在深色
                  // 房梁（通用锁定页）上也看得清。
                  colors: [
                    kPetPaperColor.withValues(alpha: 0.75),
                    kPetPaperColor.withValues(alpha: 0.35),
                    kPetPaperColor.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: kToolbarHeight + MediaQuery.paddingOf(context).top + 12,
            right: 14,
            child: _SideAction(
              glyph: InkGlyph.settings,
              label: l10n.petSideSettings,
              onTap: () => context.push('/profile/pet/settings'),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                20 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.petComingSoonTitle(goal.label(l10n)),
                    style: Theme.of(context).textTheme.sectionTitle?.copyWith(
                      color: goal.accentColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.petComingSoonBody,
                    style: Theme.of(context).textTheme.bodyText?.copyWith(
                      color: const Color(0xFF1B2A24).withValues(alpha: 0.75),
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
