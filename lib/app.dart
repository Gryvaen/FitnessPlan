import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'domain/diet_strategy.dart';
import 'l10n/app_localizations_ext.dart';
import 'providers/app_providers.dart';
import 'route_observer.dart';
import 'ui/foods/custom_food_edit_page.dart';
import 'ui/foods/food_collection_page.dart';
import 'ui/foods/food_category_page.dart';
import 'ui/foods/food_detail_page.dart';
import 'ui/foods/foods_page.dart';
import 'ui/meals/daily_meals_page.dart';
import 'ui/meals/log_meal_page.dart';
import 'ui/meals/meal_detail_page.dart';
import 'ui/meals/meal_preset_detail_page.dart';
import 'ui/meals/preset_food_add_page.dart';
import 'ui/onboarding/onboarding_page.dart';
import 'domain/models.dart';
import 'ui/pet/goal_picker_page.dart';
import 'ui/pet/pet_history_page.dart';
import 'ui/pet/pet_home_page.dart';
import 'ui/pet/pet_lab_page.dart';
import 'ui/profile/cut_round_stats_page.dart';
import 'ui/pet/pet_guide_page.dart';
import 'ui/profile/profile_edit_page.dart';
import 'ui/profile/profile_page.dart';
import 'ui/records/experience_page.dart';
import 'ui/records/note_edit_page.dart';
import 'ui/records/records_page.dart';
import 'ui/shell/main_shell.dart';
import 'ui/shell/swipeable_branch_container.dart';
import 'ui/strategy/nutrition_targets_page.dart';
import 'ui/strategy/strategy_configure_page.dart';
import 'ui/strategy/maintain_strategy_pages.dart';
import 'ui/strategy/strategy_picker_page.dart';
import 'ui/strategy/taper_review_page.dart';
import 'ui/today/today_page.dart';
import 'ui/theme/app_theme.dart';
import 'ui/tools/body_fat_page.dart';
import 'ui/tools/body_metrics_page.dart';
import 'ui/tools/calculator_page.dart';
import 'ui/tools/energy_unit_convert_page.dart';
import 'ui/tools/food_convert_page.dart';
import 'ui/tools/reminders_hub_page.dart';
import 'ui/tools/rest_timer_page.dart';
import 'ui/tools/tools_hub_page.dart';

export 'route_observer.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  // Only the null <-> non-null transition matters to `redirect` below; a
  // refresh on every profile edit races the router against in-flight pops
  // (e.g. saving in ProfileEditPage), silently stranding them on the page.
  ref.listen(profileProvider, (previous, next) {
    if ((previous == null) != (next == null)) refresh.value++;
  });
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/today',
    observers: [routeObserver],
    refreshListenable: refresh,
    redirect: (context, state) {
      final profile = ref.read(profileProvider);
      final onboarding = state.matchedLocation == '/onboarding';
      if (profile == null && !onboarding) return '/onboarding';
      if (profile != null && onboarding) return '/today';
      if (state.matchedLocation == '/weight') return '/records';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return SwipeableBranchContainer(
            currentIndex: navigationShell.currentIndex,
            onIndexChanged: (index) => navigationShell.goBranch(index),
            children: children,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/foods',
                builder: (context, state) => const FoodsPage(),
                routes: [
                  GoRoute(
                    path: 'favorites',
                    builder: (context, state) => const FoodCollectionPage(
                      collection: FoodCollection.favorites,
                    ),
                  ),
                  GoRoute(
                    path: 'presets',
                    builder: (context, state) => const FoodCollectionPage(
                      collection: FoodCollection.presets,
                    ),
                  ),
                  GoRoute(
                    path: 'category',
                    builder: (context, state) {
                      final category = state.uri.queryParameters['name'] ?? '';
                      return FoodCategoryPage(category: category);
                    },
                  ),
                  GoRoute(
                    path: 'custom',
                    builder: (context, state) {
                      final idStr = state.uri.queryParameters['id'];
                      final id = idStr == null ? null : int.tryParse(idStr);
                      final returnId =
                          state.uri.queryParameters['returnId'] == '1';
                      return CustomFoodEditPage(
                        foodId: id,
                        openDetailOnCreate: returnId,
                        initialMealType: MealType.tryParse(
                          state.uri.queryParameters['mealType'],
                        ),
                        openDayMealsAfterAdd:
                            state.uri.queryParameters['openDayMealsAfterAdd'] !=
                            '0',
                        allowTemporary:
                            state.uri.queryParameters['allowTemporary'] == '1',
                      );
                    },
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = int.tryParse(state.pathParameters['id'] ?? '');
                      if (id == null) {
                        return Scaffold(
                          body: Center(child: Text(context.l10n.invalidFood)),
                        );
                      }
                      return FoodDetailPage(
                        foodId: id,
                        initialMealType: MealType.tryParse(
                          state.uri.queryParameters['mealType'],
                        ),
                        openDayMealsAfterAdd:
                            state.uri.queryParameters['openDayMealsAfterAdd'] !=
                            '0',
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/records',
                builder: (context, state) {
                  final tab = state.uri.queryParameters['tab'];
                  final segment = switch (tab) {
                    'train' => RecordsSegment.train,
                    'notes' => RecordsSegment.notes,
                    _ => RecordsSegment.body,
                  };
                  final sub = state.uri.queryParameters['sub'];
                  final trainTab = switch (sub) {
                    'plans' => 0,
                    'library' => 1,
                    'history' => 2,
                    _ => null,
                  };
                  return RecordsPage(
                    initialSegment: segment,
                    initialTrainTab: trainTab,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'notes/edit',
                    builder: (context, state) {
                      final raw = state.uri.queryParameters['date'];
                      DateTime? day;
                      if (raw != null && raw.isNotEmpty) {
                        day = DateTime.tryParse(raw);
                      }
                      return NoteEditPage(
                        date: day,
                        mode: state.uri.queryParameters['mode'] ?? 'record',
                      );
                    },
                  ),
                  GoRoute(
                    path: 'experience',
                    builder: (context, state) => const ExperiencePage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfilePage(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => ProfileEditPage(
                      unlockGoal: state.uri.queryParameters['unlockGoal'],
                    ),
                  ),
                  GoRoute(
                    path: 'pet',
                    builder: (context, state) => const PetHomePage(),
                    routes: [
                      GoRoute(
                        path: 'guide',
                        builder: (context, state) => const PetGuidePage(),
                      ),
                      GoRoute(
                        path: 'history',
                        builder: (context, state) => const PetHistoryPage(),
                      ),
                      GoRoute(
                        path: 'stats',
                        builder: (context, state) => const CutRoundStatsPage(),
                      ),
                      GoRoute(
                        path: 'maintain-history',
                        builder: (context, state) =>
                            const MaintainHistoryPage(),
                      ),
                      GoRoute(
                        path: 'settings',
                        builder: (context, state) => const GoalPickerPage(),
                      ),
                      if (kDebugMode)
                        GoRoute(
                          path: 'lab',
                          builder: (context, state) => const PetLabPage(),
                        ),
                      GoRoute(
                        path: 'goal/:goal',
                        builder: (context, state) => GoalHomeScreen(
                          goal: FitnessGoal.values.byName(
                            state.pathParameters['goal']!,
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'reminders',
                    builder: (context, state) => const RemindersHubPage(),
                  ),
                  GoRoute(
                    path: 'nutrition',
                    builder: (context, state) => const NutritionTargetsPage(),
                    routes: [
                      GoRoute(
                        path: 'strategy',
                        builder: (context, state) => const StrategyPickerPage(),
                        routes: [
                          GoRoute(
                            path: 'configure',
                            builder: (context, state) {
                              final kind = DietStrategyKind.fromStorage(
                                state.uri.queryParameters['kind'],
                              );
                              return StrategyConfigurePage(kind: kind);
                            },
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'maintain',
                        builder: (context, state) =>
                            const MaintainStrategyPickerPage(),
                        routes: [
                          GoRoute(
                            path: 'configure',
                            builder: (context, state) =>
                                const MaintainStrategyConfigurePage(),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'taper',
                        builder: (context, state) => const TaperReviewPage(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'tools',
                    builder: (context, state) => const ToolsHubPage(),
                    routes: [
                      GoRoute(
                        path: 'body-fat',
                        builder: (context, state) => const BodyFatPage(),
                      ),
                      GoRoute(
                        path: 'body-metrics',
                        builder: (context, state) => const BodyMetricsPage(),
                      ),
                      GoRoute(
                        path: 'food-convert',
                        builder: (context, state) => const FoodConvertPage(),
                      ),
                      GoRoute(
                        path: 'rest-timer',
                        builder: (context, state) => const RestTimerPage(),
                      ),
                      GoRoute(
                        path: 'calculator',
                        builder: (context, state) => const CalculatorPage(),
                      ),
                      GoRoute(
                        path: 'energy-convert',
                        builder: (context, state) =>
                            const EnergyUnitConvertPage(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/log-meal',
        builder: (context, state) {
          final idStr = state.uri.queryParameters['foodId'];
          final id = idStr == null ? null : int.tryParse(idStr);
          final mealType = MealType.tryParse(
            state.uri.queryParameters['mealType'],
          );
          // Default true: after add (incl. grams save) open 饮食记录.
          // Daily meals passes openDayMealsAfterSearchAdd=0 so pop returns
          // to the existing day page.
          final openDayMealsAfterSearchAdd =
              state.uri.queryParameters['openDayMealsAfterSearchAdd'] != '0';
          return LogMealPage(
            initialFoodId: id,
            initialMealType: mealType,
            openDayMealsAfterSearchAdd: openDayMealsAfterSearchAdd,
            fromMeal: state.uri.queryParameters['fromMeal'] == '1',
          );
        },
      ),
      GoRoute(
        path: '/meal-preset/:id/add',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.presetNotFound)),
            );
          }
          return PresetFoodAddPage(
            presetId: id,
            initialMealType: MealType.tryParse(
              state.uri.queryParameters['mealType'],
            ),
          );
        },
      ),
      GoRoute(
        path: '/meal-preset/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.presetNotFound)),
            );
          }
          return MealPresetDetailPage(
            presetId: id,
            intoMealType: MealType.tryParse(
              state.uri.queryParameters['mealType'],
            ),
          );
        },
      ),
      // Root-level twins of /foods/custom and /foods/:id. Pushing a shell
      // route (e.g. from /log-meal) would remount StatefulShellRoute on the
      // root navigator and trip Navigator's duplicate page-key assert.
      GoRoute(
        path: '/custom-food',
        builder: (context, state) {
          final idStr = state.uri.queryParameters['id'];
          final id = idStr == null ? null : int.tryParse(idStr);
          final returnId = state.uri.queryParameters['returnId'] == '1';
          return CustomFoodEditPage(
            foodId: id,
            returnFoodIdOnCreate:
                state.uri.queryParameters['returnFoodId'] == '1',
            openDetailOnCreate: returnId,
            initialMealType: MealType.tryParse(
              state.uri.queryParameters['mealType'],
            ),
            openDayMealsAfterAdd:
                state.uri.queryParameters['openDayMealsAfterAdd'] != '0',
            allowTemporary: state.uri.queryParameters['allowTemporary'] == '1',
          );
        },
      ),
      GoRoute(
        path: '/food-detail/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.invalidFood)),
            );
          }
          return FoodDetailPage(
            foodId: id,
            initialMealType: MealType.tryParse(
              state.uri.queryParameters['mealType'],
            ),
            openDayMealsAfterAdd:
                state.uri.queryParameters['openDayMealsAfterAdd'] != '0',
          );
        },
      ),
      GoRoute(
        path: '/day-meals',
        pageBuilder: (context, state) {
          final raw = state.uri.queryParameters['date'];
          final parsed = raw == null ? null : DateTime.tryParse(raw);
          return DailyMealsSheetPage(
            key: state.pageKey,
            date: parsed ?? AppDates.todayLocal(),
          );
        },
      ),
      GoRoute(
        path: '/meal/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              body: Center(child: Text(context.l10n.invalidRecord)),
            );
          }
          return MealDetailPage(entryId: id);
        },
      ),
    ],
  );
});

class FitnessApp extends ConsumerStatefulWidget {
  const FitnessApp({super.key});

  @override
  ConsumerState<FitnessApp> createState() => _FitnessAppState();
}

class _FitnessAppState extends ConsumerState<FitnessApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(remindersProvider.notifier).syncSchedule().catchError((
        Object e,
      ) {
        debugPrint('reminder sync failed: $e');
      });
      // Reading this forces StepServiceNotifier.build() to run, which
      // auto-enables background step tracking on first run (see
      // StepServiceNotifier._load) instead of waiting for the user to find
      // the manual toggle in the Today steps sheet.
      ref.read(stepServiceProvider);
    });
  }

  @override
  void reassemble() {
    super.reassemble();
    // Hot reload can leave UserProfile instances with uninitialized new fields;
    // rehydrate from SharedPreferences.
    ref.read(profileProvider.notifier).reload();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeId = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      locale: locale,
      localeResolutionCallback: (locale, supported) {
        // Follow system language; fall back to English when unsupported.
        if (locale == null) return const Locale('en');
        for (final s in supported) {
          if (s.languageCode == locale.languageCode) return locale;
        }
        return const Locale('en');
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.ofId(themeId),
      routerConfig: router,
      builder: (context, child) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: child,
      ),
    );
  }
}
