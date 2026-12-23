import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../db.dart';

/// Bump when [assets/food_seed.json] content changes meaningfully,
/// or when sync policy changes (e.g. obsolete-row deletion).
const kFoodSeedVersion = 17;

const kFoodSearchLimit = 80;

const kCustomFoodCategory = '自定义';

const _metaSeedVersionKey = 'food_seed_version';

/// Top-level for [compute].
List<Map<String, dynamic>> parseFoodSeedJson(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  return [for (final e in list) Map<String, dynamic>.from(e as Map)];
}

String escapeLikePattern(String input) {
  return input
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');
}

/// Cooking-method words that users type before/after a dish ("清炒花菜",
/// "鸡胸肉烟熏") while seed rows spell them as a suffix (`菜花(清炒)`).
/// Longest first so "清炒" wins over "炒".
const _searchMethodWords = [
  '清炒', '白灼', '烟熏', '水煮', '清蒸', '凉拌', //
  '炒', '熏', '煎', '烤', '蒸', '炖', '卤',
];

/// Colloquial name → seed name, applied as substring replacement.
const _searchSynonyms = {'花椰菜': '菜花', '花菜': '菜花', '番茄': '西红柿', '包菜': '圆白菜'};

/// Splits a search query into AND-ed term groups, each an OR-list of
/// alternatives: whitespace separates terms, a leading/trailing cooking-method
/// word is split off, and colloquial names gain their seed spelling.
/// e.g. `清炒花菜` → `[[清炒], [花菜, 菜花]]`.
List<List<String>> foodSearchTermGroups(String query) {
  final terms = <String>[];
  for (final token in query.trim().split(RegExp(r'\s+'))) {
    if (token.isEmpty) continue;
    String? method;
    for (final m in _searchMethodWords) {
      if (token == m) break;
      if (token.length > m.length &&
          (token.startsWith(m) || token.endsWith(m))) {
        method = m;
        break;
      }
    }
    if (method == null) {
      terms.add(token);
    } else if (token.startsWith(method)) {
      terms
        ..add(method)
        ..add(token.substring(method.length));
    } else {
      terms
        ..add(token.substring(0, token.length - method.length))
        ..add(method);
    }
  }
  return [
    for (final term in terms)
      {
        term,
        for (final e in _searchSynonyms.entries)
          if (term.contains(e.key)) term.replaceAll(e.key, e.value),
      }.toList(),
  ];
}

class FoodRepository {
  FoodRepository(this._db);

  final AppDatabase _db;

  Future<int> _localSeedVersion() async {
    final row = await (_db.select(
      _db.appMeta,
    )..where((t) => t.key.equals(_metaSeedVersionKey))).getSingleOrNull();
    if (row == null) return 0;
    return int.tryParse(row.value) ?? 0;
  }

  Future<void> _setLocalSeedVersion(int version) async {
    await _db
        .into(_db.appMeta)
        .insertOnConflictUpdate(
          AppMetaCompanion.insert(key: _metaSeedVersionKey, value: '$version'),
        );
  }

  /// Sync foods from asset: upsert by name, delete non-custom rows no longer in seed.
  Future<void> syncSeedFromAsset() async {
    if (await _localSeedVersion() >= kFoodSeedVersion) return;

    final raw = await rootBundle.loadString('assets/food_seed.json');
    final list = await compute(parseFoodSeedJson, raw);
    final seedNames = <String>{};

    await _db.batch((batch) {
      for (final m in list) {
        final name = m['name'] as String;
        seedNames.add(name);
        final nameEn = m['name_en'] as String?;
        final category = m['category'] as String;
        final kcal = (m['kcal'] as num).toDouble();
        final protein = (m['protein'] as num).toDouble();
        final carb = (m['carb'] as num).toDouble();
        final fat = (m['fat'] as num).toDouble();
        final alcohol = (m['alcohol'] as num?)?.toDouble() ?? 0.0;
        final fiber = (m['fiber'] as num?)?.toDouble() ?? 0.0;
        final sodiumMg =
            (m['sodium_mg'] as num?)?.toDouble() ??
            (m['sodium'] as num?)?.toDouble() ??
            0.0;
        final sugar = (m['sugar'] as num?)?.toDouble() ?? 0.0;
        final saturatedFat = (m['saturated_fat'] as num?)?.toDouble() ?? 0.0;
        final calciumMg =
            (m['calcium_mg'] as num?)?.toDouble() ??
            (m['calcium'] as num?)?.toDouble() ??
            0.0;
        final waterMlPer100 =
            (m['water_ml_per_100'] as num?)?.toDouble() ?? 0.0;
        batch.insert(
          _db.foodItems,
          FoodItemsCompanion.insert(
            name: name,
            nameEn: Value(nameEn),
            category: category,
            kcalPer100: kcal,
            proteinPer100: protein,
            carbPer100: carb,
            fatPer100: fat,
            alcoholPer100: Value(alcohol),
            fiberPer100: Value(fiber),
            sodiumMgPer100: Value(sodiumMg),
            sugarPer100: Value(sugar),
            saturatedFatPer100: Value(saturatedFat),
            calciumMgPer100: Value(calciumMg),
            waterMlPer100: Value(waterMlPer100),
            isCustom: const Value(false),
          ),
          onConflict: DoUpdate<$FoodItemsTable, FoodItem>(
            (_) => FoodItemsCompanion(
              nameEn: Value(nameEn),
              category: Value(category),
              kcalPer100: Value(kcal),
              proteinPer100: Value(protein),
              carbPer100: Value(carb),
              fatPer100: Value(fat),
              alcoholPer100: Value(alcohol),
              fiberPer100: Value(fiber),
              sodiumMgPer100: Value(sodiumMg),
              sugarPer100: Value(sugar),
              saturatedFatPer100: Value(saturatedFat),
              calciumMgPer100: Value(calciumMg),
              waterMlPer100: Value(waterMlPer100),
            ),

            target: [_db.foodItems.name],
            targetCondition: (t) =>
                t.isTemporary.equalsExp(const Constant(false)),
            // A user's own food that happens to share a seed name wins: the
            // seed row is simply not offered on this device.
            where: (old) => old.isCustom.equals(false),
          ),
        );
      }
    });

    // Remove seed foods dropped from the asset; keep user customs.
    final obsolete =
        await (_db.select(_db.foodItems)..where(
              (t) =>
                  t.name.isNotIn(seedNames.toList()) & t.isCustom.equals(false),
            ))
            .get();
    if (obsolete.isNotEmpty) {
      final ids = obsolete.map((e) => e.id).toList();
      // Transaction (matching deleteCustom) so an interrupted app run
      // can't leave a food half-removed with orphaned favorite/serving rows.
      await _db.transaction(() async {
        await (_db.delete(
          _db.favoriteFoods,
        )..where((t) => t.foodId.isIn(ids))).go();
        await (_db.delete(
          _db.foodServings,
        )..where((t) => t.foodId.isIn(ids))).go();
        await (_db.delete(
          _db.hiddenRecentFoods,
        )..where((t) => t.foodId.isIn(ids))).go();
        await (_db.delete(_db.foodItems)..where((t) => t.id.isIn(ids))).go();
      });
    }

    await _setLocalSeedVersion(kFoodSeedVersion);
  }

  /// Emits a new integer whenever any food row is inserted, updated, or deleted.
  /// Callers that cached a [FoodItem] use this to reload the current name.
  Stream<int> watchChanges() {
    var version = 0;
    return _db.select(_db.foodItems).watch().map((_) => version++);
  }

  Stream<FoodItem?> watchById(int id) {
    return (_db.select(
      _db.foodItems,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// Empty [query] returns []. Keyword results are limited (default [kFoodSearchLimit]).
  ///
  /// Matches against both [FoodItem.name] and [FoodItem.nameEn] so English
  /// keywords (e.g. "chicken") find curated foods too, even though [nameEn]
  /// is only populated for seed foods and is null for custom entries.
  Future<List<FoodItem>> search(String query, {int limit = kFoodSearchLimit}) {
    final q = query.trim();
    if (q.isEmpty) return Future.value(const []);
    Expression<bool> matches($FoodItemsTable t, String term) {
      final pattern = '%${escapeLikePattern(term)}%';
      return t.name.like(pattern, escapeChar: r'\') |
          t.nameEn.like(pattern, escapeChar: r'\');
    }

    final groups = foodSearchTermGroups(q);
    final expanded = groups.length > 1 || groups.any((g) => g.length > 1);
    final select = _db.select(_db.foodItems)
      ..where((t) {
        final whole = matches(t, q);
        if (!expanded) return whole & t.isTemporary.equals(false);
        return (whole |
                groups
                    .map(
                      (g) => g
                          .map((term) => matches(t, term))
                          .reduce((a, b) => a | b),
                    )
                    .reduce((a, b) => a & b)) &
            t.isTemporary.equals(false);
      })
      ..orderBy([(t) => OrderingTerm.asc(t.name)])
      ..limit(limit);
    return select.get();
  }

  Future<List<FoodItem>> byCategory(
    String category, {
    int? limit,
    int offset = 0,
  }) {
    final select = _db.select(_db.foodItems)
      ..where((t) => t.category.equals(category) & t.isTemporary.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    if (limit != null) {
      select.limit(limit, offset: offset);
    }
    return select.get();
  }

  Future<List<FoodCategoryCount>> categoryCounts() async {
    final rows = await _db
        .customSelect(
          'SELECT category, COUNT(*) AS cnt FROM food_items '
          'WHERE is_temporary = 0 GROUP BY category ORDER BY category',
        )
        .get();
    return rows
        .map(
          (r) => FoodCategoryCount(
            category: r.read<String>('category'),
            count: r.read<int>('cnt'),
          ),
        )
        .toList();
  }

  Future<FoodItem?> byId(int id) {
    return (_db.select(
      _db.foodItems,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<FoodItem?> byName(String name) {
    return (_db.select(_db.foodItems)
          ..where((t) => t.name.equals(name) & t.isTemporary.equals(false)))
        .getSingleOrNull();
  }

  Future<List<FoodItem>> _byIds(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await (_db.select(
      _db.foodItems,
    )..where((t) => t.id.isIn(ids) & t.isTemporary.equals(false))).get();
    final byId = {for (final r in rows) r.id: r};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  /// Recently logged foods (most recent first), de-duplicated by food id.
  /// Excludes anything swiped off the list via [hideFromRecent] — unless
  /// it's been logged again since, which naturally un-hides it.
  Future<List<FoodItem>> recentFoods({int limit = 20}) async {
    final rows = await _recentFoodIdsQuery(limit).get();
    return _byIds(rows.map((r) => r.read<int>('food_id')).toList());
  }

  /// Live version of [recentFoods]: re-emits when meals, hidden entries or
  /// the food catalog change.
  Stream<List<FoodItem>> watchRecentFoods({int limit = 20}) {
    return _recentFoodIdsQuery(limit).watch().asyncMap(
      (rows) => _byIds(rows.map((r) => r.read<int>('food_id')).toList()),
    );
  }

  Selectable<QueryRow> _recentFoodIdsQuery(int limit) {
    return _db.customSelect(
      '''
SELECT meal_entries.food_id AS food_id FROM meal_entries
JOIN food_items ON food_items.id = meal_entries.food_id AND food_items.is_temporary = 0
LEFT JOIN hidden_recent_foods
  ON hidden_recent_foods.food_id = meal_entries.food_id
GROUP BY meal_entries.food_id
HAVING hidden_recent_foods.food_id IS NULL
    OR MAX(meal_entries.id) > hidden_recent_foods.hidden_at_entry_id
ORDER BY MAX(meal_entries.id) DESC
LIMIT ?
''',
      variables: [Variable.withInt(limit)],
      // foodItems: rows are resolved through [_byIds], so catalog edits
      // (rename / delete) must re-emit too.
      readsFrom: {_db.mealEntries, _db.hiddenRecentFoods, _db.foodItems},
    );
  }

  /// Swipes [foodId] off the 最近 (Recent) list without touching its past
  /// meal entries or (if favorited) its favorite status.
  Future<void> hideFromRecent(int foodId) async {
    final latest =
        await (_db.selectOnly(_db.mealEntries)
              ..addColumns([_db.mealEntries.id.max()])
              ..where(_db.mealEntries.foodId.equals(foodId)))
            .getSingleOrNull();
    final latestId = latest?.read(_db.mealEntries.id.max()) ?? 0;
    await _db
        .into(_db.hiddenRecentFoods)
        .insertOnConflictUpdate(
          HiddenRecentFoodsCompanion.insert(
            foodId: Value(foodId),
            hiddenAtEntryId: latestId,
          ),
        );
  }

  /// Grams logged the last time [foodId] was added to a meal, or null if
  /// it has never been logged. Used to prefill the grams field per-food
  /// instead of a single app-wide default.
  Future<double?> lastGramsFor(int foodId) async {
    final row =
        await (_db.select(_db.mealEntries)
              ..where((t) => t.foodId.equals(foodId))
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    return row?.grams;
  }

  Future<int> createCustom({
    required String name,
    required double kcalPer100,
    required double proteinPer100,
    required double carbPer100,
    required double fatPer100,
    double alcoholPer100 = 0,
    double fiberPer100 = 0,
    double sodiumMgPer100 = 0,
    double sugarPer100 = 0,
    double saturatedFatPer100 = 0,
    double calciumMgPer100 = 0,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('名称不能为空');
    }
    final existing = await byName(trimmed);
    if (existing != null) {
      throw StateError('已存在同名食材，请换一个名称');
    }
    return _db
        .into(_db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: trimmed,
            category: kCustomFoodCategory,
            kcalPer100: kcalPer100,
            proteinPer100: proteinPer100,
            carbPer100: carbPer100,
            fatPer100: fatPer100,
            alcoholPer100: Value(alcoholPer100),
            fiberPer100: Value(fiberPer100),
            sodiumMgPer100: Value(sodiumMgPer100),
            sugarPer100: Value(sugarPer100),
            saturatedFatPer100: Value(saturatedFatPer100),
            calciumMgPer100: Value(calciumMgPer100),
            isCustom: const Value(true),
          ),
        );
  }

  Future<void> updateCustom({
    required int id,
    required String name,
    required double kcalPer100,
    required double proteinPer100,
    required double carbPer100,
    required double fatPer100,
    double alcoholPer100 = 0,
    double fiberPer100 = 0,
    double sodiumMgPer100 = 0,
    double sugarPer100 = 0,
    double saturatedFatPer100 = 0,
    double calciumMgPer100 = 0,
  }) async {
    final food = await byId(id);
    if (food == null || !food.isCustom) {
      throw StateError('只能编辑自定义食材');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('名称不能为空');
    }
    final clash = await byName(trimmed);
    if (clash != null && clash.id != id) {
      throw StateError('已存在同名食材，请换一个名称');
    }
    await _db.transaction(() async {
      await (_db.update(_db.foodItems)..where((t) => t.id.equals(id))).write(
        FoodItemsCompanion(
          name: Value(trimmed),
          category: const Value(kCustomFoodCategory),
          kcalPer100: Value(kcalPer100),
          proteinPer100: Value(proteinPer100),
          carbPer100: Value(carbPer100),
          fatPer100: Value(fatPer100),
          alcoholPer100: Value(alcoholPer100),
          fiberPer100: Value(fiberPer100),
          sodiumMgPer100: Value(sodiumMgPer100),
          sugarPer100: Value(sugarPer100),
          saturatedFatPer100: Value(saturatedFatPer100),
          calciumMgPer100: Value(calciumMgPer100),
          isCustom: const Value(true),
        ),
      );
      // Meal / preset rows denormalize foodName at write time — keep them
      // in sync when the user renames a custom food.
      if (trimmed != food.name) {
        await (_db.update(_db.mealEntries)..where((t) => t.foodId.equals(id)))
            .write(MealEntriesCompanion(foodName: Value(trimmed)));
        await (_db.update(_db.mealPresetItems)
              ..where((t) => t.foodId.equals(id)))
            .write(MealPresetItemsCompanion(foodName: Value(trimmed)));
      }
    });
  }

  Future<void> deleteCustom(int id) async {
    final food = await byId(id);
    if (food == null || !food.isCustom) {
      throw StateError('只能删除自定义食材');
    }
    // Transaction (matching updateCustom above) so an app kill/crash
    // between statements can't leave orphaned favorite/serving/hidden rows
    // referencing a food id that's already gone.
    await _db.transaction(() async {
      await (_db.delete(
        _db.favoriteFoods,
      )..where((t) => t.foodId.equals(id))).go();
      await (_db.delete(
        _db.foodServings,
      )..where((t) => t.foodId.equals(id))).go();
      await (_db.delete(
        _db.hiddenRecentFoods,
      )..where((t) => t.foodId.equals(id))).go();
      await (_db.delete(_db.foodItems)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<List<FoodServing>> listServings(int foodId) {
    return (_db.select(_db.foodServings)
          ..where((t) => t.foodId.equals(foodId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.grams),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<int> addServing({
    required int foodId,
    required String label,
    required double grams,
  }) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) throw ArgumentError('份量名称不能为空');
    if (grams <= 0) throw ArgumentError('克数须大于 0');
    return _db
        .into(_db.foodServings)
        .insert(
          FoodServingsCompanion.insert(
            foodId: foodId,
            label: trimmed,
            grams: grams,
          ),
        );
  }

  Future<void> updateServing({
    required int id,
    required String label,
    required double grams,
  }) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) throw ArgumentError('份量名称不能为空');
    if (grams <= 0) throw ArgumentError('克数须大于 0');
    return (_db.update(_db.foodServings)..where((t) => t.id.equals(id))).write(
      FoodServingsCompanion(label: Value(trimmed), grams: Value(grams)),
    );
  }

  Future<void> deleteServing(int id) =>
      (_db.delete(_db.foodServings)..where((t) => t.id.equals(id))).go();

  Stream<List<FoodItem>> watchFavorites() {
    final query = _db.select(_db.foodItems).join([
      innerJoin(
        _db.favoriteFoods,
        _db.favoriteFoods.foodId.equalsExp(_db.foodItems.id),
      ),
    ])..orderBy([OrderingTerm.desc(_db.favoriteFoods.createdAt)]);
    return query.watch().map(
      (rows) => rows.map((r) => r.readTable(_db.foodItems)).toList(),
    );
  }

  Future<List<FoodItem>> favorites() async {
    final query = _db.select(_db.foodItems).join([
      innerJoin(
        _db.favoriteFoods,
        _db.favoriteFoods.foodId.equalsExp(_db.foodItems.id),
      ),
    ])..orderBy([OrderingTerm.desc(_db.favoriteFoods.createdAt)]);
    final rows = await query.get();
    return rows.map((r) => r.readTable(_db.foodItems)).toList();
  }

  Future<bool> isFavorite(int foodId) async {
    final row = await (_db.select(
      _db.favoriteFoods,
    )..where((t) => t.foodId.equals(foodId))).getSingleOrNull();
    return row != null;
  }

  Future<void> _setFavorite(int foodId, bool favorite) async {
    if (favorite && (await byId(foodId))?.isTemporary == true) return;
    if (favorite) {
      await _db
          .into(_db.favoriteFoods)
          .insertOnConflictUpdate(
            FavoriteFoodsCompanion.insert(
              foodId: Value(foodId),
              createdAt: DateTime.now(),
            ),
          );
    } else {
      await (_db.delete(
        _db.favoriteFoods,
      )..where((t) => t.foodId.equals(foodId))).go();
    }
  }

  Future<void> toggleFavorite(int foodId) async {
    final fav = await isFavorite(foodId);
    await _setFavorite(foodId, !fav);
  }

  /// Deletes every user-made food plus all servings (only users add those).
  /// Run after meals and presets are cleared so nothing still points here.
  Future<void> clearCustomFoods() async {
    final customIds = _db.selectOnly(_db.foodItems)
      ..addColumns([_db.foodItems.id])
      ..where(_db.foodItems.isCustom.equals(true));
    await _db.transaction(() async {
      await _db.delete(_db.foodServings).go();
      await (_db.delete(
        _db.favoriteFoods,
      )..where((t) => t.foodId.isInQuery(customIds))).go();
      await (_db.delete(
        _db.hiddenRecentFoods,
      )..where((t) => t.foodId.isInQuery(customIds))).go();
      await (_db.delete(
        _db.foodItems,
      )..where((t) => t.isCustom.equals(true))).go();
    });
  }

  Future<void> clearFavorites() => _db.delete(_db.favoriteFoods).go();

  Future<void> clearHiddenRecentFoods() =>
      _db.delete(_db.hiddenRecentFoods).go();
}

class FoodCategoryCount {
  const FoodCategoryCount({required this.category, required this.count});

  final String category;
  final int count;
}
