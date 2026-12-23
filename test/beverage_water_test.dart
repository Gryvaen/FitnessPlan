import 'dart:io';

import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/meal_repository.dart';
import 'package:diet/data/repositories/meal_preset_repository.dart';
import 'package:diet/data/repositories/water_repository.dart';
import 'package:diet/domain/calendar_day.dart';
import 'package:diet/domain/models.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late MealRepository meals;
  late WaterRepository water;
  final today = CalendarDay.todayLocal();
  Future<FoodItem> food(
    String name,
    String category, {
    double kcal = 0,
    double waterMlPer100 = 0,
  }) async {
    final id = await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: name,
            category: category,
            kcalPer100: kcal,
            proteinPer100: 0,
            carbPer100: 0,
            fatPer100: 0,
            waterMlPer100: Value(waterMlPer100),
          ),
        );
    return (db.select(db.foodItems)..where((t) => t.id.equals(id))).getSingle();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    meals = MealRepository(db);
    water = WaterRepository(db, await SharedPreferences.getInstance());
  });
  tearDown(() => db.close());

  test('all beverages add volume while dairy stays independent', () async {
    await water.addMl(today, 250);
    final plain = await food('水', '饮料', waterMlPer100: 100);
    final mineral = await food('矿泉水', '饮料', waterMlPer100: 100);
    final soda = await food('可乐', '饮料', kcal: 40);
    final milk = await food('牛奶', '乳类', kcal: 60);
    final id = await meals.add(
      date: today,
      mealType: MealType.lunch,
      food: plain,
      grams: 300,
    );
    await meals.add(
      date: today,
      mealType: MealType.lunch,
      food: mineral,
      grams: 200,
    );
    await meals.add(
      date: today,
      mealType: MealType.lunch,
      food: soda,
      grams: 200,
    );
    await meals.add(
      date: today,
      mealType: MealType.lunch,
      food: milk,
      grams: 100,
    );
    expect(await water.totalMlForDay(today), 950);
    expect(await water.mlForDay(today), 250);
    expect((await meals.byId(id))!.waterMl, 300);
    expect(
      (await meals.forDay(today)).fold<double>(0, (sum, e) => sum + e.calories),
      140,
    );
    await meals.update(
      id: id,
      mealType: MealType.lunch,
      food: plain,
      grams: 450,
    );
    expect(await water.totalMlForDay(today), 1100);
    await meals.update(
      id: id,
      mealType: MealType.lunch,
      food: milk,
      grams: 100,
    );
    expect(await water.totalMlForDay(today), 650);
    await meals.deleteMealType(today, MealType.lunch);
    expect(await water.totalMlForDay(today), 250);
  });

  test(
    'alcoholic beverages count by volume while dairy is excluded even with a legacy water flag',
    () async {
      final beer = await food('啤酒', '饮料', kcal: 40);
      final dairy = await food('牛奶', '乳类', waterMlPer100: 100);
      await meals.add(
        date: today,
        mealType: MealType.dinner,
        food: beer,
        grams: 500,
      );
      await meals.add(
        date: today,
        mealType: MealType.dinner,
        food: dairy,
        grams: 200,
      );
      expect(await water.totalMlForDay(today), 500);
      expect(
        (await meals.forDay(
          today,
        )).fold<double>(0, (sum, e) => sum + e.calories),
        200,
      );
    },
  );

  test(
    'combined stream responds to drinks and cup taps without duplicate writes',
    () async {
      final plain = await food('水', '饮料', waterMlPer100: 100);
      final seen = <int>[];
      final subscription = water.watchTotalMlForDay(today).listen(seen.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final id = await meals.add(
        date: today,
        mealType: MealType.lunch,
        food: plain,
        grams: 300,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await water.addMl(today, 250);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await meals.delete(id);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen, containsAllInOrder([0, 300, 550, 250]));
      expect(await water.totalMlForDay(CalendarDay.addDays(today, -1)), 0);
    },
  );

  test(
    'snapshots survive catalog changes until entry is explicitly saved',
    () async {
      final drink = await food('水', '饮料', waterMlPer100: 100);
      final id = await meals.add(
        date: today,
        mealType: MealType.lunch,
        food: drink,
        grams: 150,
      );
      await (db.update(db.foodItems)..where((f) => f.id.equals(drink.id)))
          .write(const FoodItemsCompanion(category: Value('乳类')));
      expect(await water.totalMlForDay(today), 150);
      final changed = await (db.select(
        db.foodItems,
      )..where((f) => f.id.equals(drink.id))).getSingle();
      await meals.update(
        id: id,
        mealType: MealType.lunch,
        food: changed,
        grams: 150,
      );
      expect(await water.totalMlForDay(today), 0);
    },
  );

  test(
    'preset application and copying legacy beverages count exactly once',
    () async {
      final drink = await food('水', '饮料', waterMlPer100: 100);
      final yesterday = CalendarDay.addDays(today, -1);
      await db
          .into(db.mealEntries)
          .insert(
            MealEntriesCompanion.insert(
              date: yesterday,
              mealType: 'breakfast',
              foodId: drink.id,
              foodName: drink.name,
              grams: 300,
              calories: 0,
              proteinG: 0,
              carbG: 0,
              fatG: 0,
            ),
          );
      expect(await water.totalMlForDay(yesterday), 0);
      await meals.copyDay(from: yesterday, to: today);
      expect(await water.totalMlForDay(today), 300);
      final presetId = await db
          .into(db.mealPresets)
          .insert(
            MealPresetsCompanion.insert(name: '水套餐', createdAt: DateTime.now()),
          );
      final presets = MealPresetRepository(db, meals);
      await presets.addItem(
        presetId: presetId,
        foodId: drink.id,
        grams: 200,
        mealType: MealType.dinner,
      );
      await presets.applyPreset(presetId: presetId, date: today);
      expect(await water.totalMlForDay(today), 500);
      await meals.deleteDay(today);
      expect(await water.totalMlForDay(today), 0);
    },
  );

  test(
    'v40 migration leaves old drinks uncounted and re-save opts them in',
    () async {
      final root = await Directory.systemTemp.createTemp('water_migration');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/old.sqlite');
      final original = AppDatabase.forTesting(NativeDatabase(file));
      final foodId = await original
          .into(original.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: '矿泉水',
              category: '饮料',
              kcalPer100: 0,
              proteinPer100: 0,
              carbPer100: 0,
              fatPer100: 0,
              waterMlPer100: const Value(100),
            ),
          );
      final id = await original
          .into(original.mealEntries)
          .insert(
            MealEntriesCompanion.insert(
              date: today,
              mealType: 'lunch',
              foodId: foodId,
              foodName: '矿泉水',
              grams: 300,
              calories: 0,
              proteinG: 0,
              carbG: 0,
              fatG: 0,
            ),
          );
      await original.close();
      final legacy = NativeDatabase(file);
      await legacy.ensureOpen(_V40User());
      await legacy.runCustom('ALTER TABLE meal_entries DROP COLUMN water_ml');
      await legacy.runCustom(
        'ALTER TABLE food_items DROP COLUMN water_ml_per100',
      );
      await legacy.runCustom('PRAGMA user_version = 40');
      await legacy.close();
      final migrated = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(migrated.close);
      final entry = await MealRepository(migrated).byId(id);
      expect(entry!.waterMl, 0);
      final drink = await (migrated.select(
        migrated.foodItems,
      )..where((f) => f.id.equals(foodId))).getSingle();
      expect(drink.waterMlPer100, 100);
      await MealRepository(
        migrated,
      ).update(id: id, mealType: MealType.lunch, food: drink, grams: 300);
      expect((await MealRepository(migrated).byId(id))!.waterMl, 300);
    },
  );
}

class _V40User extends QueryExecutorUser {
  @override
  int get schemaVersion => 40;
  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
