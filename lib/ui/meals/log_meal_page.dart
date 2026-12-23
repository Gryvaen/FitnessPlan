import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/db.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import '../theme/app_theme.dart';
import '../theme/macro_color.dart';
import '../foods/food_category_art.dart';
import '../theme/sport_chrome.dart';
import '../widgets/expanding_search.dart';
import '../widgets/food_name_link.dart';
import '../widgets/form_options.dart';
import '../widgets/macro_row.dart';
import '../widgets/search_field_focus.dart';
import '../widgets/water_portion_chips.dart';
import 'daily_meals_page.dart';

class LogMealPage extends ConsumerStatefulWidget {
  const LogMealPage({
    super.key,
    this.initialFoodId,
    this.initialMealType,

    /// When true (default), leave 记一笔 by opening 饮食记录. Set false only
    /// when 记一笔 was pushed from [DailyMealsPage] so a plain pop returns
    /// there without stacking a second copy.
    this.openDayMealsAfterSearchAdd = true,

    /// True when opened from one meal's add button: a preset picked here
    /// is logged entirely under the selected meal instead of per item.
    this.fromMeal = false,
  });

  final int? initialFoodId;
  final MealType? initialMealType;
  final bool openDayMealsAfterSearchAdd;
  final bool fromMeal;

  @override
  ConsumerState<LogMealPage> createState() => _LogMealPageState();
}

enum _BrowseCategory { presets, favorites, recent }

class _LogMealPageState extends ConsumerState<LogMealPage> {
  FoodItem? _selected;
  MealType _mealType = MealType.lunch;
  double _grams = 100;
  bool _saving = false;
  List<FoodItem> _results = [];
  List<FoodItem> _recent = [];
  List<FoodItem> _favorites = [];
  List<FoodServing> _servings = [];
  bool _loadingFoods = true;
  bool _searching = false;
  int _searchVersion = 0;
  String _query = '';
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  /// The search box rests as its icon (same as 食材); tapping it slides the
  /// box open without focusing it. It stays open while there is a keyword.
  bool _searchOpen = false;
  _BrowseCategory _browseCategory = _BrowseCategory.recent;

  bool get _hasQuery => _query.isNotEmpty;

  /// Folds the box back to its icon once it is idle: unfocused, no keyword.
  void _foldIdleSearch() {
    if (!_searchOpen || _searchFocus.hasFocus || _hasQuery) return;
    setState(() => _searchOpen = false);
  }

  void _onSearchFocusChanged() {
    if (!_searchFocus.hasFocus) _foldIdleSearch();
  }

  /// Clears the keyword and folds the box.
  void _clearSearch() {
    _searchFocus.unfocus();
    _searchController.clear();
    _search('');
    setState(() => _searchOpen = false);
  }

  @override
  void initState() {
    super.initState();
    suppressInitialSearchFocus(_searchFocus);
    _searchFocus.addListener(_onSearchFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final day = ref.read(selectedDayProvider);
      if (!AppDates.isLocalToday(day)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.pastDayReadOnly)));
        context.pop();
        return;
      }
      _bootstrap();
    });
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onSearchFocusChanged);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final memory = ref.read(formMemoryRepositoryProvider).loadMealDefaults();
    if (mounted) {
      setState(() {
        _mealType = widget.initialMealType ?? memory.mealType;
      });
    }
    try {
      await ref.read(foodsSeedProvider.future);
      final repo = ref.read(foodRepositoryProvider);
      final recent = await repo.recentFoods();
      final favorites = await repo.favorites();
      if (widget.initialFoodId != null) {
        final food = await repo.byId(widget.initialFoodId!);
        if (mounted && food != null) await _selectFood(food);
      }
      if (!mounted) return;
      setState(() {
        _recent = recent;
        _favorites = favorites;
        _loadingFoods = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingFoods = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.loadFoodsFailed('$e'))),
      );
    }
  }

  Future<void> _selectFood(FoodItem food) async {
    _searchFocus.unfocus();
    final repo = ref.read(foodRepositoryProvider);
    final servings = await repo.listServings(food.id);
    final lastGrams = await repo.lastGramsFor(food.id);
    if (!mounted) return;
    setState(() {
      _selected = food;
      _servings = servings;
      // Per-food memory: prefill with what was logged last time for this
      // exact food; first-time water logs start at 250 ml, others at 100 g.
      _grams = food.defaultLogGrams(lastGrams);
    });
  }

  Future<void> _persistMealDefaults() {
    return ref
        .read(formMemoryRepositoryProvider)
        .saveMealDefaults(mealType: _mealType, grams: _grams);
  }

  /// Leaves 记一笔 after a successful add (search / custom / grams save /
  /// preset): land on 饮食记录. From Today's "+" that means replacing 记一笔
  /// with the day page; from 饮食记录 itself just pop.
  void _finishAfterAdd() {
    unfocusForNavigation();
    final day = ref.read(selectedDayProvider);
    if (widget.openDayMealsAfterSearchAdd) {
      context.pushReplacement(dailyMealsPath(day));
    } else {
      context.pop();
    }
  }

  Future<void> _openCustomFood() async {
    // Must stay on a root route: /log-meal is outside the shell, and pushing
    // /foods/custom would remount StatefulShellRoute (duplicate page key).
    // Same as search: log on the detail page, then leave 记一笔 — never the
    // grams sheet (that is only for recent / favorites).
    final added = await withoutSearchFocus(
      focus: _searchFocus,
      action: () => context.push<bool>(
        Uri(
          path: '/custom-food',
          queryParameters: {
            'returnId': '1',
            'mealType': _mealType.name,
            if (!widget.openDayMealsAfterSearchAdd) 'openDayMealsAfterAdd': '0',
            // The meal dropdown above always names the target meal, so a
            // temporary record can be logged from any 记一笔 entry.
            'allowTemporary': '1',
          },
        ).toString(),
      ),
    );
    if (!mounted || added != true) return;
    _finishAfterAdd();
  }

  Future<void> _refreshFavorites() async {
    final favorites = await ref.read(foodRepositoryProvider).favorites();
    if (mounted) setState(() => _favorites = favorites);
  }

  Future<void> _refreshRecent() async {
    final recent = await ref.read(foodRepositoryProvider).recentFoods();
    if (mounted) setState(() => _recent = recent);
  }

  Future<void> _refreshCachedFoods() async {
    await _refreshFavorites();
    await _refreshRecent();
    final selected = _selected;
    if (selected == null || !mounted) return;
    final fresh = await ref.read(foodRepositoryProvider).byId(selected.id);
    if (mounted && fresh != null) setState(() => _selected = fresh);
  }

  Future<bool> _confirmSwipeDelete({
    required String title,
    required String body,
  }) async {
    final l10n = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.delete),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _toggleFavorite(int foodId) async {
    try {
      await ref.read(foodRepositoryProvider).toggleFavorite(foodId);
      await _refreshFavorites();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.operationFailed('$e'))),
      );
    }
  }

  Widget _swipeDelete({
    required Key key,
    required Future<bool> Function() confirm,
    required Future<void> Function() onRemove,
    required Widget child,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: key,
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: scheme.error,
        child: const InkIcon(InkGlyph.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => confirm(),
      onDismissed: (_) async {
        try {
          await onRemove();
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.operationFailed('$e'))),
          );
        }
      },
      child: child,
    );
  }

  /// Recent / favorites (already selected) open detail then stay on the grams
  /// sheet when returning. Search and custom-create use the detail add flow.
  Future<void> _openFoodDetailKeepSelection(FoodItem food) async {
    final added = await withoutSearchFocus(
      focus: _searchFocus,
      action: () => openFoodDetail<bool>(
        context,
        food.id,
        mealType: _mealType,
        openDayMealsAfterAdd: widget.openDayMealsAfterSearchAdd,
      ),
    );
    if (!mounted) return;
    if (added == true) {
      // Food detail only pops true when openDayMealsAfterSearchAdd is false.
      _finishAfterAdd();
      return;
    }
    final updated = await ref.read(foodRepositoryProvider).byId(food.id);
    if (!mounted || updated == null) return;
    await _selectFood(updated);
    await _refreshFavorites();
  }

  /// Search → food detail: after logging, return to the existing day meals
  /// page, or open it when this flow started from Today. Otherwise keep the
  /// query here with the field unfocused.
  Future<void> _openFoodDetailFromSearch(FoodItem food) async {
    final added = await withoutSearchFocus(
      focus: _searchFocus,
      action: () => openFoodDetail<bool>(
        context,
        food.id,
        mealType: _mealType,
        openDayMealsAfterAdd: widget.openDayMealsAfterSearchAdd,
      ),
    );
    if (!mounted) return;
    await _refreshFavorites();
    if (!mounted) return;
    if (added == true) {
      _finishAfterAdd();
      return;
    }
  }

  /// Optional nutrients worth showing under the macro columns.
  List<String> _extraNutrition(MacroIntake preview, AppLocalizations l10n) => [
    if (preview.saturatedFatG > 0)
      '${l10n.saturatedFat} ${preview.saturatedFatG.toStringAsFixed(1)}',
    if (preview.sugarG > 0)
      '${l10n.sugar} ${preview.sugarG.toStringAsFixed(1)}',
    if (preview.fiberG > 0)
      '${l10n.fiber} ${preview.fiberG.toStringAsFixed(1)}',
    if (preview.sodiumMg > 0)
      '${l10n.sodium} ${preview.sodiumMg.toStringAsFixed(0)}mg',
    if (preview.calciumMg > 0)
      '${l10n.calcium} ${preview.calciumMg.toStringAsFixed(0)}mg',
    if (preview.alcoholG > 0)
      '${l10n.alcohol} ${preview.alcoholG.toStringAsFixed(1)}',
  ];

  Future<void> _search(String q) async {
    final version = ++_searchVersion;
    final trimmed = q.trim();
    if (!mounted) return;
    setState(() {
      _query = trimmed;
      _searching = trimmed.isNotEmpty;
      if (trimmed.isEmpty) {
        _results = [];
        _loadingFoods = false;
      } else {
        _loadingFoods = true;
      }
    });
    if (trimmed.isEmpty) return;
    final list = await ref.read(foodRepositoryProvider).search(trimmed);
    if (!mounted || version != _searchVersion) return;
    setState(() {
      _results = list;
      _loadingFoods = false;
    });
  }

  MacroIntake? get _preview {
    final food = _selected;
    if (food == null || _grams <= 0) return null;
    return MacroIntake.fromGrams(
      grams: _grams,
      kcalPer100: food.kcalPer100,
      proteinPer100: food.proteinPer100,
      carbPer100: food.carbPer100,
      fatPer100: food.fatPer100,
      alcoholPer100: food.alcoholPer100,
      fiberPer100: food.fiberPer100,
      sodiumMgPer100: food.sodiumMgPer100,
      sugarPer100: food.sugarPer100,
      saturatedFatPer100: food.saturatedFatPer100,
      calciumMgPer100: food.calciumMgPer100,
    );
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final food = _selected;
    if (food == null || _grams <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.selectFoodAndGrams)));
      return;
    }
    final day = ref.read(selectedDayProvider);
    if (!AppDates.isLocalToday(day)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.pastDayReadOnly)));
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(mealRepositoryProvider)
          .add(date: day, mealType: _mealType, food: food, grams: _grams);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.loggedInto(l10n.today))));
        _finishAfterAdd();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.saveFailed('$e'))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Grams sheet is only entered from recent / favorites.
  Widget _foodTile(FoodItem f, {String? badge}) {
    final theme = Theme.of(context);
    return ListTile(
      title: Text(
        f.displayName(context),
        style: theme.textTheme.rowTitle?.copyWith(
          color: dominantMacroColor(
            carbG: f.carbPer100,
            proteinG: f.proteinPer100,
            fatG: f.fatPer100,
          ),
        ),
      ),
      subtitle: Text(
        [?badge, f.category, '${f.kcalPer100.round()} kcal/100g'].join(' · '),
        style: theme.textTheme.meta,
      ),
      onTap: () => _selectFood(f),
    );
  }

  Widget _searchFoodTile(FoodItem f) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isFav = ref.watch(foodFavoriteProvider(f.id)).value ?? false;
    return ListTile(
      key: ValueKey('search-food-${f.id}'),
      title: FoodNameLink(
        name: f.displayName(context),
        foodId: f.id,
        carbG: f.carbPer100,
        proteinG: f.proteinPer100,
        fatG: f.fatPer100,
        style: theme.textTheme.rowTitle,
        onTap: () => _openFoodDetailFromSearch(f),
      ),
      subtitle: Text(
        [f.category, '${f.kcalPer100.round()} kcal/100g'].join(' · '),
        style: theme.textTheme.meta,
      ),
      trailing: PlainIconAction(
        iconWidget: InkIcon(
          isFav ? InkGlyph.star : InkGlyph.starOutline,
          size: 20,
          color: AppColors.favorite,
        ),
        label: isFav ? l10n.unfavorite : l10n.favorites,
        color: AppColors.favorite,
        size: 20,
        onPressed: () => _toggleFavorite(f.id),
      ),
      onTap: () => _openFoodDetailFromSearch(f),
    );
  }

  Widget _categoryButton(_BrowseCategory category) {
    final l10n = context.l10n;
    final (label, glyph) = switch (category) {
      _BrowseCategory.presets => (l10n.mealPresets, InkGlyph.restaurant),
      _BrowseCategory.favorites => (l10n.favorites, InkGlyph.starOutline),
      _BrowseCategory.recent => (l10n.recentlyEaten, InkGlyph.history),
    };
    final selected = _browseCategory == category;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: IconButton(
        key: ValueKey('log-meal-category-${category.name}'),
        tooltip: label,
        style: IconButton.styleFrom(
          fixedSize: const Size(48, 48),
          backgroundColor: selected ? colors.secondaryContainer : null,
        ),
        icon: InkIcon(
          glyph,
          color: selected
              ? colors.onSecondaryContainer
              : foodUtilityIconColor(context),
        ),
        onPressed: () => setState(() => _browseCategory = category),
      ),
    );
  }

  Widget _browseList() {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final presetsAsync = ref.watch(mealPresetsProvider);
    final sections = <Widget>[];

    presetsAsync.whenData((presets) {
      if (_browseCategory != _BrowseCategory.presets) return;
      for (final p in presets) {
        sections.add(
          _swipeDelete(
            key: ValueKey('preset-${p.id}'),
            confirm: () => _confirmSwipeDelete(
              title: l10n.delete,
              body: l10n.confirmDeletePlan(p.name),
            ),
            onRemove: () async {
              await ref.read(mealPresetRepositoryProvider).deletePreset(p.id);
            },
            child: ListTile(
              leading: const InkIcon(InkGlyph.restaurant),
              title: Text(p.name),
              onTap: () => context.push(
                widget.fromMeal
                    ? '/meal-preset/${p.id}?mealType=${_mealType.name}'
                    : '/meal-preset/${p.id}',
              ),
            ),
          ),
        );
      }
    });

    if (_browseCategory == _BrowseCategory.favorites) {
      // 和食材页「最近」一致：按名字颜色排 红 → 蓝 → 黄，同色保持原顺序。
      for (final f in sortFoodsByDominantMacro(_favorites)) {
        sections.add(
          _swipeDelete(
            key: ValueKey('fav-${f.id}'),
            confirm: () => _confirmSwipeDelete(
              title: l10n.removeFavorite,
              body: l10n.confirmRemoveFavorite(f.name),
            ),
            onRemove: () async {
              await ref.read(foodRepositoryProvider).toggleFavorite(f.id);
              await _refreshFavorites();
            },
            child: _foodTile(f, badge: l10n.badgeFavorite),
          ),
        );
      }
    }
    if (_browseCategory == _BrowseCategory.recent) {
      for (final f in sortFoodsByDominantMacro(_recent)) {
        sections.add(
          _swipeDelete(
            key: ValueKey('recent-${f.id}'),
            confirm: () => _confirmSwipeDelete(
              title: l10n.removeFromRecent,
              body: l10n.confirmRemoveFromRecent(f.name),
            ),
            onRemove: () async {
              await ref.read(foodRepositoryProvider).hideFromRecent(f.id);
              await _refreshRecent();
            },
            child: _foodTile(f, badge: l10n.badgeRecent),
          ),
        );
      }
    }
    if (_browseCategory == _BrowseCategory.presets && presetsAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sections.isEmpty) {
      final message = switch (_browseCategory) {
        _BrowseCategory.presets => l10n.noPresets,
        _BrowseCategory.favorites => l10n.noFavorites,
        _BrowseCategory.recent => l10n.noRecentFoods,
      };
      return Center(child: Text(message, style: theme.textTheme.meta));
    }
    return ListView(children: sections);
  }

  @override
  Widget build(BuildContext context) {
    // Keep the cached browse lists in step with edits made anywhere else.
    ref.listen(favoriteFoodsProvider, (_, next) {
      final favorites = next.value;
      if (favorites != null) setState(() => _favorites = favorites);
    });
    ref.listen(recentFoodsProvider, (_, next) {
      final recent = next.value;
      if (recent != null) setState(() => _recent = recent);
    });
    ref.listen(foodCatalogChangesProvider, (previous, next) {
      if (previous == null || !previous.hasValue || !next.hasValue) return;
      if (previous.value == next.value) return;
      _refreshCachedFoods();
    });
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final preview = _preview;
    final day = ref.watch(selectedDayProvider);
    final dayLabel = AppDates.isLocalToday(day)
        ? l10n.todayWord
        : AppDates.md(day, locale);

    return PopScope(
      canPop: _selected == null,
      onPopInvokedWithResult: (didPop, _) {
        unfocusForNavigation();
        _searchFocus.unfocus();
        if (!didPop && _selected != null) {
          setState(() {
            _selected = null;
            _servings = [];
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.logMealTitle(dayLabel)),
          actions: [
            IconButton(
              tooltip: l10n.addCustomFood,
              icon: const InkIcon(InkGlyph.autoFix, size: 29),
              onPressed: _openCustomFood,
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.listPage),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppDropdown<MealType>(
                    label: l10n.mealType,
                    value: _mealType,
                    items: MealType.values,
                    itemLabel: (e) => e.label(l10n),
                    onChanged: (v) {
                      setState(() => _mealType = v);
                      _persistMealDefaults();
                    },
                  ),
                  const SizedBox(height: AppSpacing.field),
                  if (_selected != null) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: FoodNameLink(
                        name: _selected!.displayName(context),
                        foodId: _selected!.id,
                        carbG: _selected!.carbPer100,
                        proteinG: _selected!.proteinPer100,
                        fatG: _selected!.fatPer100,
                        style: theme.textTheme.sectionTitle,
                        onTap: () => _openFoodDetailKeepSelection(_selected!),
                      ),
                      subtitle: Text(
                        '${_selected!.kcalPer100.round()} kcal / 100${_selected!.quantityUnit}',
                        style: theme.textTheme.meta,
                      ),
                      onTap: () => _openFoodDetailKeepSelection(_selected!),
                    ),
                    if (_selected!.countsAsWater) ...[
                      WaterPortionChips(
                        selectedMl: _grams,
                        onSelected: (ml) {
                          setState(() => _grams = ml);
                          _persistMealDefaults();
                        },
                      ),
                      const SizedBox(height: AppSpacing.field),
                    ],
                    if (_servings.isNotEmpty) ...[
                      Text(
                        l10n.commonPortions,
                        style: theme.textTheme.subsectionTitle,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final s in _servings)
                            SoftChip(
                              label:
                                  '${s.label} · ${s.grams.round()}${_selected!.quantityUnit}',
                              selected: (_grams - s.grams).abs() < 0.01,
                              color: (_grams - s.grams).abs() < 0.01
                                  ? null
                                  : theme.colorScheme.surfaceContainerHighest,
                              foreground: (_grams - s.grams).abs() < 0.01
                                  ? null
                                  : theme.colorScheme.onSurfaceVariant,
                              onTap: () {
                                setState(() => _grams = s.grams);
                                _persistMealDefaults();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.field),
                    ],
                    AppDropdown<double>(
                      label: _selected!.quantityLabel(l10n),
                      value: FormOptions.snapDouble(
                        FormOptions.mealGrams(),
                        _grams,
                      ),
                      items: FormOptions.mealGrams(),
                      suffixText: _selected!.quantityUnit,
                      itemLabel: formatKg,
                      onChanged: (v) {
                        setState(() => _grams = v);
                        _persistMealDefaults();
                      },
                    ),
                    if (preview != null) ...[
                      const SizedBox(height: AppSpacing.section),
                      Text(
                        l10n.nutritionResult,
                        style: theme.textTheme.subsectionTitle,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${preview.calories.round()}',
                            style: theme.textTheme.statValue,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'kcal · ${_grams.round()} ${_selected!.quantityUnit}',
                            style: theme.textTheme.statUnit,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.field),
                      MacroRow(
                        protein: preview.proteinG,
                        carb: preview.carbG,
                        fat: preview.fatG,
                      ),
                      if (_extraNutrition(preview, l10n).isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.field),
                        Text(
                          _extraNutrition(preview, l10n).join(' · '),
                          style: theme.textTheme.meta,
                        ),
                      ],
                    ],
                    const SizedBox(height: AppSpacing.section),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? l10n.saving : l10n.save),
                    ),
                  ] else ...[
                    // Tapping anywhere else folds an open-but-empty box.
                    TapRegion(
                      onTapOutside: (_) {
                        if (_hasQuery) return;
                        _searchFocus.unfocus();
                        _foldIdleSearch();
                      },
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          ExcludeSemantics(
                            excluding: _searchOpen || _hasQuery,
                            child: ExcludeFocus(
                              excluding: _searchOpen || _hasQuery,
                              child: IgnorePointer(
                                ignoring: _searchOpen || _hasQuery,
                                child: Row(
                                  children: [
                                    const SizedBox(
                                      width: ExpandingSearch.collapsedWidth,
                                    ),
                                    for (final category
                                        in _BrowseCategory.values)
                                      _categoryButton(category),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          ExpandingSearch(
                            expanded: _searchOpen || _hasQuery,
                            openKey: const ValueKey('log-meal-search-open'),
                            tooltip: l10n.searchFood,
                            onExpand: () => setState(() => _searchOpen = true),
                            child: UnfocusOnKeyboardHide(
                              focusNode: _searchFocus,
                              child: TextField(
                                key: const ValueKey('log-meal-search'),
                                controller: _searchController,
                                focusNode: _searchFocus,
                                decoration: InputDecoration(
                                  hintText: l10n.searchFood,
                                  prefixIcon: InkIcon(
                                    InkGlyph.search,
                                    color: foodUtilityIconColor(context),
                                  ),
                                  suffixIcon: _hasQuery
                                      ? IconButton(
                                          icon: InkIcon(
                                            InkGlyph.close,
                                            color: foodUtilityIconColor(
                                              context,
                                            ),
                                          ),
                                          onPressed: _clearSearch,
                                        )
                                      : null,
                                ),
                                onChanged: _search,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_selected == null)
              Expanded(
                child: _loadingFoods
                    ? const Center(child: CircularProgressIndicator())
                    : _searching
                    ? (_results.isEmpty
                          ? Center(
                              child: Text(
                                _query.isEmpty
                                    ? l10n.searchFood
                                    : l10n.noFoodFound,
                                style: theme.textTheme.meta,
                              ),
                            )
                          : ListView.builder(
                              itemCount: _results.length,
                              itemBuilder: (context, i) {
                                final f = _results[i];
                                return _searchFoodTile(f);
                              },
                            ))
                    : _browseList(),
              ),
          ],
        ),
      ),
    );
  }
}
