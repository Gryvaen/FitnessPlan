import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import '../../domain/cultivation.dart';
import '../../domain/maintain_balance.dart';
import '../../domain/models.dart';
import '../../domain/spirit_pet.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import 'balance_scale.dart';
import 'cultivation_labels.dart';
import 'goal_switch.dart';
import 'pet/pet_memory.dart';
import 'pet/pet_rig.dart' show petSharedAsset;
import 'pet/spirit_pet.dart';

part 'maintain_cultivation_home.dart';

/// 「我的境界」入口：始终展示当前用户所选目标（减脂/增肌/维持）对应的
/// 境界体系（[CultivationGoalScreen]）；用户尚未建立档案（选目标）时展示
/// 通用的 [_CultivationLockedView]。三大体系互不打扰——切换目标会自动
/// 切换到相应的画轴，见 [CultivationGoalPickerPage]。
class CultivationPage extends ConsumerWidget {
  const CultivationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(profileProvider)?.goal;
    if (goal == null) return const _CultivationLockedView(targetGoal: null);
    return CultivationGoalScreen(goal: goal);
  }
}

/// 某一个目标体系的境界页：仅当 [goal] 与用户当前所选目标一致时展示真实
/// 内容（减脂 = 完整修仙玩法；维持 = 阴阳天秤 + 心境；增肌 = 玩法尚在设计中的占位页），否则展示
/// 该目标专属美术的「尚未开启」页。由 [CultivationPage]（当前目标）与
/// [CultivationGoalPickerPage]（画轴选择页，可能点进非当前目标）共用。
class CultivationGoalScreen extends ConsumerWidget {
  const CultivationGoalScreen({super.key, required this.goal});

  final FitnessGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeGoal = ref.watch(profileProvider)?.goal;
    if (activeGoal != goal) return _CultivationLockedView(targetGoal: goal);
    return switch (goal) {
      FitnessGoal.cut => const _CultivationHome(),
      FitnessGoal.maintain => const _MaintainHome(),
      FitnessGoal.bulk => _CultivationComingSoonHome(goal: goal),
    };
  }
}

class _CultivationHome extends ConsumerStatefulWidget {
  const _CultivationHome();

  @override
  ConsumerState<_CultivationHome> createState() => _CultivationHomeState();
}

class _CultivationHomeState extends ConsumerState<_CultivationHome> {
  bool _collapsed = false;
  final _petKey = GlobalKey<SpiritPetState>();
  final _random = math.Random();
  PetAction? _entryAction;
  bool _showMeal = false;
  Timer? _mealTimer;

  @override
  void dispose() {
    _mealTimer?.cancel();
    super.dispose();
  }

  void _toggle() => setState(() => _collapsed = !_collapsed);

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

  /// 进门动作只选一次：当天第一次进来且有热量可吃 → 进食，否则随机。
  PetAction _chooseEntry(PetGrowth growth, PetMood mood, double todayKcal) {
    final memory = _memory;
    final now = DateTime.now();
    final action = petEntryAction(
      random: _random,
      growth: growth,
      mood: mood,
      todayKcal: todayKcal,
      fedToday: memory?.fedOn(now) ?? false,
      last: memory?.lastAction,
    );
    memory?.remember(action, now);
    if (action == PetAction.eat && !MediaQuery.disableAnimationsOf(context)) {
      _showMeal = true;
      _mealTimer = Timer(const Duration(milliseconds: 3200), () {
        if (mounted) setState(() => _showMeal = false);
      });
    }
    return action;
  }

  /// 戳一下：总会回弹，偶尔再接一个随机动作。
  void _onPoke(PetGrowth growth, PetMood mood) {
    final state = _petKey.currentState;
    if (state == null || state.action != null) return;
    if (_random.nextDouble() < 0.35) {
      state.play(
        pickPetAction(random: _random, stage: growth.stage, mood: mood),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final progress = ref.watch(cultivationProgressProvider);
    final stepsKcal = stepsToKcal(ref.watch(cultivationStepsTodayProvider));
    final dietKcal = ref.watch(cultivationDietKcalTodayProvider);
    final cheatPenaltyKcal = ref.watch(cultivationCheatPenaltyTodayProvider);
    final todayKcal = stepsKcal + dietKcal + cheatPenaltyKcal;
    final growth = PetGrowth.fromProgress(progress);
    final mood = petMoodFor(
      todayKcal: todayKcal,
      cheatToday: cheatPenaltyKcal < 0,
      hour: DateTime.now().hour,
    );
    final entry = _entryAction ??= _chooseEntry(growth, mood, todayKcal);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: kPetPaperColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: kPetInkColor,
        // 境界详情是从画轴选择流进入的，退出时直接回到 Me，
        // 不再返回画轴选择页和境界主页。
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(l10n.cultivationPageTitle),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            petSharedAsset('background.jpg'),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          SpiritPet(
            key: _petKey,
            growth: growth,
            mood: mood,
            entryAction: entry,
            footFraction: 0.6,
            onPoke: () => _onPoke(growth, mood),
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
                  label: l10n.cultivationSideHistory,
                  onTap: () => context.push('/profile/cultivation/history'),
                ),
                const SizedBox(height: 12),
                _SideAction(
                  glyph: InkGlyph.cultivationStats,
                  label: l10n.cultivationSideStats,
                  onTap: () => context.push('/profile/cultivation/stats'),
                ),
                const SizedBox(height: 12),
                _SideAction(
                  glyph: InkGlyph.trophy,
                  label: l10n.cultivationSideRealmGuide,
                  onTap: () => context.push('/profile/cultivation/realm-guide'),
                ),
                const SizedBox(height: 12),
                _SideAction(
                  glyph: InkGlyph.settings,
                  label: l10n.cultivationSideSettings,
                  onTap: () => context.push('/profile/cultivation/settings'),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: 12),
                  _SideAction(
                    glyph: InkGlyph.meditation,
                    label: 'Pet lab',
                    onTap: () => context.push('/profile/cultivation/pet-lab'),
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
              child: _RealmPanel(
                collapsed: _collapsed,
                progress: progress,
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
    required this.glyph,
    required this.label,
    required this.onTap,
  });

  final InkGlyph glyph;
  final String label;
  final VoidCallback onTap;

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
            child: Center(
              child: InkIcon(glyph, size: 27, color: const Color(0xFF1B2A24)),
            ),
          ),
        ),
      ),
    );
  }
}

class _RealmPanel extends StatelessWidget {
  const _RealmPanel({
    required this.collapsed,
    required this.progress,
    required this.stepsKcal,
    required this.dietKcal,
    required this.cheatPenaltyKcal,
  });

  final bool collapsed;
  final CultivationProgress progress;
  final double stepsKcal;
  final double dietKcal;
  final double cheatPenaltyKcal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final realm = progress.realm;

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
              l10n.cultivationLayerBadge(
                realm.label(l10n),
                '${progress.layer}',
              ),
              style: Theme.of(context).textTheme.sectionTitle?.copyWith(
                color: realm.textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= kCultivationLayers; i++) ...[
                  if (i > 1) const SizedBox(width: 6),
                  _LayerDot(
                    state: i < progress.layer
                        ? _DotState.done
                        : i == progress.layer
                        ? _DotState.current
                        : _DotState.future,
                    color: realm.textColor,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            if (progress.isMax) ...[
              Text(
                l10n.cultivationMaxCaption,
                style: Theme.of(
                  context,
                ).textTheme.bodyText?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.cultivationMaxSubcaption(formatKg(progress.kgLost)),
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
                        widthFactor: progress.layerProgress.clamp(0.0, 1.0),
                        child: ColoredBox(color: realm.textColor),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                progress.layer >= kCultivationLayers && realm.next != null
                    ? l10n.cultivationNextRealmCaption(
                        formatKcal(progress.kcalToNextRealm ?? 0),
                        realm.next!.label(l10n),
                      )
                    : l10n.cultivationNextLayerCaption(
                        formatKcal(progress.kcalToNextLayer ?? 0),
                      ),
                style: Theme.of(
                  context,
                ).textTheme.bodyText?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.cultivationLostCaption(formatKg(progress.kgLost)),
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
                        l10n.cultivationStepsContribution(
                          formatSignedKcal(stepsKcal),
                        ),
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
                        l10n.cultivationDietContribution(
                          formatSignedKcal(dietKcal),
                        ),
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
                      l10n.cultivationCheatPenalty(
                        formatSignedKcal(cheatPenaltyKcal),
                      ),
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

/// 境界修行「尚未开启」页。[targetGoal] 为 null 时用于用户尚未建立档案
/// （从未选过任何目标）的通用场景，沿用原有减脂向文案与背景；不为 null
/// 时用于从 [CultivationGoalPickerPage] 点进一个与当前目标不同的画轴，
/// 展示该目标专属美术 + 「当前你的目标是 X，Y 境界修行只对选择 Y 目标的
/// 用户开放」的说明。
class _CultivationLockedView extends ConsumerWidget {
  const _CultivationLockedView({required this.targetGoal});

  final FitnessGoal? targetGoal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final goal = targetGoal;
    final activeGoal = ref.watch(profileProvider)?.goal;
    final bgAsset =
        goal?.cultivationBackgroundAsset ??
        'assets/cultivation/goals/locked_bg.jpg';
    final titleText = goal == null
        ? l10n.cultivationLockedTitle
        : l10n.cultivationGoalLockedTitle(goal.label(l10n));
    final bodyText = goal == null
        ? l10n.cultivationLockedBody
        : l10n.cultivationGoalLockedBody(
            goal.label(l10n),
            activeGoal?.label(l10n) ?? '—',
          );
    // With a profile, another goal's page switches to it directly (same flow
    // as the nutrition tabs); without one, the editor sets it up first.
    final canSwitch = goal != null && activeGoal != null;
    final ctaText = canSwitch
        ? l10n.switchGoalAction(goal.label(l10n))
        : goal == null
        ? l10n.cultivationLockedCta
        : l10n.cultivationGoalLockedCta;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(goal?.label(l10n) ?? l10n.cultivationPageTitle),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            bgAsset,
            fit: BoxFit.cover,
            color: Colors.black.withValues(alpha: 0.15),
            colorBlendMode: BlendMode.darken,
          ),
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
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.28),
                    Colors.black.withValues(alpha: 0),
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
                      color: Colors.white.withValues(alpha: 0.65),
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
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    bodyText,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyText?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 26),
                  FilledButton(
                    key: const ValueKey('cultivationLockedCta'),
                    onPressed: () {
                      if (canSwitch) {
                        confirmAndSwitchGoal(context, ref, goal);
                        return;
                      }
                      // 预选要解锁的目标；保存后由 ProfileEditPage 直接
                      // go 到境界主页，避免再一层层退回画轴/锁定页。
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

/// 增肌境界的占位主页：目标已生效（用户当前就是这个目标），但具体
/// 修为换算与境界体系还在设计中（见对话记录 —— 用户明确表示先只做 UI）。
/// 展示该目标专属美术 + 「打磨中」文案 + 齿轮入口，其余（历史/境界体系）
/// 按钮暂不展示，因为对应玩法尚不存在。
class _CultivationComingSoonHome extends StatelessWidget {
  const _CultivationComingSoonHome({required this.goal});

  final FitnessGoal goal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(goal.label(l10n)),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(goal.cultivationBackgroundAsset, fit: BoxFit.cover),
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
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.28),
                    Colors.black.withValues(alpha: 0),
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
              label: l10n.cultivationSideSettings,
              onTap: () => context.push('/profile/cultivation/settings'),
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
                    l10n.cultivationComingSoonTitle(goal.label(l10n)),
                    style: Theme.of(context).textTheme.sectionTitle?.copyWith(
                      color: goal.cultivationAccentColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.cultivationComingSoonBody,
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
