import '../data/db.dart';

/// Default logged amount for water foods that have never been recorded.
const kDefaultWaterLogMl = 250.0;

/// Quick portion: one cup of water.
const kWaterCupPortionMl = 250.0;

/// Quick portion: one bottle of water.
const kWaterBottlePortionMl = 500.0;

/// Water foods (`waterMlPer100 > 0`) are logged in millilitres.
/// Internal amount stays in the existing grams field at 1 ml = 1 g.
extension FoodQuantity on FoodItem {
  bool get countsAsWater => waterMlPer100 > 0;
  String get quantityUnit => countsAsWater ? 'ml' : 'g';

  /// Last logged amount, or 250 ml for a first water log / 100 g otherwise.
  double defaultLogGrams(double? lastGrams) =>
      lastGrams ?? (countsAsWater ? kDefaultWaterLogMl : 100);
}

extension MealQuantity on MealEntry {
  /// Snapshot millilitres keep historical water logs displaying as ml even
  /// if the catalog later stops counting the food.
  String get quantityUnit => waterMl > 0 ? 'ml' : 'g';
}

/// Drinking-water millilitres snapshotted onto a meal entry at save time.
double mealWaterMl({
  required FoodItem food,
  required double grams,
  bool caloriesOnly = false,
}) {
  if (caloriesOnly || food.waterMlPer100 <= 0) return 0;
  return grams * food.waterMlPer100 / 100;
}
