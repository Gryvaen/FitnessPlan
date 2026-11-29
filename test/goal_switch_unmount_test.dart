import 'dart:convert';

import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/diet_strategy_repository.dart';
import 'package:diet/domain/diet_plan.dart';
import 'package:diet/domain/models.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/ui/profile/goal_switch.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stand-in for GoalHomeScreen: swaps the locked view for the cut home once
/// the goal becomes cut — so saving the goal unmounts the widget whose ref
/// started the switch, as on the real page.
class _GoalHome extends ConsumerWidget {
  const _GoalHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(profileProvider)?.goal == FitnessGoal.cut
      ? const Text('cut home')
      : const _LockedPage();
}

class _LockedPage extends ConsumerWidget {
  const _LockedPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FilledButton(
      onPressed: () => confirmAndSwitchGoal(context, ref, FitnessGoal.cut),
      child: const Text('switch'),
    );
  }
}

/// Real storage outlasts a frame; by the time the plan is saved the page
/// that started the switch has already rebuilt into the cut home.
class _SlowStrategyActions extends DietStrategyActions {
  _SlowStrategyActions(super.ref);

  @override
  Future<DietStrategyPlan> applyPlan(DietStrategyPlanDraft draft) async {
    await WidgetsBinding.instance.endOfFrame;
    return super.applyPlan(draft);
  }
}

void main() {
  testWidgets('switching to cut finishes after the calling page unmounts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'user_profile': jsonEncode(
        UserProfile(
          sex: Sex.male,
          age: 30,
          heightCm: 175,
          weightKg: 75,
          activity: ActivityLevel.moderate,
          goal: FitnessGoal.bulk,
          targets: const MacroTargets(
            calories: 2600,
            proteinG: 150,
            carbG: 300,
            fatG: 70,
          ),
          targetWeightKg: 70,
          bmr: 1700,
          tdee: 2400,
          calorieStandardSince: DateTime(2026, 1, 1),
        ).toJson(),
      ),
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        dietStrategyActionsProvider.overrideWith(_SlowStrategyActions.new),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: Scaffold(body: Center(child: _GoalHome())),
        ),
      ),
    );
    await tester.tap(find.text('switch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('cut home'), findsOneWidget);
    expect(find.textContaining('Bad state'), findsNothing);
    expect(container.read(profileProvider)?.goal, FitnessGoal.cut);
    final plan = await tester.runAsync(
      () => container.read(dietStrategyRepositoryProvider).activePlan(),
    );
    expect(plan, isNotNull);
  });
}
