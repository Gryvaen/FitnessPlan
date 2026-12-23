import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/food_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late FoodRepository repo;

  Future<int> foodCount() => db.foodItems.count().getSingle();

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = FoodRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('seed includes searchable plain water with zero nutrition', () async {
    await repo.syncSeedFromAsset();
    final row = await (db.select(
      db.foodItems,
    )..where((f) => f.name.equals('水'))).getSingle();
    expect(row.category, '饮料');
    expect(row.nameEn, 'Water');
    expect([
      row.kcalPer100,
      row.proteinPer100,
      row.carbPer100,
      row.fatPer100,
    ], everyElement(0));
    expect(row.waterMlPer100, 100);
    expect((await repo.search('water')).any((f) => f.name == '水'), isTrue);
    final mineral = await (db.select(
      db.foodItems,
    )..where((f) => f.name.equals('矿泉水'))).getSingle();
    expect(mineral.waterMlPer100, 100);
    final soda = await (db.select(
      db.foodItems,
    )..where((f) => f.name.equals('可乐'))).getSingleOrNull();
    if (soda != null) expect(soda.waterMlPer100, 100);
  });

  test('empty search returns []; keyword search works', () async {
    for (final name in ['豆腐', '米饭', '鸡蛋']) {
      await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: name,
              category: '测试',
              kcalPer100: 80,
              proteinPer100: 8,
              carbPer100: 3,
              fatPer100: 4,
            ),
          );
    }
    expect(await repo.search(''), isEmpty);
    final hits = await repo.search('豆腐');
    expect(hits, hasLength(1));
    expect(hits.first.name, '豆腐');
  });

  test('search escapes LIKE wildcards and respects limit', () async {
    await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: '100%纯牛奶',
            category: '乳品',
            kcalPer100: 60,
            proteinPer100: 3,
            carbPer100: 5,
            fatPer100: 3,
          ),
        );
    for (var i = 0; i < 150; i++) {
      await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: '鸡测试$i',
              category: '禽肉',
              kcalPer100: 100,
              proteinPer100: 20,
              carbPer100: 0,
              fatPer100: 5,
            ),
          );
    }
    expect(await repo.search('%'), hasLength(1));
    expect((await repo.search('鸡', limit: 100)).length, 100);
  });

  test('escapeLikePattern escapes special chars', () {
    expect(escapeLikePattern(r'a%b_c\d'), r'a\%b\_c\\d');
  });

  test('search matches nameEn for English queries', () async {
    await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: '鸡胸肉(水煮)',
            category: '禽肉',
            kcalPer100: 165,
            proteinPer100: 31,
            carbPer100: 0,
            fatPer100: 3.6,
            nameEn: const Value('Chicken Breast (Boiled)'),
          ),
        );
    final hits = await repo.search('chicken');
    expect(hits, hasLength(1));
    expect(hits.first.name, '鸡胸肉(水煮)');
  });

  test('search on a foreign term does not match rows with no nameEn', () async {
    await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: '豆腐',
            category: '豆制品',
            kcalPer100: 80,
            proteinPer100: 8,
            carbPer100: 3,
            fatPer100: 4,
          ),
        );
    expect(await repo.search('tofu'), isEmpty);
  });

  test('foodSearchTermGroups splits cooking methods and adds synonyms', () {
    expect(foodSearchTermGroups('清炒花菜'), [
      ['清炒'],
      ['花菜', '菜花'],
    ]);
    expect(foodSearchTermGroups('烟熏鸡胸'), [
      ['烟熏'],
      ['鸡胸'],
    ]);
    expect(foodSearchTermGroups('鸡胸肉烟熏'), [
      ['鸡胸肉'],
      ['烟熏'],
    ]);
    expect(foodSearchTermGroups('smoked  chicken'), [
      ['smoked'],
      ['chicken'],
    ]);
    expect(foodSearchTermGroups('鸡胸肉'), [
      ['鸡胸肉'],
    ]);
    expect(foodSearchTermGroups('清炒'), [
      ['清炒'],
    ]);
  });

  test('search finds method-suffixed rows from natural dish names', () async {
    for (final (name, nameEn) in [
      ('菜花', 'Cauliflower'),
      ('菜花(清炒)', 'Cauliflower (Stir-Fried)'),
      ('鸡胸肉(烟熏)', 'Chicken Breast (Smoked)'),
      ('鸡胸肉(水煮)', 'Chicken Breast (Boiled)'),
    ]) {
      await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: name,
              category: '测试',
              kcalPer100: 100,
              proteinPer100: 10,
              carbPer100: 5,
              fatPer100: 4,
              nameEn: Value(nameEn),
            ),
          );
    }
    Future<List<String>> names(String q) async => [
      for (final f in await repo.search(q)) f.name,
    ];

    expect(await names('清炒花菜'), ['菜花(清炒)']);
    expect(await names('炒菜花'), ['菜花(清炒)']);
    expect(await names('花菜'), ['菜花', '菜花(清炒)']);
    expect(await names('烟熏鸡胸肉'), ['鸡胸肉(烟熏)']);
    expect(await names('熏鸡胸'), ['鸡胸肉(烟熏)']);
    expect(await names('smoked chicken'), ['鸡胸肉(烟熏)']);
    expect(await names('鸡胸肉'), ['鸡胸肉(水煮)', '鸡胸肉(烟熏)']);
  });

  test(
    'cooking-method variants sort contiguously with their base ingredient',
    () async {
      // Insert in a deliberately non-adjacent order.
      for (final name in ['鸡胸肉(烤)', '苹果', '鸡胸肉', '鸡胸肉(水煮)', '鸡胸肉(煎)']) {
        await db
            .into(db.foodItems)
            .insert(
              FoodItemsCompanion.insert(
                name: name,
                category: '测试',
                kcalPer100: 100,
                proteinPer100: 20,
                carbPer100: 0,
                fatPer100: 5,
              ),
            );
      }
      final hits = await repo.search('鸡胸肉');
      expect(hits.map((f) => f.name).toList(), [
        '鸡胸肉',
        '鸡胸肉(水煮)',
        '鸡胸肉(烤)',
        '鸡胸肉(煎)',
      ]);
    },
  );

  test('favorites and recent foods', () async {
    final id = await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: '鸡胸肉',
            category: '禽肉',
            kcalPer100: 110,
            proteinPer100: 23,
            carbPer100: 0,
            fatPer100: 2,
          ),
        );
    await repo.toggleFavorite(id);
    expect(await repo.isFavorite(id), isTrue);
    expect(await repo.favorites(), hasLength(1));

    await db
        .into(db.mealEntries)
        .insert(
          MealEntriesCompanion.insert(
            date: DateTime(2026, 1, 1),
            mealType: 'lunch',
            foodId: id,
            foodName: '鸡胸肉',
            grams: 100,
            calories: 110,
            proteinG: 23,
            carbG: 0,
            fatG: 2,
          ),
        );
    final recent = await repo.recentFoods();
    expect(recent.map((e) => e.id), contains(id));
  });

  test('syncSeedFromAsset upserts by name and removes obsolete', () async {
    final raw = await File('assets/food_seed.json').readAsString();
    final list = jsonDecode(raw) as List<dynamic>;
    expect(list.length, greaterThan(500));
    final han = RegExp(r'[\u4e00-\u9fff]');
    final latin = RegExp(r'''^[A-Za-z0-9 ()&',."/-]+$''');
    for (final item in list) {
      final map = item as Map<String, dynamic>;
      final name = map['name'] as String;
      expect(han.hasMatch(name), isTrue, reason: 'non-Han name: $name');

      final nameEn = map['name_en'] as String?;
      expect(nameEn, isNotNull, reason: 'missing name_en for $name');
      expect(nameEn, isNotEmpty, reason: 'empty name_en for $name');
      expect(
        latin.hasMatch(nameEn!),
        isTrue,
        reason: 'non-Latin name_en for $name: $nameEn',
      );
    }

    final first = list.first as Map<String, dynamic>;
    final firstName = first['name'] as String;

    await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: firstName,
            category: '旧分类',
            kcalPer100: 1,
            proteinPer100: 1,
            carbPer100: 1,
            fatPer100: 1,
          ),
        );
    await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: '__obsolete_food__',
            category: '幽灵',
            kcalPer100: 1,
            proteinPer100: 1,
            carbPer100: 1,
            fatPer100: 1,
          ),
        );

    await repo.syncSeedFromAsset();

    expect(await foodCount(), list.length);

    final row = await (db.select(
      db.foodItems,
    )..where((t) => t.name.equals(firstName))).getSingle();
    expect(row.category, isNot('旧分类'));
    expect(row.kcalPer100, (first['kcal'] as num).toDouble());
    expect(row.alcoholPer100, (first['alcohol'] as num?)?.toDouble() ?? 0.0);
    expect(row.nameEn, first['name_en'] as String?);

    final ghost = await (db.select(
      db.foodItems,
    )..where((t) => t.name.equals('__obsolete_food__'))).getSingleOrNull();
    expect(ghost, isNull);

    final alcoholic = list.cast<Map<String, dynamic>>().firstWhere(
      (m) => ((m['alcohol'] as num?)?.toDouble() ?? 0) > 0,
      orElse: () => <String, dynamic>{},
    );
    expect(
      alcoholic,
      isNotEmpty,
      reason: 'seed should include alcohol estimates',
    );
    final alcoholName = alcoholic['name'] as String;
    final alcoholRow = await (db.select(
      db.foodItems,
    )..where((t) => t.name.equals(alcoholName))).getSingle();
    expect(alcoholRow.alcoholPer100, (alcoholic['alcohol'] as num).toDouble());
    expect(alcoholRow.alcoholPer100, greaterThan(0));

    await repo.syncSeedFromAsset();
    expect(await foodCount(), list.length);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'syncSeedFromAsset keeps a custom food that shares a seed name',
    () async {
      final raw = await File('assets/food_seed.json').readAsString();
      final list = jsonDecode(raw) as List<dynamic>;
      final seedName = (list.first as Map<String, dynamic>)['name'] as String;
      final customId = await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: seedName,
              category: '我的',
              kcalPer100: 999,
              proteinPer100: 1,
              carbPer100: 1,
              fatPer100: 1,
              isCustom: const Value(true),
            ),
          );

      await repo.syncSeedFromAsset();

      final row = (await repo.byId(customId))!;
      expect(row.isCustom, isTrue);
      expect(row.category, '我的');
      expect(row.kcalPer100, 999);
      expect(await foodCount(), list.length);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
