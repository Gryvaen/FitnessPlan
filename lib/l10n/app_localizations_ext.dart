import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';
import '../data/db.dart';
import '../domain/food_quantity.dart';
export '../domain/food_quantity.dart';
import '../domain/body_metrics.dart';
import '../domain/calendar_day.dart';
import '../domain/calorie_calculator.dart';
import '../domain/models.dart';

export 'app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension ActivityLevelL10n on ActivityLevel {
  String label(AppLocalizations l10n) => switch (this) {
    ActivityLevel.sedentary => l10n.activitySedentary,
    ActivityLevel.light => l10n.activityLight,
    ActivityLevel.moderate => l10n.activityModerate,
    ActivityLevel.high => l10n.activityHigh,
    ActivityLevel.athlete => l10n.activityAthlete,
  };
}

extension FitnessGoalL10n on FitnessGoal {
  String label(AppLocalizations l10n) => switch (this) {
    FitnessGoal.cut => l10n.goalCut,
    FitnessGoal.maintain => l10n.goalMaintain,
    FitnessGoal.bulk => l10n.goalBulk,
  };
}

extension MealTypeL10n on MealType {
  String label(AppLocalizations l10n) => switch (this) {
    MealType.breakfast => l10n.mealBreakfast,
    MealType.lunch => l10n.mealLunch,
    MealType.dinner => l10n.mealDinner,
    MealType.snack => l10n.mealSnack,
  };
}

extension ExerciseUnitL10n on ExerciseUnit {
  /// Cardio stores duration as [ExerciseUnit.seconds] but shows minutes.
  bool usesMinutes({String? category}) =>
      this == ExerciseUnit.seconds && category == 'cardio';

  String label(AppLocalizations l10n, {String? category}) => switch (this) {
    ExerciseUnit.reps => l10n.reps,
    ExerciseUnit.seconds =>
      usesMinutes(category: category) ? l10n.minutes : l10n.seconds,
  };

  String targetLabel(AppLocalizations l10n, {String? category}) =>
      switch (this) {
        ExerciseUnit.reps => l10n.targetReps,
        ExerciseUnit.seconds =>
          usesMinutes(category: category)
              ? l10n.targetMinutes
              : l10n.targetSeconds,
      };

  String perSetLabel(AppLocalizations l10n, {String? category}) =>
      switch (this) {
        ExerciseUnit.reps => l10n.trainingRepsPerSet,
        ExerciseUnit.seconds =>
          usesMinutes(category: category)
              ? l10n.trainingMinutesPerSet
              : l10n.trainingSecondsPerSet,
      };

  String unitChoiceLabel(AppLocalizations l10n, {String? category}) =>
      this == ExerciseUnit.reps
      ? l10n.repsCount
      : (category == 'cardio' ? l10n.minutes : l10n.seconds);
}

extension BmiCategoryL10n on BmiCategory {
  String label(AppLocalizations l10n) => switch (this) {
    BmiCategory.underweight => l10n.bmiUnderweight,
    BmiCategory.normal => l10n.bmiNormal,
    BmiCategory.overweight => l10n.bmiOverweight,
    BmiCategory.obese => l10n.bmiObese,
  };
}

extension FfmiBandL10n on FfmiBand {
  String label(AppLocalizations l10n) => switch (this) {
    FfmiBand.average => l10n.ffmiAverage,
    FfmiBand.trained => l10n.ffmiTrained,
    FfmiBand.advanced => l10n.ffmiAdvanced,
    FfmiBand.elite => l10n.ffmiElite,
  };
}

extension SexL10n on Sex {
  String label(AppLocalizations l10n) => switch (this) {
    Sex.male => l10n.male,
    Sex.female => l10n.female,
  };
}

extension CalorieNoteL10n on CalorieNote {
  String localize(AppLocalizations l10n) {
    switch (id) {
      case CalorieNoteId.plateauAdj:
        return l10n.notePlateauAdj(params['adj'] as String);
    }
  }
}

extension CaloriePlanL10n on CaloriePlan {
  String bmrFormula(AppLocalizations l10n) =>
      sex == Sex.male ? l10n.bmrFormulaMale : l10n.bmrFormulaFemale;
}

/// Locale-aware date formatting helpers.
abstract final class AppDates {
  static DateTime dayOnly(DateTime d) => CalendarDay.dayOnly(d);

  static DateTime todayLocal([DateTime? now]) => CalendarDay.todayLocal(now);

  static DateTime addDays(DateTime d, int n) => CalendarDay.addDays(d, n);

  static int daysBetween(DateTime from, DateTime to) =>
      CalendarDay.daysBetween(from, to);

  static bool isLocalToday(DateTime d, [DateTime? now]) =>
      CalendarDay.isLocalToday(d, now);

  /// 24-hour clock time of a logged moment, e.g. `08:05`.
  static String hm(DateTime d) => DateFormat('HH:mm').format(d.toLocal());

  static String md(DateTime d, Locale locale) {
    final code = locale.languageCode;
    if (code == 'zh') return DateFormat('M月d日', 'zh').format(d);
    return DateFormat.MMMd(code).format(d);
  }

  static String ymd(DateTime d, Locale locale) {
    final code = locale.languageCode;
    if (code == 'zh') return DateFormat('yyyy年M月d日', 'zh').format(d);
    return DateFormat.yMMMMd(code).format(d);
  }

  static String ym(DateTime d, Locale locale) {
    final code = locale.languageCode;
    if (code == 'zh') return DateFormat('yyyy年M月', 'zh').format(d);
    return DateFormat.yMMMM(code).format(d);
  }

  static String weekdayShort(DateTime d, Locale locale) {
    return DateFormat.E(locale.languageCode).format(d);
  }

  static String mdWithWeekday(DateTime d, Locale locale) {
    return '${md(d, locale)} ${weekdayShort(d, locale)}';
  }

  static String ymdWithWeekday(DateTime d, Locale locale) {
    return '${ymd(d, locale)} ${weekdayShort(d, locale)}';
  }

  static String relativeDayTitle(
    DateTime d,
    DateTime today,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final day = dayOnly(d);
    final t = dayOnly(today);
    if (day == t) return l10n.todayWord;
    if (day == CalendarDay.addDays(t, -1)) return l10n.yesterday;
    if (day.year == t.year) return mdWithWeekday(day, locale);
    return ymdWithWeekday(day, locale);
  }

  /// Same as [relativeDayTitle], but "今天" / "昨天" get the specific date
  /// appended too (e.g. "今天 9月12日") instead of standing alone.
  static String relativeDayTitleWithDate(
    DateTime d,
    DateTime today,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final day = dayOnly(d);
    final t = dayOnly(today);
    if (day == t) return '${l10n.todayWord} ${md(day, locale)}';
    if (day == CalendarDay.addDays(t, -1)) {
      return '${l10n.yesterday} ${md(day, locale)}';
    }
    return relativeDayTitle(d, today, l10n, locale);
  }
}

extension FoodCategoryL10n on String {
  /// Localize category labels: the custom-food bucket plus all 18 curated
  /// seed categories map to real l10n strings; anything else (defensive,
  /// e.g. legacy data) is returned unchanged.
  String localizedCategory(AppLocalizations l10n) {
    return switch (this) {
      '自定义' => l10n.custom,
      '畜肉' => l10n.foodCategoryLivestock,
      '禽肉' => l10n.foodCategoryPoultry,
      '水产' => l10n.foodCategorySeafood,
      '乳类' => l10n.foodCategoryDairy,
      '蛋类' => l10n.foodCategoryEggs,
      '谷类' => l10n.foodCategoryGrains,
      '薯类' => l10n.foodCategoryTubers,
      '豆类' => l10n.foodCategoryBeans,
      '蔬菜' => l10n.foodCategoryVegetables,
      '菌藻' => l10n.foodCategoryFungiAlgae,
      '水果' => l10n.foodCategoryFruits,
      '坚果' => l10n.foodCategoryNuts,
      '油脂' => l10n.foodCategoryOils,
      '调味品' => l10n.foodCategorySeasonings,
      '饮料' => l10n.foodCategoryBeverages,
      '小吃' => l10n.foodCategorySnacks,
      '糖蜜饯' => l10n.foodCategoryCandiedFruit,
      '包装食品' => l10n.foodCategoryPackaged,
      _ => this,
    };
  }
}

extension FoodItemL10n on FoodItem {
  /// English name when the UI locale is English and a translation exists
  /// ([nameEn] is only populated for curated seed foods); otherwise the
  /// original (Chinese) [name] — including for user-created custom foods,
  /// which never carry an English name.
  String displayName(BuildContext context) {
    final en = nameEn;
    if (en != null &&
        en.isNotEmpty &&
        Localizations.localeOf(context).languageCode == 'en') {
      return en;
    }
    return name;
  }
}

/// Display order for exercise library ExpansionTiles.
const kExerciseCategoryOrder = <String>[
  'chest',
  'back',
  'shoulders',
  'arms',
  'legs',
  'cardio',
  'anaerobic',
  'core',
];

extension ExerciseCategoryL10n on String {
  String localizedExerciseCategory(AppLocalizations l10n) {
    return switch (this) {
      'chest' => l10n.exerciseCategoryChest,
      'back' => l10n.exerciseCategoryBack,
      'shoulders' => l10n.exerciseCategoryShoulders,
      'arms' => l10n.exerciseCategoryArms,
      'legs' => l10n.exerciseCategoryLegs,
      'cardio' => l10n.exerciseCategoryCardio,
      'anaerobic' => l10n.exerciseCategoryAnaerobic,
      'core' => l10n.exerciseCategoryCore,
      'comprehensive' => l10n.exerciseCategoryComprehensive,
      // Legacy keys before v12 migration.
      'shoulders_arms' => l10n.exerciseCategoryArms,
      'core_timed' => l10n.exerciseCategoryCore,
      'custom' => l10n.exerciseCategoryCore,
      'other' => l10n.exerciseCategoryOther,
      _ => this,
    };
  }
}

extension FoodQuantityL10n on FoodItem {
  String quantityLabel(AppLocalizations l10n) =>
      countsAsWater ? l10n.volumeMl : l10n.grams;
  String per100Label(AppLocalizations l10n) =>
      countsAsWater ? l10n.per100ml : l10n.per100g;
}
