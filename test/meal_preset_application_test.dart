import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/meal_preset_repository.dart';
import 'package:diet/data/repositories/meal_repository.dart';
import 'package:diet/domain/models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late MealRepository meals;
  late MealPresetRepository repo;
  late int preset;
  late FoodItem milk;
  late FoodItem oats;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    meals = MealRepository(db);
    repo = MealPresetRepository(db, meals);
    Future<FoodItem> food(String name) async {
      final id = await db
          .into(db.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: name,
              category: '测试',
              kcalPer100: 100,
              proteinPer100: 5,
              carbPer100: 10,
              fatPer100: 2,
            ),
          );
      return (await (db.select(
        db.foodItems,
      )..where((f) => f.id.equals(id))).getSingle());
    }

    milk = await food('牛奶');
    oats = await food('燕麦');
    preset = await db
        .into(db.mealPresets)
        .insert(
          MealPresetsCompanion.insert(name: '全天套餐', createdAt: DateTime.now()),
        );
    // Deliberately insert out of meal order.
    for (final entry in [
      (milk.id, 150.0, MealType.dinner),
      (oats.id, 100.0, MealType.lunch),
      (milk.id, 200.0, MealType.breakfast),
      (oats.id, 50.0, MealType.snack),
    ]) {
      await repo.addItem(
        presetId: preset,
        foodId: entry.$1,
        grams: entry.$2,
        mealType: entry.$3,
      );
    }
  });
  tearDown(() => db.close());

  test(
    'single-meal projection merges by identity and keeps source rows intact',
    () async {
      final original = await repo.itemsFor(preset);
      final prepared = prepareMealPresetItems(
        original,
        intoMealType: MealType.lunch,
      );
      expect(prepared.map((e) => e.foodId), [milk.id, oats.id]);
      expect(prepared.map((e) => e.grams), [350, 150]);
      expect(prepared.every((e) => e.mealType == MealType.lunch), isTrue);
      expect(prepared.first.sourceItemIds, [original[2].id, original[0].id]);
      expect(await repo.itemsFor(preset), original);
      expect(prepareMealPresetItems([]), isEmpty);
      expect(prepareMealPresetItems([], intoMealType: MealType.lunch), isEmpty);
    },
  );

  test('total entry preserves all original meal types and weights', () async {
    final original = await repo.itemsFor(preset);
    final result = await repo.applyPreset(
      presetId: preset,
      date: DateTime.now(),
    );
    final logged = await meals.forDay(DateTime.now());
    expect(result.copied, 4);
    for (final item in original) {
      final row = logged.singleWhere(
        (e) => e.foodId == item.foodId && e.mealType == item.mealType,
      );
      expect(row.grams, item.grams);
    }
    expect(await repo.itemsFor(preset), original);
  });

  for (final type in MealType.values) {
    test(
      'all preset meals merge into ${type.name} with full nutrition',
      () async {
        final original = await repo.itemsFor(preset);
        final result = await repo.applyPreset(
          presetId: preset,
          date: DateTime.now(),
          intoMealType: type,
        );
        final logged = await meals.forDay(DateTime.now());
        expect(result.copied, 2);
        expect(result.skippedDuplicate, 0);
        expect(logged, hasLength(2));
        expect(logged.every((e) => e.mealType == type.name), isTrue);
        final milkEntry = logged.singleWhere((e) => e.foodId == milk.id);
        expect(milkEntry.grams, 350);
        expect(milkEntry.calories, 350);
        expect(milkEntry.proteinG, 17.5);
        expect(logged.fold<double>(0, (sum, e) => sum + e.grams), 500);
        expect(await repo.itemsFor(preset), original);
        final second = await repo.applyPreset(
          presetId: preset,
          date: DateTime.now(),
          intoMealType: type,
        );
        expect(second.copied, 0);
        expect(second.skippedDuplicate, 2);
        expect(await meals.forDay(DateTime.now()), hasLength(2));
      },
    );
  }

  test(
    'existing target meal keeps its amount; other meals do not block additions',
    () async {
      await meals.add(
        date: DateTime.now(),
        mealType: MealType.lunch,
        food: milk,
        grams: 20,
      );
      await meals.add(
        date: DateTime.now(),
        mealType: MealType.breakfast,
        food: oats,
        grams: 10,
      );
      final result = await repo.applyPreset(
        presetId: preset,
        date: DateTime.now(),
        intoMealType: MealType.lunch,
      );
      expect(result.copied, 1);
      expect(result.skippedDuplicate, 1);
      final logged = await meals.forDay(DateTime.now());
      expect(logged.singleWhere((e) => e.foodId == milk.id).grams, 20);
      expect(
        logged
            .singleWhere((e) => e.foodId == oats.id && e.mealType == 'lunch')
            .grams,
        150,
      );
    },
  );
  test('empty and missing-food presets retain application feedback', () async {
    await (db.delete(db.foodItems)..where((f) => f.id.equals(milk.id))).go();
    final result = await repo.applyPreset(
      presetId: preset,
      date: DateTime.now(),
      intoMealType: MealType.dinner,
    );
    expect(result.copied, 1);
    expect(result.skippedMissingFood, 1);
    await (db.delete(
      db.mealPresetItems,
    )..where((i) => i.presetId.equals(preset))).go();
    final empty = await repo.applyPreset(
      presetId: preset,
      date: DateTime.now(),
      intoMealType: MealType.dinner,
    );
    expect(empty.copied, 0);
    expect(await meals.forDay(DateTime.now()), hasLength(1));
  });

  test(
    'an insertion failure rolls back the entire merged application',
    () async {
      await db.customStatement(
        'CREATE TRIGGER fail_preset_insert BEFORE INSERT ON meal_entries '
        'WHEN NEW.food_id = ${oats.id} '
        "BEGIN SELECT RAISE(ABORT, 'test insert failure'); END",
      );
      await expectLater(
        repo.applyPreset(
          presetId: preset,
          date: DateTime.now(),
          intoMealType: MealType.lunch,
        ),
        throwsA(anything),
      );
      expect(await meals.forDay(DateTime.now()), isEmpty);
    },
  );

  test('same-name foods with different identities are not merged', () async {
    final original = (await repo.itemsFor(preset)).first;
    final prepared = prepareMealPresetItems([
      original,
      original.copyWith(id: 9999, foodId: 9999),
    ], intoMealType: MealType.lunch);
    expect(prepared, hasLength(2));
    expect(prepared.map((e) => e.grams), [original.grams, original.grams]);
  });
}
