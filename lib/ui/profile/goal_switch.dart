import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';

import '../../data/repositories/diet_strategy_repository.dart';
import '../../domain/calendar_day.dart';
import '../../domain/diet_strategy.dart';
import '../../domain/models.dart';
import '../../domain/strategy_eligibility.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../strategy/strategy_labels.dart';

/// Asks before switching the profile goal to [to]. The dialog only states
/// what will happen (no advice): the cut round settles, a fat-loss strategy
/// stops, and what the new goal sets. [toLine] replaces that last line (the
/// strategy configure pages name the strategy being applied). [leadLine]
/// goes first (a booked switch's "from {date}:" line).
///
/// Returns true when there is nothing to confirm (already on [to]).
Future<bool> confirmGoalSwitch(
  BuildContext context,
  WidgetRef ref,
  FitnessGoal to, {
  String? toLine,
  String? leadLine,
}) async {
  final l10n = context.l10n;
  final profile = ref.read(profileProvider);
  if (profile == null) return false;
  if (profile.goal == to) return true;

  final leavingCut = profile.goal == FitnessGoal.cut;
  final hasStrategy =
      leavingCut &&
      await ref.read(dietStrategyRepositoryProvider).activePlan() != null;
  if (!context.mounted) return false;
  final preview = ref
      .read(profileRepositoryProvider)
      .buildPlan(profile.copyWith(goal: to))
      .targets
      .calories;
  final lines = [
    ?leadLine,
    if (leavingCut) l10n.switchGoalLeaveCut,
    if (hasStrategy) l10n.switchGoalStopStrategy,
    toLine ??
        switch (to) {
          FitnessGoal.cut => l10n.switchGoalToCut,
          FitnessGoal.maintain => l10n.switchGoalToMaintain(preview),
          FitnessGoal.bulk => l10n.switchGoalToBulk(preview),
        },
  ];

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.switchGoalTitle(to.label(l10n))),
      content: Text(lines.join('\n')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

/// `ref.read` or `ProviderContainer.read`: async flows that may outlive their
/// widget take the container so they keep working after it unmounts.
typedef ProviderReader = T Function<T>(ProviderListenable<T> provider);

/// Switches the profile goal to [to] with the same side effects as the
/// profile editor: `ProfileNotifier.save` stops a fat-loss strategy, settles
/// or opens the cut round and re-stamps the new-standard day. No-op when
/// already on [to].
///
/// [maintainProteinPerKg] / [maintainFatPerKg] set the 维持 macro rates
/// (kept when omitted).
Future<void> switchGoal(
  ProviderReader read,
  FitnessGoal to, {
  double? maintainProteinPerKg,
  double? maintainFatPerKg,
}) async {
  final profile = read(profileProvider);
  if (profile == null || profile.goal == to) return;
  // Same target-weight rule as the profile editor: keep it only for cut,
  // and only while it is still below the current weight.
  final target = profile.targetWeightKg;
  final keepTarget =
      to == FitnessGoal.cut && target != null && target < profile.weightKg;
  await read(profileProvider.notifier).save(
    sex: profile.sex,
    age: profile.age,
    heightCm: profile.heightCm,
    weightKg: profile.weightKg,
    activity: profile.activity,
    goal: to,
    targetWeightKg: keepTarget ? target : null,
    calorieAdjustment: profile.calorieAdjustment,
    maintainProteinPerKg: maintainProteinPerKg,
    maintainFatPerKg: maintainFatPerKg,
  );
}

/// The default fat-loss strategy as the configure page builds it untouched:
/// 均衡缺口 (the picker's default) at the default deficit and macro rates,
/// starting on [from].
DietStrategyPlanDraft defaultCutDraft(UserProfile profile, DateTime from) {
  final tdee = profile.tdee ?? 0;
  final today = CalendarDay.dayOnly(from) == CalendarDay.todayLocal();
  return DietStrategyPlanDraft(
    kind: DietStrategyKind.balanced,
    effectiveFrom: CalendarDay.dayOnly(from),
    referenceWeightKg: profile.weightKg,
    estimatedTdee: tdee,
    baseEnergy: tdee * (1 - StrategyRules.defaultDeficitFraction),
    reason: today ? 'created;startToday' : 'created',
    legacyCalories: profile.targets.calories,
  );
}

/// Confirm + switch, for the goal pages' "switch to X" action. The
/// switch takes effect today and picks the goal's default nutrition target
/// by itself: cut applies 均衡缺口 at its defaults ([defaultCutDraft]),
/// 维持 resets to 均衡维持's default rates, 增肌 has no strategy. Only when
/// the profile can't carry a strategy does cut fall back to the picker,
/// which lists why. Returns whether the goal changed.
///
/// Saving the new goal usually rebuilds the page that called this (e.g. the
/// locked goal page turns into that goal's home), so everything after the
/// dialog goes through the container and router captured up front, not
/// [ref]/[context].
Future<bool> confirmAndSwitchGoal(
  BuildContext context,
  WidgetRef ref,
  FitnessGoal to, {
  String? thenGo,
}) async {
  final l10n = context.l10n;
  if (ref.read(profileProvider)?.goal == to) return false;
  final confirmed = await confirmGoalSwitch(
    context,
    ref,
    to,
    toLine: to == FitnessGoal.cut
        ? l10n.switchGoalToCutApply(DietStrategyKind.balanced.label(l10n))
        : null,
  );
  if (!confirmed || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.maybeOf(context);
  final read = ProviderScope.containerOf(context, listen: false).read;
  var needsPicker = false;
  try {
    switch (to) {
      case FitnessGoal.cut:
        await switchGoal(read, to);
        final profile = read(profileProvider);
        if (profile != null && StrategyEligibility.eligible(profile)) {
          await read(
            dietStrategyActionsProvider,
          ).applyPlan(defaultCutDraft(profile, CalendarDay.todayLocal()));
          await read(pendingGoalSwitchProvider.notifier).clear();
        } else {
          needsPicker = true;
        }
      case FitnessGoal.maintain:
        await switchGoal(
          read,
          to,
          maintainProteinPerKg: MaintainProtein.defaultPerKg,
          maintainFatPerKg: MaintainFat.defaultPerKg,
        );
      case FitnessGoal.bulk:
        await switchGoal(read, to);
    }
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed('$e'))));
    return read(profileProvider)?.goal == to;
  }
  messenger.showSnackBar(
    SnackBar(content: Text(l10n.switchedGoal(to.label(l10n)))),
  );
  // 先跳到 [thenGo]，再把策略页压在上面，免得策略页被 go 冲掉。
  if (thenGo != null) router?.go(thenGo);
  if (needsPicker) router?.push('/profile/nutrition/strategy');
  return true;
}
