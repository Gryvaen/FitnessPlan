import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/db.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import '../meals/daily_meals_page.dart';
import '../theme/app_theme.dart';
import '../theme/macro_color.dart';
import '../widgets/form_options.dart';
import '../widgets/macro_row.dart';
import '../widgets/search_field_focus.dart';
import '../widgets/water_portion_chips.dart';

class FoodDetailPage extends ConsumerStatefulWidget {
  const FoodDetailPage({
    super.key,
    required this.foodId,
    this.initialMealType,
    this.openDayMealsAfterAdd = true,
  });

  final int foodId;

  /// When opened from "add breakfast/lunch/…" flows, prefer this over the
  /// clock-based default so the bottom chips match the section the user tapped.
  final MealType? initialMealType;

  /// After a successful "add to meal", open 饮食记录. Set false only when the
  /// caller already sits on that page (记一笔 from [DailyMealsPage]) so a
  /// plain `pop(true)` lets the caller return without stacking a second copy.
  final bool openDayMealsAfterAdd;

  @override
  ConsumerState<FoodDetailPage> createState() => _FoodDetailPageState();
}

class _FoodDetailPageState extends ConsumerState<FoodDetailPage> {
  FoodItem? _food;
  List<FoodServing> _servings = [];
  bool _loading = true;
  bool _saving = false;
  double _grams = 100;
  MealType _mealType = MealType.lunch;

  @override
  void initState() {
    super.initState();
    _mealType = widget.initialMealType ?? MealType.suggestedFor(DateTime.now());
    _reload();
  }

  Future<void> _reload() async {
    final repo = ref.read(foodRepositoryProvider);
    final food = await repo.byId(widget.foodId);
    final servings = food == null
        ? <FoodServing>[]
        : await repo.listServings(widget.foodId);
    final lastGrams = food == null
        ? null
        : await repo.lastGramsFor(widget.foodId);
    if (!mounted) return;
    setState(() {
      _food = food;
      _servings = servings;
      _loading = false;
      // Per-food memory: prefill with what was logged last time for this
      // exact food; first-time water logs start at 250 ml, others at 100 g.
      _grams = food?.defaultLogGrams(lastGrams) ?? 100;
    });
  }

  Future<void> _refreshFood() async {
    final repo = ref.read(foodRepositoryProvider);
    final food = await repo.byId(widget.foodId);
    final servings = food == null
        ? <FoodServing>[]
        : await repo.listServings(food.id);
    if (!mounted) return;
    setState(() {
      _food = food;
      _servings = servings;
    });
  }

  void _stepGrams(double delta) {
    setState(() => _grams = (_grams + delta).clamp(5, 3000));
  }

  /// Land on 饮食记录 after logging from food detail (any entry path).
  void _finishAfterAdd() {
    unfocusForNavigation();
    if (!widget.openDayMealsAfterAdd) {
      // true → caller (记一笔 from 饮食记录) pops back to the existing page.
      context.pop(true);
      return;
    }

    // Food detail always logs onto today, so land on today's 饮食记录 even
    // when the detail was opened from a past day's record.
    final dayPath = dailyMealsPath(AppDates.todayLocal());
    final router = GoRouter.of(context);
    final path = GoRouterState.of(context).uri.path;

    if (path == '/foods' || path.startsWith('/foods/')) {
      // Shell foods stack: drop this detail, then open 饮食记录 on top.
      router.pop();
      router.push(dayPath);
      return;
    }

    // Root twin (/food-detail): may sit above 记一笔 / custom-food / tools.
    // Reset to Today then push so intermediate pages are not left underneath.
    router.go('/today');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      router.push(dayPath);
    });
  }

  Future<void> _addToMeal() async {
    final food = _food;
    if (food == null || _saving) return;
    final l10n = context.l10n;
    // Past days are read-only, so "add" from a past day's record (or while
    // Today is browsing a past day) logs onto today instead of refusing.
    final day = AppDates.todayLocal();
    setState(() => _saving = true);
    try {
      await ref
          .read(mealRepositoryProvider)
          .add(date: day, mealType: _mealType, food: food, grams: _grams);
      ref
          .read(formMemoryRepositoryProvider)
          .saveMealDefaults(mealType: _mealType, grams: _grams);
      if (!mounted) return;
      if (ref.read(selectedDayProvider) != day) {
        ref.read(selectedDayProvider.notifier).goToToday();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mealLoggedTo(_mealType.label(l10n)))),
      );
      _finishAfterAdd();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.saveFailed('$e'))));
      }
    }
  }

  Future<void> _addServing() async {
    final l10n = context.l10n;
    final labelCtrl = TextEditingController();
    final labelFocus = FocusNode();
    suppressInitialTextFocus(labelFocus);
    final manualCtrl = TextEditingController();
    double grams = 100;
    bool useManual = false;
    String? manualError;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(l10n.addCommonPortion),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                focusNode: labelFocus,
                decoration: InputDecoration(
                  labelText: l10n.name,
                  hintText: l10n.portionNameHint,
                ),
              ),
              const SizedBox(height: 12),
              AppDropdown<double>(
                label: _food!.quantityLabel(l10n),
                value: FormOptions.snapDouble(FormOptions.mealGrams(), grams),
                items: FormOptions.mealGrams(),
                suffixText: _food!.quantityUnit,
                itemLabel: formatKg,
                onChanged: (v) => setLocal(() => grams = v),
              ),
              InkWell(
                onTap: () => setLocal(() {
                  useManual = !useManual;
                  if (!useManual) {
                    manualCtrl.clear();
                    manualError = null;
                  }
                }),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Expanded(child: Divider(height: 1)),
                      InkIcon(
                        useManual ? InkGlyph.collapse : InkGlyph.expand,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              if (useManual)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: manualCtrl,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      labelText: _food!.countsAsWater
                          ? l10n.manualVolumeToggle
                          : l10n.manualGramsToggle,
                      suffixText: _food!.quantityUnit,
                      errorText: manualError,
                    ),
                    onChanged: (_) {
                      if (manualError != null) {
                        setLocal(() => manualError = null);
                      }
                    },
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (useManual) {
                  final parsed = double.tryParse(manualCtrl.text.trim());
                  if (parsed == null || parsed <= 0) {
                    setLocal(
                      () => manualError = _food!.countsAsWater
                          ? l10n.invalidVolumeValue
                          : l10n.invalidGramsValue,
                    );
                    return;
                  }
                  grams = parsed;
                }
                Navigator.pop(ctx, true);
              },
              child: Text(l10n.add),
            ),
          ],
        ),
      ),
    );
    final label = labelCtrl.text;
    // Defer dispose until after the dialog route finishes unmounting.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      labelCtrl.dispose();
      labelFocus.dispose();
      manualCtrl.dispose();
    });
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(foodRepositoryProvider)
          .addServing(foodId: widget.foodId, label: label, grams: grams);
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _deleteFood() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteCustomFood),
        content: Text(l10n.deleteCustomFoodBody),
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
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(foodRepositoryProvider).deleteCustom(widget.foodId);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Edits made elsewhere (or a delete) refresh the macros/servings shown,
    // keeping the grams the user has dialled in.
    ref.listen(foodCatalogChangesProvider, (previous, next) {
      if (previous == null || !previous.hasValue || !next.hasValue) return;
      if (previous.value == next.value) return;
      _refreshFood();
    });
    final favAsync = ref.watch(foodFavoriteProvider(widget.foodId));
    final l10n = context.l10n;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final food = _food;
    if (food == null || food.isTemporary) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.foodNotFound)),
      );
    }
    final theme = Theme.of(context);
    final isFav = favAsync.value ?? false;
    final intake = MacroIntake.fromGrams(
      grams: _grams,
      kcalPer100: food.kcalPer100,
      proteinPer100: food.proteinPer100,
      carbPer100: food.carbPer100,
      fatPer100: food.fatPer100,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          food.displayName(context),
          style: TextStyle(
            color: dominantMacroColor(
              carbG: food.carbPer100,
              proteinG: food.proteinPer100,
              fatG: food.fatPer100,
            ),
          ),
        ),
        actions: [
          if (food.isCustom) ...[
            IconButton(
              tooltip: l10n.edit,
              icon: const InkIcon(InkGlyph.edit),
              onPressed: () async {
                // Root twin so edit works when this page sits on /food-detail.
                await context.push('/custom-food?id=${food.id}');
                await _reload();
              },
            ),
            IconButton(
              tooltip: l10n.delete,
              icon: const InkIcon(InkGlyph.delete),
              onPressed: _deleteFood,
            ),
          ],
          IconButton(
            tooltip: isFav ? l10n.unfavorite : l10n.favorites,
            icon: InkIcon(
              isFav ? InkGlyph.star : InkGlyph.starOutline,
              color: AppColors.favorite,
            ),
            onPressed: () async {
              try {
                await ref
                    .read(foodRepositoryProvider)
                    .toggleFavorite(widget.foodId);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.operationFailed('$e'))),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.formPage,
          AppSpacing.compact,
          AppSpacing.formPage,
          AppSpacing.section,
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${food.kcalPer100.round()}',
                style: theme.textTheme.statValue,
              ),
              const SizedBox(width: 6),
              Text(
                'kcal / 100${food.quantityUnit}',
                style: theme.textTheme.statUnit,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            food.category.localizedCategory(l10n),
            style: theme.textTheme.meta?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          MacroRow(
            protein: food.proteinPer100,
            carb: food.carbPer100,
            fat: food.fatPer100,
            unitSuffix: '/ 100${food.quantityUnit}',
          ),
          if (_extraRows(food, l10n).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            Text(food.per100Label(l10n), style: theme.textTheme.sectionTitle),
            for (final (label, value) in _extraRows(food, l10n))
              _kv(theme, label, value),
          ],
          const SizedBox(height: AppSpacing.section),
          Text(l10n.servingSize, style: theme.textTheme.sectionTitle),
          const SizedBox(height: AppSpacing.compact),
          _GramsStepper(
            grams: _grams,
            unit: food.quantityUnit,
            onStep: _stepGrams,
          ),
          if (food.countsAsWater) ...[
            const SizedBox(height: AppSpacing.compact),
            WaterPortionChips(
              selectedMl: _grams,
              onSelected: (ml) => setState(() => _grams = ml),
            ),
          ],
          const SizedBox(height: AppSpacing.section),
          Text(l10n.nutritionResult, style: theme.textTheme.sectionTitle),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${intake.calories.round()}',
                style: theme.textTheme.statValue,
              ),
              const SizedBox(width: 6),
              Text(
                'kcal · ${_grams.round()} ${food.quantityUnit}',
                style: theme.textTheme.statUnit,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.field),
          MacroRow(
            protein: intake.proteinG,
            carb: intake.carbG,
            fat: intake.fatG,
          ),
          const SizedBox(height: AppSpacing.section),
          Row(
            children: [
              Text(l10n.commonPortions, style: theme.textTheme.sectionTitle),
              const Spacer(),
              TextButton.icon(
                onPressed: _addServing,
                icon: const InkIcon(InkGlyph.add, size: 18),
                label: Text(l10n.add),
              ),
            ],
          ),
          if (_servings.isEmpty)
            Text(l10n.noPortionsHint, style: theme.textTheme.meta)
          else
            for (final s in _servings)
              Dismissible(
                key: ValueKey(s.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  color: theme.colorScheme.error,
                  child: const InkIcon(InkGlyph.delete, color: Colors.white),
                ),
                confirmDismiss: (_) async =>
                    await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(l10n.deleteCommonPortion),
                        content: Text(l10n.confirmDeleteCommonPortion(s.label)),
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
                    true,
                onDismissed: (_) async {
                  await ref.read(foodRepositoryProvider).deleteServing(s.id);
                  await _reload();
                },
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.label, style: theme.textTheme.rowTitle),
                  subtitle: Text(
                    '${s.grams.round()} ${food.quantityUnit}',
                    style: theme.textTheme.meta,
                  ),
                  trailing: const InkIcon(InkGlyph.chevronRight),
                  onTap: () => setState(() => _grams = s.grams),
                ),
              ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.formPage,
          8,
          AppSpacing.formPage,
          12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final t in MealType.values)
                  ChoiceChip(
                    label: Text(t.label(l10n)),
                    selected: _mealType == t,
                    onSelected: (_) => setState(() => _mealType = t),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.compact),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _addToMeal,
                child: Text(l10n.mealAddedTo(_mealType.label(l10n))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<(String, String)> _extraRows(FoodItem food, AppLocalizations l10n) => [
    if (food.saturatedFatPer100 > 0)
      (l10n.saturatedFat, '${food.saturatedFatPer100.toStringAsFixed(1)} g'),
    if (food.sugarPer100 > 0)
      (l10n.sugar, '${food.sugarPer100.toStringAsFixed(1)} g'),
    if (food.fiberPer100 > 0)
      (l10n.fiber, '${food.fiberPer100.toStringAsFixed(1)} g'),
    if (food.sodiumMgPer100 > 0)
      (l10n.sodium, '${food.sodiumMgPer100.toStringAsFixed(0)} mg'),
    if (food.calciumMgPer100 > 0)
      (l10n.calcium, '${food.calciumMgPer100.toStringAsFixed(0)} mg'),
    if (food.alcoholPer100 > 0)
      (l10n.alcohol, '${food.alcoholPer100.toStringAsFixed(1)} g'),
  ];

  Widget _kv(ThemeData theme, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.rowTitle),
        Text(value, style: theme.textTheme.rowValue),
      ],
    ),
  );
}

class _GramsStepper extends StatelessWidget {
  const _GramsStepper({
    required this.grams,
    required this.onStep,
    required this.unit,
  });

  final double grams;
  final String unit;
  final ValueChanged<double> onStep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _GramStepButton(
          glyph: InkGlyph.remove,
          iconSize: 28,
          onPressed: () => onStep(-50),
        ),
        _GramStepButton(
          glyph: InkGlyph.remove,
          iconSize: 18,
          onPressed: () => onStep(-5),
        ),
        Expanded(
          child: Text(
            '${grams.round()} $unit',
            textAlign: TextAlign.center,
            style: theme.textTheme.sectionTitle,
          ),
        ),
        _GramStepButton(
          glyph: InkGlyph.add,
          iconSize: 18,
          onPressed: () => onStep(5),
        ),
        _GramStepButton(
          glyph: InkGlyph.add,
          iconSize: 28,
          onPressed: () => onStep(50),
        ),
      ],
    );
  }
}

class _GramStepButton extends StatelessWidget {
  const _GramStepButton({
    required this.glyph,
    required this.iconSize,
    required this.onPressed,
  });

  final InkGlyph glyph;
  final double iconSize;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      onPressed: onPressed,
      icon: InkIcon(glyph, size: iconSize),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
