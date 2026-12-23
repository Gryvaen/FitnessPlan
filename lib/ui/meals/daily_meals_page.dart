import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/db.dart';
import '../../data/repositories/meal_repository.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../ink/ink_icon.dart';
import '../theme/app_theme.dart';
import '../theme/sport_chrome.dart';
import '../widgets/food_name_link.dart';
import '../widgets/search_field_focus.dart';
import '../widgets/write_on_dismiss.dart';
import 'save_preset_flow.dart';

/// Route to the per-day food log.
String dailyMealsPath(DateTime day) {
  final key = DateFormat('yyyy-MM-dd').format(AppDates.dayOnly(day));
  return '/day-meals?date=$key';
}

/// A routed bottom sheet keeps the existing `/day-meals` navigation contract:
/// callers can push it, replace it when changing dates, and return to it from
/// meal entry/details without maintaining a separate sheet state.
class DailyMealsSheetPage extends Page<void> {
  const DailyMealsSheetPage({super.key, required this.date});

  final DateTime date;

  @override
  Route<void> createRoute(BuildContext context) => ModalBottomSheetRoute<void>(
    settings: this,
    isScrollControlled: true,
    showDragHandle: true,
    // Own messenger: SnackBars raised inside the sheet (存为套餐, 复制昨日)
    // would otherwise land on the page underneath, hidden by the sheet.
    builder: (_) => FractionallySizedBox(
      heightFactor: .9,
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(child: DailyMealsPage(date: date)),
        ),
      ),
    ),
  );
}

/// Per-day food log content: every meal type with its entries (or an "add"
/// affordance when a type has none). History dates are read-only and use
/// their stored records.
class DailyMealsPage extends ConsumerWidget {
  const DailyMealsPage({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final day = AppDates.dayOnly(date);
    final editable = AppDates.isLocalToday(day);
    final today = AppDates.todayLocal();
    final earliest = DateTime(today.year - 1, today.month, today.day);
    final mealsAsync = ref.watch(mealsForDayProvider(day));
    final yesterday = AppDates.addDays(day, -1);
    final yesterdayMeals = editable
        ? ref.watch(mealsForDayProvider(yesterday)).value ?? const []
        : const <MealEntry>[];

    void go(DateTime d) => context.pushReplacement(dailyMealsPath(d));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listPage),
          child: Row(
            children: [
              IconButton(
                tooltip: l10n.prevDay,
                visualDensity: VisualDensity.compact,
                onPressed: day.isAfter(earliest)
                    ? () => go(AppDates.addDays(day, -1))
                    : null,
                icon: const InkIcon(InkGlyph.chevronLeft),
              ),
              Expanded(
                child: _DayTitle(
                  label: AppDates.mdWithWeekday(day, locale),
                  backToTodayTooltip: day.isBefore(today)
                      ? l10n.backToToday
                      : null,
                  onBackToToday: day.isBefore(today)
                      ? () {
                          HapticFeedback.selectionClick();
                          go(today);
                        }
                      : null,
                ),
              ),
              if (day.isBefore(today))
                IconButton(
                  tooltip: l10n.nextDay,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => go(AppDates.addDays(day, 1)),
                  icon: const InkIcon(InkGlyph.chevronRight),
                )
              else
                const SizedBox(width: 40),
            ],
          ),
        ),
        Expanded(
          child: mealsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => SportLoadError(
              onRetry: () => ref.invalidate(mealsForDayProvider(day)),
            ),
            data: (meals) {
              final total = meals.fold<double>(0, (s, m) => s + m.calories);
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.listPage,
                  8,
                  AppSpacing.listPage,
                  AppSpacing.section,
                ),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.mealsRecordSection,
                          style: Theme.of(context).textTheme.subsectionTitle,
                        ),
                      ),
                      Text(
                        '${total.round()} kcal',
                        style: Theme.of(context).textTheme.meta,
                      ),
                      if (editable && yesterdayMeals.isNotEmpty)
                        IconButton(
                          tooltip: l10n.copyYesterday,
                          visualDensity: VisualDensity.compact,
                          icon: const InkIcon(InkGlyph.add, size: 18),
                          onPressed: () => copyYesterdayMealType(
                            context,
                            ref,
                            day,
                            yesterdayMeals,
                          ),
                        ),
                      if (editable)
                        PlainIconAction(
                          iconWidget: const InkIcon(InkGlyph.add),
                          label: l10n.logMeal,
                          onPressed: () {
                            unfocusForNavigation();
                            context.push(
                              '/log-meal?mealType=${MealType.suggestedFor(DateTime.now()).name}'
                              '&openDayMealsAfterSearchAdd=0',
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (final type in MealType.values)
                    _MealTypeSection(
                      day: day,
                      type: type,
                      entries:
                          meals.where((m) => m.mealType == type.name).toList()
                            ..sort((a, b) => a.calories.compareTo(b.calories)),
                      editable: editable,
                      canCopyYesterday:
                          editable &&
                          yesterdayMeals.any((m) => m.mealType == type.name),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Lets the user pick one of yesterday's logged meal types and copy just
/// that one onto [day] — a shortcut for the same [MealRepository.copyDay]
/// call already offered per-section, without opening each section's menu.
Future<void> copyYesterdayMealType(
  BuildContext context,
  WidgetRef ref,
  DateTime day,
  List<MealEntry> yesterdayMeals,
) async {
  final l10n = context.l10n;
  final available = [
    for (final t in MealType.values)
      if (yesterdayMeals.any((m) => m.mealType == t.name)) t,
  ];
  if (available.isEmpty) return;
  final chosen = await showModalBottomSheet<MealType>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final t in available)
            ListTile(
              leading: const InkIcon(InkGlyph.add),
              title: Text(l10n.yesterdayNamed(t.label(l10n))),
              onTap: () => Navigator.pop(ctx, t),
            ),
        ],
      ),
    ),
  );
  if (chosen == null || !context.mounted) return;
  await copyMealTypeFromYesterday(
    context: context,
    ref: ref,
    day: day,
    mealType: chosen,
  );
}

/// Copies a single [mealType] from yesterday onto [day].
Future<void> copyMealTypeFromYesterday({
  required BuildContext context,
  required WidgetRef ref,
  required DateTime day,
  required MealType mealType,
}) async {
  final l10n = context.l10n;
  final from = AppDates.addDays(day, -1);
  final existingToday = await ref.read(mealRepositoryProvider).forDay(day);
  final hasToday = existingToday.any((m) => m.mealType == mealType.name);
  if (hasToday) {
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.copyYesterday),
        content: Text(l10n.copyYesterdayConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.append),
          ),
        ],
      ),
    );
    if (ok != true) return;
  }
  if (!context.mounted) return;
  final result = await ref
      .read(mealRepositoryProvider)
      .copyDay(from: from, to: day, mealType: mealType);
  if (!context.mounted) return;
  final skip = result.skippedMissingFood > 0
      ? l10n.skippedItems(result.skippedMissingFood)
      : '';
  final duplicateSkip = result.skippedDuplicate > 0
      ? l10n.skippedDuplicateFoods(result.skippedDuplicate)
      : '';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        result.copied == 0 &&
                result.skippedDuplicate > 0 &&
                result.skippedMissingFood == 0 &&
                result.skippedTemporary == 0
            ? l10n.nothingNewToAppend
            : result.copied == 0 &&
                  result.skippedMissingFood == 0 &&
                  result.skippedTemporary == 0
            ? l10n.yesterdayNoLogs
            : l10n.copiedItems(
                result.copied,
                '$skip$duplicateSkip${result.skippedTemporary > 0 ? l10n.skippedTemporaryFoods(result.skippedTemporary) : ''}',
              ),
      ),
    ),
  );
}

class _MealTypeSection extends ConsumerWidget {
  const _MealTypeSection({
    required this.day,
    required this.type,
    required this.entries,
    required this.editable,
    required this.canCopyYesterday,
  });

  final DateTime day;
  final MealType type;
  final List<MealEntry> entries;
  final bool editable;
  final bool canCopyYesterday;

  Future<void> _copyYesterday(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final from = AppDates.addDays(day, -1);
    if (entries.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.copyYesterday),
          content: Text(l10n.copyYesterdayConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.append),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!context.mounted) return;
    final result = await ref
        .read(mealRepositoryProvider)
        .copyDay(from: from, to: day, mealType: type);
    if (!context.mounted) return;
    final skip = result.skippedMissingFood > 0
        ? l10n.skippedItems(result.skippedMissingFood)
        : '';
    final duplicateSkip = result.skippedDuplicate > 0
        ? l10n.skippedDuplicateFoods(result.skippedDuplicate)
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.copied == 0 &&
                  result.skippedDuplicate > 0 &&
                  result.skippedMissingFood == 0 &&
                  result.skippedTemporary == 0
              ? l10n.nothingNewToAppend
              : result.copied == 0 &&
                    result.skippedMissingFood == 0 &&
                    result.skippedTemporary == 0
              ? l10n.yesterdayNoLogs
              : l10n.copiedItems(
                  result.copied,
                  '$skip$duplicateSkip${result.skippedTemporary > 0 ? l10n.skippedTemporaryFoods(result.skippedTemporary) : ''}',
                ),
        ),
      ),
    );
  }

  Future<bool> _confirmClearMeal(BuildContext context) async {
    final l10n = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.clearThisMeal),
            content: Text(l10n.confirmClearMeal(type.label(l10n))),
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

  Future<void> _saveAsPreset(BuildContext context, WidgetRef ref) async {
    await saveMealPresetFromEntries(
      context: context,
      ref: ref,
      initialName: type.label(context.l10n),
      entries: entries,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final kcal = entries.fold<double>(0, (s, m) => s + m.calories);
    // One-time foods never go into a preset, so a meal of only those has
    // nothing to save.
    final canSaveAsPreset = entries.any(
      (m) =>
          ref.watch(foodByIdProvider(m.foodId)).asData?.value?.isTemporary !=
          true,
    );
    final canClear = editable && entries.isNotEmpty;
    final showMenu = canCopyYesterday || canSaveAsPreset;

    final loggedAt = mealLoggedAt(entries);
    final headerRow = Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              text: type.label(l10n),
              children: [
                if (loggedAt != null)
                  TextSpan(
                    text: '  ${AppDates.hm(loggedAt)}',
                    style: theme.textTheme.meta?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            style: theme.textTheme.sectionTitle,
          ),
        ),
        Text(
          entries.isEmpty ? l10n.mealNotLogged : '${kcal.round()} kcal',
          style: theme.textTheme.rowValue?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (editable && entries.isNotEmpty)
          IconButton(
            tooltip: l10n.addMealNamed(type.label(l10n)),
            visualDensity: VisualDensity.compact,
            icon: const InkIcon(InkGlyph.add, size: 18),
            onPressed: () {
              unfocusForNavigation();
              context.push(
                '/log-meal?mealType=${type.name}'
                '&openDayMealsAfterSearchAdd=0&fromMeal=1',
              );
            },
          ),
        if (showMenu)
          PopupMenuButton<String>(
            tooltip: l10n.more,
            padding: EdgeInsets.zero,
            icon: InkIcon(
              InkGlyph.more,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onSelected: (value) => switch (value) {
              'copy' => _copyYesterday(context, ref),
              _ => _saveAsPreset(context, ref),
            },
            itemBuilder: (context) => [
              if (canCopyYesterday)
                PopupMenuItem(
                  value: 'copy',
                  child: Text(
                    l10n.copyNamed(l10n.yesterdayNamed(type.label(l10n))),
                  ),
                ),
              if (canSaveAsPreset)
                PopupMenuItem(value: 'preset', child: Text(l10n.saveAsPreset)),
            ],
          ),
      ],
    );

    final foodRows = entries.isEmpty
        ? editable
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      unfocusForNavigation();
                      context.push(
                        '/log-meal?mealType=${type.name}'
                        '&openDayMealsAfterSearchAdd=0&fromMeal=1',
                      );
                    },
                    icon: const InkIcon(InkGlyph.add, size: 18),
                    label: Text(l10n.addMealNamed(type.label(l10n))),
                  ),
                )
              : const Divider()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final m in entries)
                _MealEntryTile(entry: m, canDismiss: editable),
            ],
          );

    // Swipe left on the meal block to clear it — the header and the foods
    // under it leave together. Individual foods keep their own swipe.
    final section = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [headerRow, foodRows],
    );
    final block = canClear
        ? Dismissible(
            key: ValueKey('meal-header-${type.name}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              color: theme.colorScheme.error,
              child: const InkIcon(InkGlyph.delete, color: Colors.white),
            ),
            confirmDismiss: (_) async {
              if (!await _confirmClearMeal(context) || !context.mounted) {
                return false;
              }
              final meals = ref.read(mealRepositoryProvider);
              return writeOnDismiss(
                context,
                () => meals.deleteMealType(day, type),
              );
            },
            child: section,
          )
        : section;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.card),
        block,
      ],
    );

    if (!editable) return content;

    // Long-press-drag a food from another meal section drops it here,
    // moving it to this meal type.
    return DragTarget<MealEntry>(
      onWillAcceptWithDetails: (details) => details.data.mealType != type.name,
      onAcceptWithDetails: (details) async {
        final messenger = ScaffoldMessenger.of(context);
        final l10n = context.l10n;
        try {
          await ref
              .read(mealRepositoryProvider)
              .moveMealType(id: details.data.id, mealType: type);
        } catch (e) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.saveFailed('$e'))),
          );
        }
      },
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: highlighted
                ? theme.colorScheme.primary.withValues(alpha: 0.06)
                : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: content,
        );
      },
    );
  }
}

class _MealEntryTile extends ConsumerWidget {
  const _MealEntryTile({required this.entry, required this.canDismiss});

  final MealEntry entry;
  final bool canDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final m = entry;
    final quantityUnit = m.waterMl > 0
        ? 'ml'
        : ref.watch(foodByIdProvider(m.foodId)).value?.quantityUnit ??
              m.quantityUnit;
    final name = watchedFoodName(
      ref,
      context,
      foodId: m.foodId,
      fallback: m.foodName,
    );

    final tile = SportListTile(
      contentPadding: EdgeInsets.zero,
      title: FoodNameLink(
        name: name,
        foodId: m.foodId,
        isTemporary:
            ref.watch(foodByIdProvider(m.foodId)).asData?.value?.isTemporary ??
            false,
        carbG: m.carbG,
        proteinG: m.proteinG,
        fatG: m.fatG,
        style: theme.textTheme.rowTitle,
      ),
      subtitle: Text(
        [
          if (m.loggedAt case final at?) AppDates.hm(at),
          m.caloriesOnly
              ? l10n.temporaryCaloriesMode
              : '${m.grams.toStringAsFixed(0)} $quantityUnit · '
                    'P ${m.proteinG.toStringAsFixed(0)} · '
                    'C ${m.carbG.toStringAsFixed(0)} · '
                    'F ${m.fatG.toStringAsFixed(0)}',
        ].join(' · '),
        style: theme.textTheme.meta,
      ),
      trailing: Text(
        '${m.calories.round()} kcal',
        style: theme.textTheme.rowValue,
      ),
      onTap: () => context.push('/meal/${m.id}'),
    );
    if (!canDismiss) return tile;
    final dismissible = Dismissible(
      key: ValueKey(m.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: scheme.error,
        child: const InkIcon(InkGlyph.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.deleteRecord),
            content: Text(l10n.confirmDeleteMeal),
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
        if (ok != true || !context.mounted) return false;
        final meals = ref.read(mealRepositoryProvider);
        return writeOnDismiss(context, () => meals.delete(m.id));
      },
      child: tile,
    );
    // Long-press to drag this food into a different meal section.
    return LongPressDraggable<MealEntry>(
      data: m,
      axis: Axis.vertical,
      feedback: Material(
        elevation: 4,
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              name,
              style: theme.textTheme.rowTitle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: dismissible),
      child: dismissible,
    );
  }
}

class _DayTitle extends StatelessWidget {
  const _DayTitle({
    required this.label,
    required this.backToTodayTooltip,
    required this.onBackToToday,
  });

  final String label;
  final String? backToTodayTooltip;
  final VoidCallback? onBackToToday;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.subsectionTitle,
    );
    if (onBackToToday == null) return text;
    return Tooltip(
      message: backToTodayTooltip ?? '',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: onBackToToday,
        child: text,
      ),
    );
  }
}
