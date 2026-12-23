import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get appTitle;

  /// No description provided for @loadingTitleLeft.
  ///
  /// In en, this message translates to:
  /// **'Discipline'**
  String get loadingTitleLeft;

  /// No description provided for @loadingTitleRight.
  ///
  /// In en, this message translates to:
  /// **'Freedom'**
  String get loadingTitleRight;

  /// No description provided for @loadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every effort brings you closer to freedom'**
  String get loadingSubtitle;

  /// No description provided for @loadingPreparingPlan.
  ///
  /// In en, this message translates to:
  /// **'Preparing today\'s plan'**
  String get loadingPreparingPlan;

  /// No description provided for @loadingPreparationFailed.
  ///
  /// In en, this message translates to:
  /// **'Preparation failed. Please try again'**
  String get loadingPreparationFailed;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get confirm;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @overwrite.
  ///
  /// In en, this message translates to:
  /// **'Overwrite'**
  String get overwrite;

  /// No description provided for @changeName.
  ///
  /// In en, this message translates to:
  /// **'Change name'**
  String get changeName;

  /// No description provided for @append.
  ///
  /// In en, this message translates to:
  /// **'Append'**
  String get append;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @leaveBlank.
  ///
  /// In en, this message translates to:
  /// **'Leave blank'**
  String get leaveBlank;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @writing.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get writing;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @unsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get unsaved;

  /// No description provided for @calculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating…'**
  String get calculating;

  /// No description provided for @timing.
  ///
  /// In en, this message translates to:
  /// **'Timing…'**
  String get timing;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @sex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get sex;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @ageUnit.
  ///
  /// In en, this message translates to:
  /// **'yr'**
  String get ageUnit;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @currentWeight.
  ///
  /// In en, this message translates to:
  /// **'Current weight'**
  String get currentWeight;

  /// No description provided for @targetWeight.
  ///
  /// In en, this message translates to:
  /// **'Target weight'**
  String get targetWeight;

  /// No description provided for @activityLevel.
  ///
  /// In en, this message translates to:
  /// **'Activity level'**
  String get activityLevel;

  /// No description provided for @goal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goal;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @mealType.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get mealType;

  /// No description provided for @grams.
  ///
  /// In en, this message translates to:
  /// **'Grams'**
  String get grams;

  /// No description provided for @calories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get calories;

  /// No description provided for @protein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get protein;

  /// No description provided for @carbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get carbs;

  /// No description provided for @fat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get fat;

  /// No description provided for @alcohol.
  ///
  /// In en, this message translates to:
  /// **'Alcohol'**
  String get alcohol;

  /// No description provided for @proteinShort.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get proteinShort;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @unfavorite.
  ///
  /// In en, this message translates to:
  /// **'Unfavorite'**
  String get unfavorite;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @foodCategoryLivestock.
  ///
  /// In en, this message translates to:
  /// **'Livestock Meat'**
  String get foodCategoryLivestock;

  /// No description provided for @foodCategoryPoultry.
  ///
  /// In en, this message translates to:
  /// **'Poultry'**
  String get foodCategoryPoultry;

  /// No description provided for @foodCategorySeafood.
  ///
  /// In en, this message translates to:
  /// **'Seafood'**
  String get foodCategorySeafood;

  /// No description provided for @foodCategoryDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get foodCategoryDairy;

  /// No description provided for @foodCategoryEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get foodCategoryEggs;

  /// No description provided for @foodCategoryGrains.
  ///
  /// In en, this message translates to:
  /// **'Grains'**
  String get foodCategoryGrains;

  /// No description provided for @foodCategoryTubers.
  ///
  /// In en, this message translates to:
  /// **'Tubers'**
  String get foodCategoryTubers;

  /// No description provided for @foodCategoryBeans.
  ///
  /// In en, this message translates to:
  /// **'Beans & Soy'**
  String get foodCategoryBeans;

  /// No description provided for @foodCategoryVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get foodCategoryVegetables;

  /// No description provided for @foodCategoryFungiAlgae.
  ///
  /// In en, this message translates to:
  /// **'Fungi & Algae'**
  String get foodCategoryFungiAlgae;

  /// No description provided for @foodCategoryFruits.
  ///
  /// In en, this message translates to:
  /// **'Fruits'**
  String get foodCategoryFruits;

  /// No description provided for @foodCategoryNuts.
  ///
  /// In en, this message translates to:
  /// **'Nuts & Seeds'**
  String get foodCategoryNuts;

  /// No description provided for @foodCategoryOils.
  ///
  /// In en, this message translates to:
  /// **'Oils & Fats'**
  String get foodCategoryOils;

  /// No description provided for @foodCategorySeasonings.
  ///
  /// In en, this message translates to:
  /// **'Seasonings'**
  String get foodCategorySeasonings;

  /// No description provided for @foodCategoryBeverages.
  ///
  /// In en, this message translates to:
  /// **'Beverages'**
  String get foodCategoryBeverages;

  /// No description provided for @foodCategorySnacks.
  ///
  /// In en, this message translates to:
  /// **'Snacks'**
  String get foodCategorySnacks;

  /// No description provided for @foodCategoryCandiedFruit.
  ///
  /// In en, this message translates to:
  /// **'Sweets & Preserved Fruit'**
  String get foodCategoryCandiedFruit;

  /// No description provided for @foodCategoryPackaged.
  ///
  /// In en, this message translates to:
  /// **'Packaged Foods'**
  String get foodCategoryPackaged;

  /// No description provided for @searchFood.
  ///
  /// In en, this message translates to:
  /// **'Search foods'**
  String get searchFood;

  /// No description provided for @noFoodFound.
  ///
  /// In en, this message translates to:
  /// **'No foods found'**
  String get noFoodFound;

  /// No description provided for @commonPortions.
  ///
  /// In en, this message translates to:
  /// **'Common portions'**
  String get commonPortions;

  /// No description provided for @logMeal.
  ///
  /// In en, this message translates to:
  /// **'Log meal'**
  String get logMeal;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @toolbox.
  ///
  /// In en, this message translates to:
  /// **'Toolbox'**
  String get toolbox;

  /// No description provided for @records.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get records;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @me.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get me;

  /// No description provided for @foods.
  ///
  /// In en, this message translates to:
  /// **'Foods'**
  String get foods;

  /// No description provided for @todayWord.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayWord;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @exercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get exercise;

  /// No description provided for @targetSets.
  ///
  /// In en, this message translates to:
  /// **'Target sets'**
  String get targetSets;

  /// No description provided for @targetReps.
  ///
  /// In en, this message translates to:
  /// **'Target reps'**
  String get targetReps;

  /// No description provided for @targetSeconds.
  ///
  /// In en, this message translates to:
  /// **'Target seconds'**
  String get targetSeconds;

  /// No description provided for @targetMinutes.
  ///
  /// In en, this message translates to:
  /// **'Target minutes'**
  String get targetMinutes;

  /// No description provided for @addExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get addExercise;

  /// No description provided for @exerciseNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get exerciseNoteLabel;

  /// No description provided for @actualWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get actualWeightLabel;

  /// No description provided for @optionalHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optionalHint;

  /// No description provided for @reps.
  ///
  /// In en, this message translates to:
  /// **'reps'**
  String get reps;

  /// No description provided for @seconds.
  ///
  /// In en, this message translates to:
  /// **'sec'**
  String get seconds;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minutes;

  /// No description provided for @repsCount.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get repsCount;

  /// No description provided for @deleteRecord.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get deleteRecord;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Daily records'**
  String get history;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// No description provided for @bodyFatPct.
  ///
  /// In en, this message translates to:
  /// **'Body fat %'**
  String get bodyFatPct;

  /// No description provided for @neck.
  ///
  /// In en, this message translates to:
  /// **'Neck'**
  String get neck;

  /// No description provided for @waist.
  ///
  /// In en, this message translates to:
  /// **'Waist'**
  String get waist;

  /// No description provided for @hip.
  ///
  /// In en, this message translates to:
  /// **'Hip'**
  String get hip;

  /// No description provided for @portion.
  ///
  /// In en, this message translates to:
  /// **'Portion'**
  String get portion;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSelection;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get completed;

  /// No description provided for @goRecords.
  ///
  /// In en, this message translates to:
  /// **'Go to Records'**
  String get goRecords;

  /// No description provided for @startWriting.
  ///
  /// In en, this message translates to:
  /// **'Start writing'**
  String get startWriting;

  /// No description provided for @checkUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdate;

  /// No description provided for @installDownloadedUpdate.
  ///
  /// In en, this message translates to:
  /// **'Install v{version}'**
  String installDownloadedUpdate(String version);

  /// No description provided for @downloadInstall.
  ///
  /// In en, this message translates to:
  /// **'Download & install'**
  String get downloadInstall;

  /// No description provided for @clearData.
  ///
  /// In en, this message translates to:
  /// **'Clear data'**
  String get clearData;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportData;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get importData;

  /// No description provided for @importDataBody.
  ///
  /// In en, this message translates to:
  /// **'Import will replace all local data (meals, weight, workouts, profile, etc.). Continue?'**
  String get importDataBody;

  /// No description provided for @importDataDone.
  ///
  /// In en, this message translates to:
  /// **'Data imported'**
  String get importDataDone;

  /// No description provided for @importDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importDataFailed(String error);

  /// No description provided for @importBackupTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of the app. Update the app, then import it again.'**
  String get importBackupTooNew;

  /// No description provided for @exportDataDone.
  ///
  /// In en, this message translates to:
  /// **'Data exported — save it somewhere safe'**
  String get exportDataDone;

  /// No description provided for @exportDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String exportDataFailed(String error);

  /// No description provided for @exportToFolder.
  ///
  /// In en, this message translates to:
  /// **'Save to folder'**
  String get exportToFolder;

  /// No description provided for @exportToFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a file name and location'**
  String get exportToFolderHint;

  /// No description provided for @exportViaShare.
  ///
  /// In en, this message translates to:
  /// **'Share with another app'**
  String get exportViaShare;

  /// No description provided for @exportViaShareHint.
  ///
  /// In en, this message translates to:
  /// **'Send to Drive, Files, and more'**
  String get exportViaShareHint;

  /// No description provided for @exportDataSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String exportDataSavedTo(String path);

  /// No description provided for @dataManagement.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get dataManagement;

  /// No description provided for @aboutLocalPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Data stays on this device — no account, no cloud'**
  String get aboutLocalPrivacy;

  /// No description provided for @calcMethod.
  ///
  /// In en, this message translates to:
  /// **'How it\'s calculated'**
  String get calcMethod;

  /// No description provided for @tdeeCalcMethod.
  ///
  /// In en, this message translates to:
  /// **'TDEE calculation method'**
  String get tdeeCalcMethod;

  /// No description provided for @dailyQuota.
  ///
  /// In en, this message translates to:
  /// **'Daily targets'**
  String get dailyQuota;

  /// No description provided for @foodLibrary.
  ///
  /// In en, this message translates to:
  /// **'Food library'**
  String get foodLibrary;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories'**
  String get noCategories;

  /// No description provided for @noFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites'**
  String get noFavorites;

  /// No description provided for @categoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No foods in this category'**
  String get categoryEmpty;

  /// No description provided for @foodNotFound.
  ///
  /// In en, this message translates to:
  /// **'Food not found'**
  String get foodNotFound;

  /// No description provided for @foodNotFoundShort.
  ///
  /// In en, this message translates to:
  /// **'Food not found'**
  String get foodNotFoundShort;

  /// No description provided for @recordNotFound.
  ///
  /// In en, this message translates to:
  /// **'Record not found'**
  String get recordNotFound;

  /// No description provided for @invalidFood.
  ///
  /// In en, this message translates to:
  /// **'Invalid food'**
  String get invalidFood;

  /// No description provided for @invalidRecord.
  ///
  /// In en, this message translates to:
  /// **'Invalid record'**
  String get invalidRecord;

  /// No description provided for @per100g.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g'**
  String get per100g;

  /// No description provided for @nutritionIntake.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutritionIntake;

  /// No description provided for @convertResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get convertResult;

  /// No description provided for @recentlyEaten.
  ///
  /// In en, this message translates to:
  /// **'Recently eaten'**
  String get recentlyEaten;

  /// No description provided for @badgeRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get badgeRecent;

  /// No description provided for @badgeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Fav'**
  String get badgeFavorite;

  /// No description provided for @mealPresets.
  ///
  /// In en, this message translates to:
  /// **'Meal presets'**
  String get mealPresets;

  /// No description provided for @presetsTab.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get presetsTab;

  /// No description provided for @collectionItems.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String collectionItems(int count);

  /// No description provided for @noPresets.
  ///
  /// In en, this message translates to:
  /// **'No meal presets yet'**
  String get noPresets;

  /// No description provided for @presetAddToday.
  ///
  /// In en, this message translates to:
  /// **'Add to today'**
  String get presetAddToday;

  /// No description provided for @presetAddToMeal.
  ///
  /// In en, this message translates to:
  /// **'Add to today\'s {meal}'**
  String presetAddToMeal(String meal);

  /// No description provided for @presetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit preset'**
  String get presetEdit;

  /// No description provided for @presetAddFood.
  ///
  /// In en, this message translates to:
  /// **'Add food'**
  String get presetAddFood;

  /// No description provided for @presetEmpty.
  ///
  /// In en, this message translates to:
  /// **'This preset has no foods'**
  String get presetEmpty;

  /// No description provided for @presetNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a preset name'**
  String get presetNameRequired;

  /// No description provided for @confirmDeletePresetFood.
  ///
  /// In en, this message translates to:
  /// **'Remove this food from the preset?'**
  String get confirmDeletePresetFood;

  /// No description provided for @confirmClearPresetMeal.
  ///
  /// In en, this message translates to:
  /// **'Remove all foods in {meal} from the preset?'**
  String confirmClearPresetMeal(String meal);

  /// No description provided for @presetItemsRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one food'**
  String get presetItemsRequired;

  /// No description provided for @presetGramsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Grams must be greater than zero'**
  String get presetGramsInvalid;

  /// No description provided for @presetUpdated.
  ///
  /// In en, this message translates to:
  /// **'Preset updated'**
  String get presetUpdated;

  /// No description provided for @presetNotFound.
  ///
  /// In en, this message translates to:
  /// **'Preset not found'**
  String get presetNotFound;

  /// No description provided for @presetAppliedResult.
  ///
  /// In en, this message translates to:
  /// **'Added {added}, skipped {duplicate} duplicates and {missing} missing foods'**
  String presetAppliedResult(int added, int duplicate, int missing);

  /// No description provided for @presetFoodSearch.
  ///
  /// In en, this message translates to:
  /// **'Search foods to add'**
  String get presetFoodSearch;

  /// No description provided for @saveAsPreset.
  ///
  /// In en, this message translates to:
  /// **'Save as preset'**
  String get saveAsPreset;

  /// No description provided for @presetSaved.
  ///
  /// In en, this message translates to:
  /// **'Preset saved'**
  String get presetSaved;

  /// No description provided for @presetNameExists.
  ///
  /// In en, this message translates to:
  /// **'Preset name already exists'**
  String get presetNameExists;

  /// No description provided for @presetNameExistsConfirm.
  ///
  /// In en, this message translates to:
  /// **'A preset named \"{name}\" already exists. Overwrite it, or change the name?'**
  String presetNameExistsConfirm(String name);

  /// No description provided for @saveAsPlan.
  ///
  /// In en, this message translates to:
  /// **'Save as workout plan'**
  String get saveAsPlan;

  /// No description provided for @planSaved.
  ///
  /// In en, this message translates to:
  /// **'Workout plan saved'**
  String get planSaved;

  /// No description provided for @noWorkoutToSave.
  ///
  /// In en, this message translates to:
  /// **'Nothing to save for this day'**
  String get noWorkoutToSave;

  /// No description provided for @copyYesterday.
  ///
  /// In en, this message translates to:
  /// **'Append yesterday'**
  String get copyYesterday;

  /// No description provided for @copyNamed.
  ///
  /// In en, this message translates to:
  /// **'Append {name}'**
  String copyNamed(String name);

  /// No description provided for @yesterdayNamed.
  ///
  /// In en, this message translates to:
  /// **'Yesterday\'s {name}'**
  String yesterdayNamed(String name);

  /// No description provided for @copyYesterdayWorkout.
  ///
  /// In en, this message translates to:
  /// **'Append yesterday\'s workout'**
  String get copyYesterdayWorkout;

  /// No description provided for @copyYesterdayWorkoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Append yesterday\'s plans whose names are not already in today\'s workout?'**
  String get copyYesterdayWorkoutConfirm;

  /// No description provided for @copiedWorkoutItems.
  ///
  /// In en, this message translates to:
  /// **'Appended {n} exercises'**
  String copiedWorkoutItems(int n);

  /// No description provided for @skippedDuplicatePlans.
  ///
  /// In en, this message translates to:
  /// **', skipped {n} plans with the same name'**
  String skippedDuplicatePlans(int n);

  /// No description provided for @nothingNewToAppend.
  ///
  /// In en, this message translates to:
  /// **'Nothing new to append; names already exist today'**
  String get nothingNewToAppend;

  /// No description provided for @skippedDuplicateFoods.
  ///
  /// In en, this message translates to:
  /// **', skipped {n} foods with the same name'**
  String skippedDuplicateFoods(int n);

  /// No description provided for @yesterdayNoWorkout.
  ///
  /// In en, this message translates to:
  /// **'No workout logged yesterday'**
  String get yesterdayNoWorkout;

  /// No description provided for @backfillMeal.
  ///
  /// In en, this message translates to:
  /// **'Backfill'**
  String get backfillMeal;

  /// No description provided for @prevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get prevDay;

  /// No description provided for @nextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDay;

  /// No description provided for @cut100Kcal.
  ///
  /// In en, this message translates to:
  /// **'Cut 100 kcal'**
  String get cut100Kcal;

  /// No description provided for @walk3000Btn.
  ///
  /// In en, this message translates to:
  /// **'+~3000 steps'**
  String get walk3000Btn;

  /// No description provided for @walk3000Snack.
  ///
  /// In en, this message translates to:
  /// **'Try ~3000 extra steps/day first.'**
  String get walk3000Snack;

  /// No description provided for @cutAdjCapReached.
  ///
  /// In en, this message translates to:
  /// **'Adjustment limit reached'**
  String get cutAdjCapReached;

  /// No description provided for @possiblePlateau.
  ///
  /// In en, this message translates to:
  /// **'Possible plateau — try increasing carbs'**
  String get possiblePlateau;

  /// No description provided for @noLogsToSave.
  ///
  /// In en, this message translates to:
  /// **'Nothing to save for this day'**
  String get noLogsToSave;

  /// No description provided for @yesterdayNoLogs.
  ///
  /// In en, this message translates to:
  /// **'No logs yesterday'**
  String get yesterdayNoLogs;

  /// No description provided for @emptyMealsToday.
  ///
  /// In en, this message translates to:
  /// **'No logs yet — tap + to log'**
  String get emptyMealsToday;

  /// No description provided for @emptyMealsThatDay.
  ///
  /// In en, this message translates to:
  /// **'No logs that day (view only)'**
  String get emptyMealsThatDay;

  /// No description provided for @noMealsThatDay.
  ///
  /// In en, this message translates to:
  /// **'No meals logged that day'**
  String get noMealsThatDay;

  /// No description provided for @emptyWeightLogs.
  ///
  /// In en, this message translates to:
  /// **'No logs yet — tap + to add'**
  String get emptyWeightLogs;

  /// No description provided for @pastDayReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Past days are view-only'**
  String get pastDayReadOnly;

  /// No description provided for @chartWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get chartWeightTitle;

  /// No description provided for @chartWeightEmpty.
  ///
  /// In en, this message translates to:
  /// **'No weight data'**
  String get chartWeightEmpty;

  /// No description provided for @chartBfTitle.
  ///
  /// In en, this message translates to:
  /// **'Body fat (%)'**
  String get chartBfTitle;

  /// No description provided for @chartBfEmpty.
  ///
  /// In en, this message translates to:
  /// **'No body-fat logs'**
  String get chartBfEmpty;

  /// No description provided for @logWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Log weight'**
  String get logWeightTitle;

  /// No description provided for @fabLogWeight.
  ///
  /// In en, this message translates to:
  /// **'Log weight'**
  String get fabLogWeight;

  /// No description provided for @fabNewPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get fabNewPlan;

  /// No description provided for @fabWriteNote.
  ///
  /// In en, this message translates to:
  /// **'Write note'**
  String get fabWriteNote;

  /// No description provided for @segmentBody.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get segmentBody;

  /// No description provided for @segmentTrain.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get segmentTrain;

  /// No description provided for @segmentNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get segmentNotes;

  /// No description provided for @customExercise.
  ///
  /// In en, this message translates to:
  /// **'Custom exercise'**
  String get customExercise;

  /// No description provided for @exerciseName.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get exerciseName;

  /// No description provided for @repsOrSeconds.
  ///
  /// In en, this message translates to:
  /// **'Reps / sec'**
  String get repsOrSeconds;

  /// No description provided for @repsOrMinutes.
  ///
  /// In en, this message translates to:
  /// **'Reps / min'**
  String get repsOrMinutes;

  /// No description provided for @exerciseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Exercise library'**
  String get exerciseLibrary;

  /// No description provided for @noExercises.
  ///
  /// In en, this message translates to:
  /// **'No exercises'**
  String get noExercises;

  /// No description provided for @exerciseCategoryChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get exerciseCategoryChest;

  /// No description provided for @exerciseCategoryBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get exerciseCategoryBack;

  /// No description provided for @exerciseCategoryShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get exerciseCategoryShoulders;

  /// No description provided for @exerciseCategoryArms.
  ///
  /// In en, this message translates to:
  /// **'Arms'**
  String get exerciseCategoryArms;

  /// No description provided for @exerciseCategoryLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get exerciseCategoryLegs;

  /// No description provided for @exerciseCategoryCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get exerciseCategoryCore;

  /// No description provided for @exerciseCategoryCoreTimed.
  ///
  /// In en, this message translates to:
  /// **'Core (timed)'**
  String get exerciseCategoryCoreTimed;

  /// No description provided for @exerciseCategoryCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get exerciseCategoryCardio;

  /// No description provided for @exerciseCategoryAnaerobic.
  ///
  /// In en, this message translates to:
  /// **'Anaerobic'**
  String get exerciseCategoryAnaerobic;

  /// No description provided for @exerciseCategoryShouldersArms.
  ///
  /// In en, this message translates to:
  /// **'Shoulders & arms'**
  String get exerciseCategoryShouldersArms;

  /// No description provided for @exerciseCategoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get exerciseCategoryCustom;

  /// No description provided for @exerciseCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get exerciseCategoryOther;

  /// No description provided for @exerciseCategoryComprehensive.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get exerciseCategoryComprehensive;

  /// No description provided for @workoutPlans.
  ///
  /// In en, this message translates to:
  /// **'Workout plans'**
  String get workoutPlans;

  /// No description provided for @emptyPlans.
  ///
  /// In en, this message translates to:
  /// **'No plans yet — tap + to create'**
  String get emptyPlans;

  /// No description provided for @noMatchingPlans.
  ///
  /// In en, this message translates to:
  /// **'No matching plans'**
  String get noMatchingPlans;

  /// No description provided for @deletePlan.
  ///
  /// In en, this message translates to:
  /// **'Delete plan'**
  String get deletePlan;

  /// No description provided for @noExercisesInPlan.
  ///
  /// In en, this message translates to:
  /// **'No exercises'**
  String get noExercisesInPlan;

  /// No description provided for @workoutHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent workouts'**
  String get workoutHistory;

  /// No description provided for @stepHistory.
  ///
  /// In en, this message translates to:
  /// **'Daily steps'**
  String get stepHistory;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @nSteps.
  ///
  /// In en, this message translates to:
  /// **'{n} steps'**
  String nSteps(int n);

  /// No description provided for @fiber.
  ///
  /// In en, this message translates to:
  /// **'Fiber'**
  String get fiber;

  /// No description provided for @sodium.
  ///
  /// In en, this message translates to:
  /// **'Sodium'**
  String get sodium;

  /// No description provided for @sugar.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get sugar;

  /// No description provided for @saturatedFat.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat'**
  String get saturatedFat;

  /// No description provided for @calcium.
  ///
  /// In en, this message translates to:
  /// **'Calcium'**
  String get calcium;

  /// No description provided for @nutrientRef.
  ///
  /// In en, this message translates to:
  /// **'Daily nutrient guide'**
  String get nutrientRef;

  /// No description provided for @nutrientRefSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Healthy adults aged 18–49 · beyond calories and macros'**
  String get nutrientRefSubtitle;

  /// No description provided for @nutrientRefGroupLimit.
  ///
  /// In en, this message translates to:
  /// **'Keep under'**
  String get nutrientRefGroupLimit;

  /// No description provided for @nutrientRefGroupFats.
  ///
  /// In en, this message translates to:
  /// **'Fat balance'**
  String get nutrientRefGroupFats;

  /// No description provided for @nutrientRefGroupEnough.
  ///
  /// In en, this message translates to:
  /// **'Get enough'**
  String get nutrientRefGroupEnough;

  /// No description provided for @nutrientRefGroupMinerals.
  ///
  /// In en, this message translates to:
  /// **'Minerals'**
  String get nutrientRefGroupMinerals;

  /// No description provided for @nutrientRefGroupVitamins.
  ///
  /// In en, this message translates to:
  /// **'Vitamins'**
  String get nutrientRefGroupVitamins;

  /// No description provided for @nutrientRefGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get nutrientRefGroupOther;

  /// No description provided for @nutrientRefSodiumNote.
  ///
  /// In en, this message translates to:
  /// **'About 5 g of salt'**
  String get nutrientRefSodiumNote;

  /// No description provided for @nutrientRefSatFatValue.
  ///
  /// In en, this message translates to:
  /// **'< 10% of kcal'**
  String get nutrientRefSatFatValue;

  /// No description provided for @nutrientRefSatFatNote.
  ///
  /// In en, this message translates to:
  /// **'About 22 g at 2000 kcal'**
  String get nutrientRefSatFatNote;

  /// No description provided for @nutrientRefTransFat.
  ///
  /// In en, this message translates to:
  /// **'Trans fat'**
  String get nutrientRefTransFat;

  /// No description provided for @nutrientRefTransFatNote.
  ///
  /// In en, this message translates to:
  /// **'Mostly from hydrogenated oils'**
  String get nutrientRefTransFatNote;

  /// No description provided for @nutrientRefAddedSugar.
  ///
  /// In en, this message translates to:
  /// **'Added sugar'**
  String get nutrientRefAddedSugar;

  /// No description provided for @nutrientRefAddedSugarValue.
  ///
  /// In en, this message translates to:
  /// **'< 50 g, ideally < 25 g'**
  String get nutrientRefAddedSugarValue;

  /// No description provided for @nutrientRefAddedSugarNote.
  ///
  /// In en, this message translates to:
  /// **'Label \"sugar\" also counts natural sugars'**
  String get nutrientRefAddedSugarNote;

  /// No description provided for @nutrientRefCholesterol.
  ///
  /// In en, this message translates to:
  /// **'Cholesterol'**
  String get nutrientRefCholesterol;

  /// No description provided for @nutrientRefCholesterolValue.
  ///
  /// In en, this message translates to:
  /// **'No hard cap'**
  String get nutrientRefCholesterolValue;

  /// No description provided for @nutrientRefCholesterolNote.
  ///
  /// In en, this message translates to:
  /// **'Common guide < 300 mg; one egg ≈ 186 mg'**
  String get nutrientRefCholesterolNote;

  /// No description provided for @nutrientRefAlcoholNote.
  ///
  /// In en, this message translates to:
  /// **'None is best'**
  String get nutrientRefAlcoholNote;

  /// No description provided for @nutrientRefCaffeine.
  ///
  /// In en, this message translates to:
  /// **'Caffeine'**
  String get nutrientRefCaffeine;

  /// No description provided for @nutrientRefCaffeineNote.
  ///
  /// In en, this message translates to:
  /// **'≤ 200 mg during pregnancy'**
  String get nutrientRefCaffeineNote;

  /// No description provided for @nutrientRefTotalFat.
  ///
  /// In en, this message translates to:
  /// **'Total fat'**
  String get nutrientRefTotalFat;

  /// No description provided for @nutrientRefTotalFatValue.
  ///
  /// In en, this message translates to:
  /// **'20–30% of kcal'**
  String get nutrientRefTotalFatValue;

  /// No description provided for @nutrientRefOmega6.
  ///
  /// In en, this message translates to:
  /// **'Omega-6 PUFA'**
  String get nutrientRefOmega6;

  /// No description provided for @nutrientRefOmega6Value.
  ///
  /// In en, this message translates to:
  /// **'2.5–9% of kcal'**
  String get nutrientRefOmega6Value;

  /// No description provided for @nutrientRefOmega6Note.
  ///
  /// In en, this message translates to:
  /// **'Plenty in vegetable oils, rarely short'**
  String get nutrientRefOmega6Note;

  /// No description provided for @nutrientRefOmega3.
  ///
  /// In en, this message translates to:
  /// **'Omega-3 PUFA'**
  String get nutrientRefOmega3;

  /// No description provided for @nutrientRefOmega3Value.
  ///
  /// In en, this message translates to:
  /// **'0.5–2% of kcal'**
  String get nutrientRefOmega3Value;

  /// No description provided for @nutrientRefEpaDhaNote.
  ///
  /// In en, this message translates to:
  /// **'Oily fish twice a week'**
  String get nutrientRefEpaDhaNote;

  /// No description provided for @nutrientRefMufa.
  ///
  /// In en, this message translates to:
  /// **'Monounsaturated fat'**
  String get nutrientRefMufa;

  /// No description provided for @nutrientRefMufaValue.
  ///
  /// In en, this message translates to:
  /// **'Fills the rest'**
  String get nutrientRefMufaValue;

  /// No description provided for @nutrientRefMufaNote.
  ///
  /// In en, this message translates to:
  /// **'Olive oil, tea-seed oil, nuts'**
  String get nutrientRefMufaNote;

  /// No description provided for @nutrientRefPotassium.
  ///
  /// In en, this message translates to:
  /// **'Potassium'**
  String get nutrientRefPotassium;

  /// No description provided for @nutrientRefPotassiumNote.
  ///
  /// In en, this message translates to:
  /// **'Aim for sodium : potassium ≤ 1'**
  String get nutrientRefPotassiumNote;

  /// No description provided for @nutrientRefWater.
  ///
  /// In en, this message translates to:
  /// **'Drinking water'**
  String get nutrientRefWater;

  /// No description provided for @nutrientRefWaterValue.
  ///
  /// In en, this message translates to:
  /// **'M 1700 / F 1500 mL'**
  String get nutrientRefWaterValue;

  /// No description provided for @nutrientRefWaterNote.
  ///
  /// In en, this message translates to:
  /// **'More when training or sweating'**
  String get nutrientRefWaterNote;

  /// No description provided for @nutrientRefCalciumNote.
  ///
  /// In en, this message translates to:
  /// **'Upper limit 2000 mg'**
  String get nutrientRefCalciumNote;

  /// No description provided for @nutrientRefIron.
  ///
  /// In en, this message translates to:
  /// **'Iron'**
  String get nutrientRefIron;

  /// No description provided for @nutrientRefIronValue.
  ///
  /// In en, this message translates to:
  /// **'M 12 / F 18 mg'**
  String get nutrientRefIronValue;

  /// No description provided for @nutrientRefZinc.
  ///
  /// In en, this message translates to:
  /// **'Zinc'**
  String get nutrientRefZinc;

  /// No description provided for @nutrientRefZincValue.
  ///
  /// In en, this message translates to:
  /// **'M 12 / F 8.5 mg'**
  String get nutrientRefZincValue;

  /// No description provided for @nutrientRefMagnesium.
  ///
  /// In en, this message translates to:
  /// **'Magnesium'**
  String get nutrientRefMagnesium;

  /// No description provided for @nutrientRefPhosphorus.
  ///
  /// In en, this message translates to:
  /// **'Phosphorus'**
  String get nutrientRefPhosphorus;

  /// No description provided for @nutrientRefIodine.
  ///
  /// In en, this message translates to:
  /// **'Iodine'**
  String get nutrientRefIodine;

  /// No description provided for @nutrientRefSelenium.
  ///
  /// In en, this message translates to:
  /// **'Selenium'**
  String get nutrientRefSelenium;

  /// No description provided for @nutrientRefVitaminA.
  ///
  /// In en, this message translates to:
  /// **'Vitamin A'**
  String get nutrientRefVitaminA;

  /// No description provided for @nutrientRefVitaminAValue.
  ///
  /// In en, this message translates to:
  /// **'M 770 / F 660 μg RAE'**
  String get nutrientRefVitaminAValue;

  /// No description provided for @nutrientRefVitaminD.
  ///
  /// In en, this message translates to:
  /// **'Vitamin D'**
  String get nutrientRefVitaminD;

  /// No description provided for @nutrientRefVitaminDNote.
  ///
  /// In en, this message translates to:
  /// **'Upper limit 50 μg'**
  String get nutrientRefVitaminDNote;

  /// No description provided for @nutrientRefVitaminE.
  ///
  /// In en, this message translates to:
  /// **'Vitamin E'**
  String get nutrientRefVitaminE;

  /// No description provided for @nutrientRefVitaminK.
  ///
  /// In en, this message translates to:
  /// **'Vitamin K'**
  String get nutrientRefVitaminK;

  /// No description provided for @nutrientRefVitaminB1.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B1'**
  String get nutrientRefVitaminB1;

  /// No description provided for @nutrientRefVitaminB2.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B2'**
  String get nutrientRefVitaminB2;

  /// No description provided for @nutrientRefVitaminB1B2Value.
  ///
  /// In en, this message translates to:
  /// **'M 1.4 / F 1.2 mg'**
  String get nutrientRefVitaminB1B2Value;

  /// No description provided for @nutrientRefVitaminB12.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B12'**
  String get nutrientRefVitaminB12;

  /// No description provided for @nutrientRefFolate.
  ///
  /// In en, this message translates to:
  /// **'Folate'**
  String get nutrientRefFolate;

  /// No description provided for @nutrientRefVitaminC.
  ///
  /// In en, this message translates to:
  /// **'Vitamin C'**
  String get nutrientRefVitaminC;

  /// No description provided for @nutrientRefVitaminCNote.
  ///
  /// In en, this message translates to:
  /// **'200 mg suggested for chronic-disease prevention'**
  String get nutrientRefVitaminCNote;

  /// No description provided for @nutrientRefPurine.
  ///
  /// In en, this message translates to:
  /// **'Purine'**
  String get nutrientRefPurine;

  /// No description provided for @nutrientRefPurineValue.
  ///
  /// In en, this message translates to:
  /// **'No limit if healthy'**
  String get nutrientRefPurineValue;

  /// No description provided for @nutrientRefPurineNote.
  ///
  /// In en, this message translates to:
  /// **'Gout or high uric acid: < 300 mg, flare-ups < 150 mg (clinical rule of thumb)'**
  String get nutrientRefPurineNote;

  /// No description provided for @nutrientRefFootnote.
  ///
  /// In en, this message translates to:
  /// **'Based on the Chinese DRIs (2023), the Dietary Guidelines for Chinese Residents (2022) and WHO advice. For healthy adults; if pregnant, breastfeeding or managing a chronic condition, follow your doctor.'**
  String get nutrientRefFootnote;

  /// No description provided for @nutrientRefGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Nutrient guide'**
  String get nutrientRefGuideTitle;

  /// No description provided for @nutrientRefGuideHint.
  ///
  /// In en, this message translates to:
  /// **'What each one does, where to get it, and what to watch'**
  String get nutrientRefGuideHint;

  /// No description provided for @nutrientRefRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'What it does'**
  String get nutrientRefRoleLabel;

  /// No description provided for @nutrientRefSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Where to get it'**
  String get nutrientRefSourceLabel;

  /// No description provided for @nutrientRefNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get nutrientRefNoteLabel;

  /// No description provided for @nutrientRefSodiumRole.
  ///
  /// In en, this message translates to:
  /// **'Keeps fluid balance, blood pressure and nerve–muscle function; too much raises blood pressure'**
  String get nutrientRefSodiumRole;

  /// No description provided for @nutrientRefSodiumSource.
  ///
  /// In en, this message translates to:
  /// **'Salt, soy sauce, oyster sauce, MSG, pickled and cured foods, processed food, takeaway'**
  String get nutrientRefSodiumSource;

  /// No description provided for @nutrientRefSatFatRole.
  ///
  /// In en, this message translates to:
  /// **'Supplies energy and helps make hormones; too much raises LDL cholesterol'**
  String get nutrientRefSatFatRole;

  /// No description provided for @nutrientRefSatFatSource.
  ///
  /// In en, this message translates to:
  /// **'Fatty meat, lard, butter, cream, whole milk, coconut and palm oil, poultry skin'**
  String get nutrientRefSatFatSource;

  /// No description provided for @nutrientRefTransFatRole.
  ///
  /// In en, this message translates to:
  /// **'No nutritional need; raises bad cholesterol and lowers good cholesterol'**
  String get nutrientRefTransFatRole;

  /// No description provided for @nutrientRefTransFatSource.
  ///
  /// In en, this message translates to:
  /// **'Hydrogenated oils, shortening, non-dairy creamer, some pastries, repeatedly fried food'**
  String get nutrientRefTransFatSource;

  /// No description provided for @nutrientRefAddedSugarRole.
  ///
  /// In en, this message translates to:
  /// **'Energy only; too much drives weight gain, tooth decay, blood sugar and triglycerides'**
  String get nutrientRefAddedSugarRole;

  /// No description provided for @nutrientRefAddedSugarSource.
  ///
  /// In en, this message translates to:
  /// **'Sugary drinks, milk tea, desserts, sweets, sauces, sweetened yogurt'**
  String get nutrientRefAddedSugarSource;

  /// No description provided for @nutrientRefCholesterolRole.
  ///
  /// In en, this message translates to:
  /// **'Builds cell membranes and makes hormones, vitamin D and bile acids; the body makes most of it'**
  String get nutrientRefCholesterolRole;

  /// No description provided for @nutrientRefCholesterolSource.
  ///
  /// In en, this message translates to:
  /// **'Egg yolk, organ meats, shrimp and crab roe, squid, fatty meat'**
  String get nutrientRefCholesterolSource;

  /// No description provided for @nutrientRefAlcoholRole.
  ///
  /// In en, this message translates to:
  /// **'No nutritional value, about 7 kcal per gram; harms the liver and raises the risk of several cancers'**
  String get nutrientRefAlcoholRole;

  /// No description provided for @nutrientRefAlcoholSource.
  ///
  /// In en, this message translates to:
  /// **'All alcoholic drinks'**
  String get nutrientRefAlcoholSource;

  /// No description provided for @nutrientRefCaffeineRole.
  ///
  /// In en, this message translates to:
  /// **'Boosts alertness and exercise performance; too much causes palpitations and poor sleep'**
  String get nutrientRefCaffeineRole;

  /// No description provided for @nutrientRefCaffeineSource.
  ///
  /// In en, this message translates to:
  /// **'Coffee, tea, cola, energy drinks, dark chocolate'**
  String get nutrientRefCaffeineSource;

  /// No description provided for @nutrientRefTotalFatRole.
  ///
  /// In en, this message translates to:
  /// **'Supplies energy, helps absorb vitamins A/D/E/K, builds cell membranes'**
  String get nutrientRefTotalFatRole;

  /// No description provided for @nutrientRefTotalFatSource.
  ///
  /// In en, this message translates to:
  /// **'Cooking oil, meat, nuts, dairy'**
  String get nutrientRefTotalFatSource;

  /// No description provided for @nutrientRefOmega6Role.
  ///
  /// In en, this message translates to:
  /// **'Essential fatty acid for cell membranes and inflammation control'**
  String get nutrientRefOmega6Role;

  /// No description provided for @nutrientRefOmega6Source.
  ///
  /// In en, this message translates to:
  /// **'Soybean, corn and sunflower oil, nuts'**
  String get nutrientRefOmega6Source;

  /// No description provided for @nutrientRefOmega3Role.
  ///
  /// In en, this message translates to:
  /// **'Essential fatty acid; anti-inflammatory, heart-protective, supports brain and vision'**
  String get nutrientRefOmega3Role;

  /// No description provided for @nutrientRefOmega3Source.
  ///
  /// In en, this message translates to:
  /// **'Flaxseed oil, perilla oil, walnuts, chia seeds'**
  String get nutrientRefOmega3Source;

  /// No description provided for @nutrientRefEpaDhaRole.
  ///
  /// In en, this message translates to:
  /// **'Lowers triglycerides and protects the heart; DHA is a key part of the brain and retina'**
  String get nutrientRefEpaDhaRole;

  /// No description provided for @nutrientRefEpaDhaSource.
  ///
  /// In en, this message translates to:
  /// **'Oily fish such as salmon, mackerel, sardines and saury; fish oil'**
  String get nutrientRefEpaDhaSource;

  /// No description provided for @nutrientRefMufaRole.
  ///
  /// In en, this message translates to:
  /// **'Improves blood lipids when it replaces saturated fat'**
  String get nutrientRefMufaRole;

  /// No description provided for @nutrientRefMufaSource.
  ///
  /// In en, this message translates to:
  /// **'Olive, tea-seed and rapeseed oil, avocado, almonds, peanuts'**
  String get nutrientRefMufaSource;

  /// No description provided for @nutrientRefFiberRole.
  ///
  /// In en, this message translates to:
  /// **'Keeps the gut moving, adds fullness, steadies blood sugar, lowers cholesterol'**
  String get nutrientRefFiberRole;

  /// No description provided for @nutrientRefFiberSource.
  ///
  /// In en, this message translates to:
  /// **'Whole grains, beans, vegetables, fruit, mushrooms and seaweed'**
  String get nutrientRefFiberSource;

  /// No description provided for @nutrientRefPotassiumRole.
  ///
  /// In en, this message translates to:
  /// **'Keeps heart rhythm and muscle function; helps flush sodium and lower blood pressure'**
  String get nutrientRefPotassiumRole;

  /// No description provided for @nutrientRefPotassiumSource.
  ///
  /// In en, this message translates to:
  /// **'Bananas, potatoes, sweet potatoes, spinach, beans, mushrooms, milk'**
  String get nutrientRefPotassiumSource;

  /// No description provided for @nutrientRefWaterRole.
  ///
  /// In en, this message translates to:
  /// **'Regulates body temperature, carries nutrients, clears waste'**
  String get nutrientRefWaterRole;

  /// No description provided for @nutrientRefWaterSource.
  ///
  /// In en, this message translates to:
  /// **'Plain water, tea, soup, water in fruit and vegetables'**
  String get nutrientRefWaterSource;

  /// No description provided for @nutrientRefCalciumRole.
  ///
  /// In en, this message translates to:
  /// **'Builds bones and teeth; needed for muscle contraction and nerve signals'**
  String get nutrientRefCalciumRole;

  /// No description provided for @nutrientRefCalciumSource.
  ///
  /// In en, this message translates to:
  /// **'Milk, yogurt, cheese, tofu, dark leafy greens, small fish and shrimp eaten with bones'**
  String get nutrientRefCalciumSource;

  /// No description provided for @nutrientRefIronRole.
  ///
  /// In en, this message translates to:
  /// **'Makes hemoglobin to carry oxygen; shortage causes anemia and fatigue'**
  String get nutrientRefIronRole;

  /// No description provided for @nutrientRefIronSource.
  ///
  /// In en, this message translates to:
  /// **'Red meat, liver and blood products, wood ear fungus, spinach (plant iron absorbs poorly; pair it with vitamin C)'**
  String get nutrientRefIronSource;

  /// No description provided for @nutrientRefZincRole.
  ///
  /// In en, this message translates to:
  /// **'Supports immunity, wound healing, taste and growth'**
  String get nutrientRefZincRole;

  /// No description provided for @nutrientRefZincSource.
  ///
  /// In en, this message translates to:
  /// **'Oysters, red meat, eggs, nuts, whole grains'**
  String get nutrientRefZincSource;

  /// No description provided for @nutrientRefMagnesiumRole.
  ///
  /// In en, this message translates to:
  /// **'Takes part in 300+ enzyme reactions; supports muscles, nerves and bones'**
  String get nutrientRefMagnesiumRole;

  /// No description provided for @nutrientRefMagnesiumSource.
  ///
  /// In en, this message translates to:
  /// **'Nuts, dark leafy greens, whole grains, beans, dark chocolate'**
  String get nutrientRefMagnesiumSource;

  /// No description provided for @nutrientRefPhosphorusRole.
  ///
  /// In en, this message translates to:
  /// **'Builds bones and teeth and powers energy metabolism; rarely short'**
  String get nutrientRefPhosphorusRole;

  /// No description provided for @nutrientRefPhosphorusSource.
  ///
  /// In en, this message translates to:
  /// **'Meat, fish, eggs, dairy, beans, nuts'**
  String get nutrientRefPhosphorusSource;

  /// No description provided for @nutrientRefIodineRole.
  ///
  /// In en, this message translates to:
  /// **'Makes thyroid hormones that regulate metabolism'**
  String get nutrientRefIodineRole;

  /// No description provided for @nutrientRefIodineSource.
  ///
  /// In en, this message translates to:
  /// **'Iodized salt, kelp, nori, sea fish'**
  String get nutrientRefIodineSource;

  /// No description provided for @nutrientRefSeleniumRole.
  ///
  /// In en, this message translates to:
  /// **'Antioxidant; protects the thyroid and immune function'**
  String get nutrientRefSeleniumRole;

  /// No description provided for @nutrientRefSeleniumSource.
  ///
  /// In en, this message translates to:
  /// **'Seafood, organ meats, meat, eggs, Brazil nuts'**
  String get nutrientRefSeleniumSource;

  /// No description provided for @nutrientRefVitaminARole.
  ///
  /// In en, this message translates to:
  /// **'Supports vision (especially at night), skin, mucous membranes and immunity'**
  String get nutrientRefVitaminARole;

  /// No description provided for @nutrientRefVitaminASource.
  ///
  /// In en, this message translates to:
  /// **'Liver, egg yolk, dairy; beta-carotene in carrots, pumpkin and dark greens converts to it'**
  String get nutrientRefVitaminASource;

  /// No description provided for @nutrientRefVitaminDRole.
  ///
  /// In en, this message translates to:
  /// **'Helps absorb calcium; supports bones and muscles'**
  String get nutrientRefVitaminDRole;

  /// No description provided for @nutrientRefVitaminDSource.
  ///
  /// In en, this message translates to:
  /// **'Sunlight on skin, oily fish, egg yolk, fortified milk'**
  String get nutrientRefVitaminDSource;

  /// No description provided for @nutrientRefVitaminERole.
  ///
  /// In en, this message translates to:
  /// **'Antioxidant that protects cell membranes'**
  String get nutrientRefVitaminERole;

  /// No description provided for @nutrientRefVitaminESource.
  ///
  /// In en, this message translates to:
  /// **'Vegetable oils, nuts, seeds, leafy greens'**
  String get nutrientRefVitaminESource;

  /// No description provided for @nutrientRefVitaminKRole.
  ///
  /// In en, this message translates to:
  /// **'Needed for blood clotting and bone metabolism'**
  String get nutrientRefVitaminKRole;

  /// No description provided for @nutrientRefVitaminKSource.
  ///
  /// In en, this message translates to:
  /// **'Dark leafy greens such as spinach and broccoli, natto'**
  String get nutrientRefVitaminKSource;

  /// No description provided for @nutrientRefVitaminB1Role.
  ///
  /// In en, this message translates to:
  /// **'Turns carbohydrates into energy; supports nerve function'**
  String get nutrientRefVitaminB1Role;

  /// No description provided for @nutrientRefVitaminB1Source.
  ///
  /// In en, this message translates to:
  /// **'Whole grains, beans, lean pork, nuts; little in refined rice and flour'**
  String get nutrientRefVitaminB1Source;

  /// No description provided for @nutrientRefVitaminB2Role.
  ///
  /// In en, this message translates to:
  /// **'Supports energy metabolism, skin and the lining of the mouth'**
  String get nutrientRefVitaminB2Role;

  /// No description provided for @nutrientRefVitaminB2Source.
  ///
  /// In en, this message translates to:
  /// **'Dairy, eggs, liver, lean meat, leafy greens'**
  String get nutrientRefVitaminB2Source;

  /// No description provided for @nutrientRefVitaminB12Role.
  ///
  /// In en, this message translates to:
  /// **'Helps make blood and keeps nerves healthy; shortage causes anemia'**
  String get nutrientRefVitaminB12Role;

  /// No description provided for @nutrientRefVitaminB12Source.
  ///
  /// In en, this message translates to:
  /// **'Only in animal foods: meat, fish, eggs, dairy; vegans need a supplement'**
  String get nutrientRefVitaminB12Source;

  /// No description provided for @nutrientRefFolateRole.
  ///
  /// In en, this message translates to:
  /// **'Needed for cell division and blood; prevents neural tube defects in early pregnancy'**
  String get nutrientRefFolateRole;

  /// No description provided for @nutrientRefFolateSource.
  ///
  /// In en, this message translates to:
  /// **'Dark leafy greens, beans, liver, citrus'**
  String get nutrientRefFolateSource;

  /// No description provided for @nutrientRefVitaminCRole.
  ///
  /// In en, this message translates to:
  /// **'Antioxidant; helps make collagen, absorb iron and support immunity'**
  String get nutrientRefVitaminCRole;

  /// No description provided for @nutrientRefVitaminCSource.
  ///
  /// In en, this message translates to:
  /// **'Fresh produce such as jujubes, kiwi, citrus, bell peppers, broccoli'**
  String get nutrientRefVitaminCSource;

  /// No description provided for @nutrientRefPurineRole.
  ///
  /// In en, this message translates to:
  /// **'Breaks down into uric acid; too much uric acid can trigger gout'**
  String get nutrientRefPurineRole;

  /// No description provided for @nutrientRefPurineSource.
  ///
  /// In en, this message translates to:
  /// **'Organ meats, rich meat broth, seafood such as sardines and shellfish, beer; beans and mushrooms are moderate'**
  String get nutrientRefPurineSource;

  /// No description provided for @fiberG.
  ///
  /// In en, this message translates to:
  /// **'Fiber (g)'**
  String get fiberG;

  /// No description provided for @sodiumMg.
  ///
  /// In en, this message translates to:
  /// **'Sodium (mg)'**
  String get sodiumMg;

  /// No description provided for @sugarG.
  ///
  /// In en, this message translates to:
  /// **'Sugar (g)'**
  String get sugarG;

  /// No description provided for @saturatedFatG.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat (g)'**
  String get saturatedFatG;

  /// No description provided for @calciumMg.
  ///
  /// In en, this message translates to:
  /// **'Calcium (mg)'**
  String get calciumMg;

  /// No description provided for @fiberGOptional.
  ///
  /// In en, this message translates to:
  /// **'Fiber (g, optional)'**
  String get fiberGOptional;

  /// No description provided for @sodiumMgOptional.
  ///
  /// In en, this message translates to:
  /// **'Sodium (mg, optional)'**
  String get sodiumMgOptional;

  /// No description provided for @sugarGOptional.
  ///
  /// In en, this message translates to:
  /// **'Sugar (g, optional)'**
  String get sugarGOptional;

  /// No description provided for @saturatedFatGOptional.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat (g, optional)'**
  String get saturatedFatGOptional;

  /// No description provided for @calciumMgOptional.
  ///
  /// In en, this message translates to:
  /// **'Calcium (mg, optional)'**
  String get calciumMgOptional;

  /// No description provided for @stepsStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'System steps synced'**
  String get stepsStatusConnected;

  /// No description provided for @stepsStatusDenied.
  ///
  /// In en, this message translates to:
  /// **'Physical activity permission not granted'**
  String get stepsStatusDenied;

  /// No description provided for @stepsStatusEmpty.
  ///
  /// In en, this message translates to:
  /// **'Connected, but 0 steps read for today'**
  String get stepsStatusEmpty;

  /// No description provided for @stepsStatusUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Step sync is not supported on this platform'**
  String get stepsStatusUnsupported;

  /// No description provided for @stepsStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing steps…'**
  String get stepsStatusSyncing;

  /// No description provided for @stepsStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Step sync failed'**
  String get stepsStatusFailed;

  /// No description provided for @stepsStatusRetryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap for details'**
  String get stepsStatusRetryHint;

  /// No description provided for @stepsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Step sync'**
  String get stepsSheetTitle;

  /// No description provided for @stepsSheetSourceHint.
  ///
  /// In en, this message translates to:
  /// **'Steps are the larger of Health Connect and the phone\'s step sensor. Without Health Connect data, the sensor counts from first authorization; earlier steps that day can\'t be recovered.'**
  String get stepsSheetSourceHint;

  /// No description provided for @stepsSheetEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Health app shows steps but this is 0? Allow this app to read steps in Health Connect.'**
  String get stepsSheetEmptyHint;

  /// No description provided for @stepsSheetDeniedHint.
  ///
  /// In en, this message translates to:
  /// **'Allow Physical activity in system settings, then resync.'**
  String get stepsSheetDeniedHint;

  /// No description provided for @stepsSheetResync.
  ///
  /// In en, this message translates to:
  /// **'Resync'**
  String get stepsSheetResync;

  /// No description provided for @stepsSheetHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How steps are counted'**
  String get stepsSheetHowItWorks;

  /// No description provided for @stepsBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization may stop counting'**
  String get stepsBatteryTitle;

  /// No description provided for @stepsSheetOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Health & permission settings'**
  String get stepsSheetOpenSettings;

  /// No description provided for @stepsServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Background step counting'**
  String get stepsServiceTitle;

  /// No description provided for @stepsServiceHint.
  ///
  /// In en, this message translates to:
  /// **'Keeps an ongoing notification so counting continues when the system limits background apps.'**
  String get stepsServiceHint;

  /// No description provided for @noSetLogs.
  ///
  /// In en, this message translates to:
  /// **'No set logs'**
  String get noSetLogs;

  /// No description provided for @addExercisesFirst.
  ///
  /// In en, this message translates to:
  /// **'Add exercises in the library first, then come back to build your plan'**
  String get addExercisesFirst;

  /// No description provided for @addExercisesFirstShort.
  ///
  /// In en, this message translates to:
  /// **'Add exercises first'**
  String get addExercisesFirstShort;

  /// No description provided for @goToExerciseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Open library'**
  String get goToExerciseLibrary;

  /// No description provided for @addTodayExercise.
  ///
  /// In en, this message translates to:
  /// **'Add today\'s exercise'**
  String get addTodayExercise;

  /// No description provided for @planNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a plan name'**
  String get planNameRequired;

  /// No description provided for @selectOneExercise.
  ///
  /// In en, this message translates to:
  /// **'Select at least one exercise'**
  String get selectOneExercise;

  /// No description provided for @newPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get newPlan;

  /// No description provided for @editPlan.
  ///
  /// In en, this message translates to:
  /// **'Edit plan'**
  String get editPlan;

  /// No description provided for @planName.
  ///
  /// In en, this message translates to:
  /// **'Plan name'**
  String get planName;

  /// No description provided for @planNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Upper-body bodyweight'**
  String get planNameHint;

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'Duration (sec)'**
  String get durationSeconds;

  /// No description provided for @completedSets.
  ///
  /// In en, this message translates to:
  /// **'Completed sets'**
  String get completedSets;

  /// No description provided for @notesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Log training feel, sleep, or diet deviations'**
  String get notesEmptyHint;

  /// No description provided for @notesEmptyCta.
  ///
  /// In en, this message translates to:
  /// **'Tap + to start writing'**
  String get notesEmptyCta;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Log today\'s training feel, sleep, or diet…'**
  String get noteHint;

  /// No description provided for @noteModeRecord.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get noteModeRecord;

  /// No description provided for @noteModePlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get noteModePlan;

  /// No description provided for @notePlanItemHint.
  ///
  /// In en, this message translates to:
  /// **'Plan item'**
  String get notePlanItemHint;

  /// No description provided for @addPlanItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addPlanItem;

  /// No description provided for @unsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChanges;

  /// No description provided for @unsavedChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Profile has unsaved edits. What next?'**
  String get unsavedChangesBody;

  /// No description provided for @dailyWaterGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily water goal'**
  String get dailyWaterGoal;

  /// No description provided for @createProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your profile'**
  String get createProfileTitle;

  /// No description provided for @createProfileHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your stats to generate daily calorie and macro targets.'**
  String get createProfileHint;

  /// No description provided for @calculateAndStart.
  ///
  /// In en, this message translates to:
  /// **'Calculate & start'**
  String get calculateAndStart;

  /// No description provided for @addCommonPortion.
  ///
  /// In en, this message translates to:
  /// **'Add portion'**
  String get addCommonPortion;

  /// No description provided for @editCommonPortion.
  ///
  /// In en, this message translates to:
  /// **'Edit portion'**
  String get editCommonPortion;

  /// No description provided for @portionNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1 bowl / 500 ml bottle'**
  String get portionNameHint;

  /// No description provided for @manualGramsToggle.
  ///
  /// In en, this message translates to:
  /// **'Enter grams manually'**
  String get manualGramsToggle;

  /// No description provided for @invalidGramsValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a value greater than 0'**
  String get invalidGramsValue;

  /// No description provided for @manualWeightToggle.
  ///
  /// In en, this message translates to:
  /// **'Enter weight manually'**
  String get manualWeightToggle;

  /// No description provided for @invalidWeightValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight greater than 0'**
  String get invalidWeightValue;

  /// No description provided for @deleteCustomFood.
  ///
  /// In en, this message translates to:
  /// **'Delete custom food'**
  String get deleteCustomFood;

  /// No description provided for @deleteCustomFoodBody.
  ///
  /// In en, this message translates to:
  /// **'Delete? Past logs keep the name.'**
  String get deleteCustomFoodBody;

  /// No description provided for @noPortionsHint.
  ///
  /// In en, this message translates to:
  /// **'None yet — quick-pick when logging'**
  String get noPortionsHint;

  /// No description provided for @deleteCommonPortion.
  ///
  /// In en, this message translates to:
  /// **'Delete portion'**
  String get deleteCommonPortion;

  /// No description provided for @confirmDeleteCommonPortion.
  ///
  /// In en, this message translates to:
  /// **'Delete the portion \"{name}\"?'**
  String confirmDeleteCommonPortion(String name);

  /// No description provided for @customFoodAdded.
  ///
  /// In en, this message translates to:
  /// **'Custom food added'**
  String get customFoodAdded;

  /// No description provided for @editCustomFood.
  ///
  /// In en, this message translates to:
  /// **'Edit custom food'**
  String get editCustomFood;

  /// No description provided for @addCustomFood.
  ///
  /// In en, this message translates to:
  /// **'Add custom food'**
  String get addCustomFood;

  /// No description provided for @per100gNutrition.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g nutrition'**
  String get per100gNutrition;

  /// No description provided for @kcalField.
  ///
  /// In en, this message translates to:
  /// **'Calories (kcal)'**
  String get kcalField;

  /// No description provided for @kjField.
  ///
  /// In en, this message translates to:
  /// **'Calories (kJ)'**
  String get kjField;

  /// No description provided for @proteinG.
  ///
  /// In en, this message translates to:
  /// **'Protein (g)'**
  String get proteinG;

  /// No description provided for @carbG.
  ///
  /// In en, this message translates to:
  /// **'Carbs (g)'**
  String get carbG;

  /// No description provided for @fatG.
  ///
  /// In en, this message translates to:
  /// **'Fat (g)'**
  String get fatG;

  /// No description provided for @alcoholGOptional.
  ///
  /// In en, this message translates to:
  /// **'Alcohol (g, optional)'**
  String get alcoholGOptional;

  /// No description provided for @selectFoodAndGrams.
  ///
  /// In en, this message translates to:
  /// **'Select a food and grams'**
  String get selectFoodAndGrams;

  /// No description provided for @mealDateRangeError.
  ///
  /// In en, this message translates to:
  /// **'Meals only within the past year through today'**
  String get mealDateRangeError;

  /// No description provided for @searchToLog.
  ///
  /// In en, this message translates to:
  /// **'Search a food to start logging'**
  String get searchToLog;

  /// No description provided for @confirmDeleteMeal.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get confirmDeleteMeal;

  /// No description provided for @clearThisMeal.
  ///
  /// In en, this message translates to:
  /// **'Clear this meal'**
  String get clearThisMeal;

  /// No description provided for @confirmClearMeal.
  ///
  /// In en, this message translates to:
  /// **'Delete all {name} entries logged today?'**
  String confirmClearMeal(String name);

  /// No description provided for @clearTodayMeals.
  ///
  /// In en, this message translates to:
  /// **'Delete all of today’s logs'**
  String get clearTodayMeals;

  /// No description provided for @confirmClearTodayMeals.
  ///
  /// In en, this message translates to:
  /// **'Delete all {count} meal logs from today? This can’t be undone.'**
  String confirmClearTodayMeals(int count);

  /// No description provided for @clearedTodayMeals.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} logs'**
  String clearedTodayMeals(int count);

  /// No description provided for @clearTodayWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Delete all of today’s logs'**
  String get clearTodayWorkouts;

  /// No description provided for @confirmClearTodayWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Delete all {count} exercises from today, including logged sets? This can’t be undone.'**
  String confirmClearTodayWorkouts(int count);

  /// No description provided for @clearedTodayWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} exercises'**
  String clearedTodayWorkouts(int count);

  /// No description provided for @toolBodyFat.
  ///
  /// In en, this message translates to:
  /// **'Body-fat estimate'**
  String get toolBodyFat;

  /// No description provided for @toolBodyFatSub.
  ///
  /// In en, this message translates to:
  /// **'US Navy circumference method'**
  String get toolBodyFatSub;

  /// No description provided for @toolBodyMetrics.
  ///
  /// In en, this message translates to:
  /// **'Body metrics'**
  String get toolBodyMetrics;

  /// No description provided for @toolBodyMetricsSub.
  ///
  /// In en, this message translates to:
  /// **'BMI, ideal weight, WHtR, FFMI'**
  String get toolBodyMetricsSub;

  /// No description provided for @toolFoodConvert.
  ///
  /// In en, this message translates to:
  /// **'Food convert'**
  String get toolFoodConvert;

  /// No description provided for @toolFoodConvertSub.
  ///
  /// In en, this message translates to:
  /// **'Convert macros by grams'**
  String get toolFoodConvertSub;

  /// No description provided for @toolRestTimer.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get toolRestTimer;

  /// No description provided for @toolRestTimerSub.
  ///
  /// In en, this message translates to:
  /// **'Between-set timer with lock-screen alerts'**
  String get toolRestTimerSub;

  /// No description provided for @toolCalculator.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get toolCalculator;

  /// No description provided for @toolCalculatorSub.
  ///
  /// In en, this message translates to:
  /// **'Basic arithmetic'**
  String get toolCalculatorSub;

  /// No description provided for @toolEnergyConvert.
  ///
  /// In en, this message translates to:
  /// **'kcal / kJ convert'**
  String get toolEnergyConvert;

  /// No description provided for @toolEnergyConvertSub.
  ///
  /// In en, this message translates to:
  /// **'Convert energy between kcal and kJ'**
  String get toolEnergyConvertSub;

  /// No description provided for @toolsDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Results are not saved to profile or meal logs by default.'**
  String get toolsDisclaimer;

  /// No description provided for @bfDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'US Navy estimate — not a scale/DEXA reading.'**
  String get bfDisclaimer;

  /// No description provided for @abdomenWaist.
  ///
  /// In en, this message translates to:
  /// **'Abdomen (waist)'**
  String get abdomenWaist;

  /// No description provided for @estimatedBf.
  ///
  /// In en, this message translates to:
  /// **'Estimated body fat'**
  String get estimatedBf;

  /// No description provided for @bfCircumferenceError.
  ///
  /// In en, this message translates to:
  /// **'Check measurements: waist/abdomen must exceed neck.'**
  String get bfCircumferenceError;

  /// No description provided for @writeBfToWeight.
  ///
  /// In en, this message translates to:
  /// **'Save BF% to today\'s weight log'**
  String get writeBfToWeight;

  /// No description provided for @bfNoWeightLog.
  ///
  /// In en, this message translates to:
  /// **'No weight log today — log weight first'**
  String get bfNoWeightLog;

  /// No description provided for @metricsLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Local estimates only; won\'t change your profile. Tap to expand formulas.'**
  String get metricsLocalOnly;

  /// No description provided for @bodyFat.
  ///
  /// In en, this message translates to:
  /// **'Body fat'**
  String get bodyFat;

  /// No description provided for @idealWeightDevine.
  ///
  /// In en, this message translates to:
  /// **'Ideal weight (Devine)'**
  String get idealWeightDevine;

  /// No description provided for @whtr.
  ///
  /// In en, this message translates to:
  /// **'Waist-to-height'**
  String get whtr;

  /// No description provided for @leanMass.
  ///
  /// In en, this message translates to:
  /// **'Lean mass'**
  String get leanMass;

  /// No description provided for @normalizedFfmi.
  ///
  /// In en, this message translates to:
  /// **'Normalized FFMI'**
  String get normalizedFfmi;

  /// No description provided for @normalizedFfmiUnit.
  ///
  /// In en, this message translates to:
  /// **'Adjusted to 1.8 m'**
  String get normalizedFfmiUnit;

  /// No description provided for @ffmiNeedBf.
  ///
  /// In en, this message translates to:
  /// **'FFMI: enter valid body fat (0–100%).'**
  String get ffmiNeedBf;

  /// No description provided for @bmiFormula.
  ///
  /// In en, this message translates to:
  /// **'BMI = weight(kg) ÷ height(m)²\n= {weight} ÷ {heightM}²\n= {bmi}\n\nWHO categories:\nUnderweight < 18.5 · Normal 18.5–24.9\nOverweight 25–29.9 · Obese ≥ 30'**
  String bmiFormula(String weight, String heightM, String bmi);

  /// No description provided for @idealWeightFormula.
  ///
  /// In en, this message translates to:
  /// **'Devine formula ({sex})\nHeight = {heightCm} cm ≈ {heightIn} in\nIdeal weight = {base} + 2.3 × (height inches − 60)\n= {base} + 2.3 × {inchesOver}\n= {ideal} kg\n\nBelow 5 ft (152.4 cm), use base {base} kg.'**
  String idealWeightFormula(
    String sex,
    String heightCm,
    String heightIn,
    String base,
    String inchesOver,
    String ideal,
  );

  /// No description provided for @whtrFormula.
  ///
  /// In en, this message translates to:
  /// **'WHtR = waist(cm) ÷ height(cm)\n= {waist} ÷ {heightCm}\n= {whtr}\n\nLower is generally better (within reason)\n≤ {ref}: healthier reference; clearly above: often higher abdominal-fat risk.'**
  String whtrFormula(String waist, String heightCm, String whtr, String ref);

  /// No description provided for @whtrAboveNow.
  ///
  /// In en, this message translates to:
  /// **'\n\nCurrently above the reference line.'**
  String get whtrAboveNow;

  /// No description provided for @leanMassFormula.
  ///
  /// In en, this message translates to:
  /// **'Fat-free mass FFM = weight × (1 − body fat%)\n= {weight} × (1 − {bf}%)\n= {ffm} kg'**
  String leanMassFormula(String weight, String bf, String ffm);

  /// No description provided for @ffmiFormula.
  ///
  /// In en, this message translates to:
  /// **'FFMI = FFM(kg) ÷ height(m)²\n= {ffm} ÷ {heightM}²\n= {ffmi}\n\nAdult male rough guide:\n<19 average · 19–21 trained\n22–23 advanced · ≥24 elite reference\nWomen usually ~3–5 lower; not a hard standard.'**
  String ffmiFormula(String ffm, String heightM, String ffmi);

  /// No description provided for @normalizedFfmiFormula.
  ///
  /// In en, this message translates to:
  /// **'Normalized FFMI = FFMI + 6.1 × (1.8 − height_m)\n= {ffmi} + 6.1 × (1.8 − {heightM})\n= {normFfmi}\n\nAdjusts for height away from 1.8 m for comparability.'**
  String normalizedFfmiFormula(String ffmi, String heightM, String normFfmi);

  /// No description provided for @foodConvertHint.
  ///
  /// In en, this message translates to:
  /// **'Search or pick a favorite to add it below — add as many foods as you like to see their combined totals.'**
  String get foodConvertHint;

  /// No description provided for @addedFoodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Added ({count})'**
  String addedFoodsTitle(int count);

  /// No description provided for @clearAllFoods.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAllFoods;

  /// No description provided for @restNotifyPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'Without notification permission, lock-screen alerts may not fire; foreground timer still works.'**
  String get restNotifyPermissionHint;

  /// No description provided for @restTimerNotificationMissing.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications for lock-screen rest alerts. The countdown still works here.'**
  String get restTimerNotificationMissing;

  /// No description provided for @restTimerExactAlarmMissing.
  ///
  /// In en, this message translates to:
  /// **'Allow exact alarms for reliable on-time alerts in the background.'**
  String get restTimerExactAlarmMissing;

  /// No description provided for @restTimerScheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not schedule the background alert. The countdown still works here.'**
  String get restTimerScheduleFailed;

  /// No description provided for @restTimerBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'May be late in background'**
  String get restTimerBackgroundTitle;

  /// No description provided for @restTimerBackgroundDetail.
  ///
  /// In en, this message translates to:
  /// **'The system freezes background apps, so the alert may wait until you return. Allow background activity for this app in its battery settings.'**
  String get restTimerBackgroundDetail;

  /// No description provided for @restTimerBackgroundSnack.
  ///
  /// In en, this message translates to:
  /// **'Alerts may be delayed while you use other apps'**
  String get restTimerBackgroundSnack;

  /// No description provided for @restTimerAlarmDelayed.
  ///
  /// In en, this message translates to:
  /// **'Your last rest alert was delayed {seconds}s by the system'**
  String restTimerAlarmDelayed(int seconds);

  /// No description provided for @restTimerReviewPermissions.
  ///
  /// In en, this message translates to:
  /// **'Review permissions'**
  String get restTimerReviewPermissions;

  /// No description provided for @restTimerAlertSettings.
  ///
  /// In en, this message translates to:
  /// **'Alert settings'**
  String get restTimerAlertSettings;

  /// No description provided for @restTimerAlertBoth.
  ///
  /// In en, this message translates to:
  /// **'Ring and vibrate'**
  String get restTimerAlertBoth;

  /// No description provided for @restTimerAlertRingOnly.
  ///
  /// In en, this message translates to:
  /// **'Ring only'**
  String get restTimerAlertRingOnly;

  /// No description provided for @restTimerAlertVibrateOnly.
  ///
  /// In en, this message translates to:
  /// **'Vibrate only'**
  String get restTimerAlertVibrateOnly;

  /// No description provided for @restDoneSnack.
  ///
  /// In en, this message translates to:
  /// **'Rest over — next set'**
  String get restDoneSnack;

  /// No description provided for @restTimerIntro.
  ///
  /// In en, this message translates to:
  /// **'Between-set countdown. With notifications, alerts work on lock screen / background.'**
  String get restTimerIntro;

  /// No description provided for @workoutReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to train'**
  String get workoutReminderTitle;

  /// No description provided for @workoutReminderBodyNormal.
  ///
  /// In en, this message translates to:
  /// **'Log a set today and keep the streak going.'**
  String get workoutReminderBodyNormal;

  /// No description provided for @workoutReminderBodyEncourage.
  ///
  /// In en, this message translates to:
  /// **'Missed yesterday? No worries — move today and you’ll feel better.'**
  String get workoutReminderBodyEncourage;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Workout, water, meals and weigh-in'**
  String get remindersSubtitle;

  /// No description provided for @workoutReminderTile.
  ///
  /// In en, this message translates to:
  /// **'Daily workout reminder'**
  String get workoutReminderTile;

  /// No description provided for @workoutReminderSubtitleOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on to get a daily training nudge'**
  String get workoutReminderSubtitleOff;

  /// No description provided for @workoutReminderSubtitleOn.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String workoutReminderSubtitleOn(String time);

  /// No description provided for @workoutReminderPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission denied; daily reminder stays off.'**
  String get workoutReminderPermissionDenied;

  /// No description provided for @reminderWaterTitle.
  ///
  /// In en, this message translates to:
  /// **'Drink water'**
  String get reminderWaterTitle;

  /// No description provided for @reminderWaterBody.
  ///
  /// In en, this message translates to:
  /// **'Time to drink water. Drinking more water helps with bowel movements.'**
  String get reminderWaterBody;

  /// No description provided for @reminderMealTitle.
  ///
  /// In en, this message translates to:
  /// **'Log your meals'**
  String get reminderMealTitle;

  /// No description provided for @reminderMealBody.
  ///
  /// In en, this message translates to:
  /// **'Don\'t forget to record what you ate today. Precise logging helps you know your body precisely.'**
  String get reminderMealBody;

  /// No description provided for @reminderWeighInTitle.
  ///
  /// In en, this message translates to:
  /// **'Weigh-in'**
  String get reminderWeighInTitle;

  /// No description provided for @reminderWeighInBody.
  ///
  /// In en, this message translates to:
  /// **'Step on the scale and log today\'s weight. Once a week is enough — don\'t focus on it too much. Body fat is what matters.'**
  String get reminderWeighInBody;

  /// No description provided for @reminderKindWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get reminderKindWorkout;

  /// No description provided for @reminderKindWater.
  ///
  /// In en, this message translates to:
  /// **'Drink water'**
  String get reminderKindWater;

  /// No description provided for @reminderKindMeal.
  ///
  /// In en, this message translates to:
  /// **'Log meals'**
  String get reminderKindMeal;

  /// No description provided for @reminderKindWeighIn.
  ///
  /// In en, this message translates to:
  /// **'Weigh-in'**
  String get reminderKindWeighIn;

  /// No description provided for @reminderKindWorkoutDesc.
  ///
  /// In en, this message translates to:
  /// **'A daily nudge to train'**
  String get reminderKindWorkoutDesc;

  /// No description provided for @reminderKindWaterDesc.
  ///
  /// In en, this message translates to:
  /// **'A reminder to hydrate'**
  String get reminderKindWaterDesc;

  /// No description provided for @reminderKindMealDesc.
  ///
  /// In en, this message translates to:
  /// **'A nudge to record your food'**
  String get reminderKindMealDesc;

  /// No description provided for @reminderKindWeighInDesc.
  ///
  /// In en, this message translates to:
  /// **'A morning reminder to weigh in'**
  String get reminderKindWeighInDesc;

  /// No description provided for @reminderDailyAt.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String reminderDailyAt(String time);

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderOff;

  /// No description provided for @reminderTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTimeLabel;

  /// No description provided for @reminderRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get reminderRepeatLabel;

  /// No description provided for @reminderContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Notification text'**
  String get reminderContentLabel;

  /// No description provided for @reminderContentDefault.
  ///
  /// In en, this message translates to:
  /// **'Default text'**
  String get reminderContentDefault;

  /// No description provided for @reminderContentCustom.
  ///
  /// In en, this message translates to:
  /// **'Customized'**
  String get reminderContentCustom;

  /// No description provided for @reminderContentTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get reminderContentTitleLabel;

  /// No description provided for @reminderContentBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get reminderContentBodyLabel;

  /// No description provided for @reminderAlertModeRing.
  ///
  /// In en, this message translates to:
  /// **'Ring'**
  String get reminderAlertModeRing;

  /// No description provided for @reminderAlertModeVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get reminderAlertModeVibrate;

  /// No description provided for @reminderSoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get reminderSoundLabel;

  /// No description provided for @reminderSoundDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get reminderSoundDefault;

  /// No description provided for @weekdayLettersMonSun.
  ///
  /// In en, this message translates to:
  /// **'M,T,W,T,F,S,S'**
  String get weekdayLettersMonSun;

  /// No description provided for @notificationPermissionRow.
  ///
  /// In en, this message translates to:
  /// **'Notification permission'**
  String get notificationPermissionRow;

  /// No description provided for @notificationPermissionOn.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get notificationPermissionOn;

  /// No description provided for @notificationPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications so reminders are delivered.'**
  String get notificationPermissionHint;

  /// No description provided for @reminderRestrictionsSummary.
  ///
  /// In en, this message translates to:
  /// **'Some reminders may be restricted by your phone — tap to review'**
  String get reminderRestrictionsSummary;

  /// No description provided for @reminderRestrictionsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder permissions'**
  String get reminderRestrictionsSheetTitle;

  /// No description provided for @reminderOemHintTitle.
  ///
  /// In en, this message translates to:
  /// **'Your phone may restrict reminders'**
  String get reminderOemHintTitle;

  /// No description provided for @reminderOemHintBody.
  ///
  /// In en, this message translates to:
  /// **'Some phone brands restrict background apps, which can silence or block reminders from ringing, vibrating, or firing at all. It helps to disable battery optimization for this app and allow \"auto-start\" / background running in system settings.'**
  String get reminderOemHintBody;

  /// No description provided for @reminderOemHintBatteryButton.
  ///
  /// In en, this message translates to:
  /// **'Disable battery optimization'**
  String get reminderOemHintBatteryButton;

  /// No description provided for @reminderOemHintAutostartButton.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get reminderOemHintAutostartButton;

  /// No description provided for @reminderMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders were blocked'**
  String get reminderMissedTitle;

  /// No description provided for @reminderMissedDetail.
  ///
  /// In en, this message translates to:
  /// **'The reminder at {times} did not go off on time: the system stopped the app from starting while it was not running. Turn this app on in Settings → Apps → Auto-start, and allow background activity in app details → battery usage.'**
  String reminderMissedDetail(String times);

  /// No description provided for @reminderMissedSnack.
  ///
  /// In en, this message translates to:
  /// **'Some reminders were blocked by the system and did not go off on time'**
  String get reminderMissedSnack;

  /// No description provided for @reminderBackgroundGuideSnack.
  ///
  /// In en, this message translates to:
  /// **'Reminder on. Also turn this app on in Settings → Apps → Auto-start so it goes off on time'**
  String get reminderBackgroundGuideSnack;

  /// No description provided for @stepsBackgroundHintTitle.
  ///
  /// In en, this message translates to:
  /// **'The system may stop background step counting'**
  String get stepsBackgroundHintTitle;

  /// No description provided for @stepsBackgroundHintBody.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop counting steps once the app is closed. Turn this app on in Settings → Apps → Auto-start, and allow background activity in app details → battery usage.'**
  String get stepsBackgroundHintBody;

  /// No description provided for @stepsOemHintBody.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop counting after the app closes; disabling battery optimization keeps it going.'**
  String get stepsOemHintBody;

  /// No description provided for @customDuration.
  ///
  /// In en, this message translates to:
  /// **'Custom (0:30–10:00)'**
  String get customDuration;

  /// No description provided for @notifChannelName.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get notifChannelName;

  /// No description provided for @notifChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Between-set rest alerts'**
  String get notifChannelDesc;

  /// No description provided for @restDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest over'**
  String get restDoneTitle;

  /// No description provided for @restDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Start next set'**
  String get restDoneBody;

  /// No description provided for @restTimerReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get restTimerReady;

  /// No description provided for @restTimerRunning.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get restTimerRunning;

  /// No description provided for @restTimerPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get restTimerPaused;

  /// No description provided for @restTimerFinished.
  ///
  /// In en, this message translates to:
  /// **'Rest complete'**
  String get restTimerFinished;

  /// No description provided for @restTimerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get restTimerPause;

  /// No description provided for @restTimerResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get restTimerResume;

  /// No description provided for @restTimerDismiss.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get restTimerDismiss;

  /// No description provided for @restTimerPresetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose rest duration'**
  String get restTimerPresetTitle;

  /// No description provided for @restTimerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{value} min'**
  String restTimerMinutes(String value);

  /// No description provided for @restTimerMinus15.
  ///
  /// In en, this message translates to:
  /// **'−15 sec'**
  String get restTimerMinus15;

  /// No description provided for @restTimerPlus15.
  ///
  /// In en, this message translates to:
  /// **'+15 sec'**
  String get restTimerPlus15;

  /// No description provided for @copiedClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedClipboard;

  /// No description provided for @calcHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get calcHistory;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No history'**
  String get noHistory;

  /// No description provided for @calcError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get calcError;

  /// No description provided for @bmrSection.
  ///
  /// In en, this message translates to:
  /// **'1. BMR'**
  String get bmrSection;

  /// No description provided for @tdeeSection.
  ///
  /// In en, this message translates to:
  /// **'2. TDEE'**
  String get tdeeSection;

  /// No description provided for @targetIntakeSection.
  ///
  /// In en, this message translates to:
  /// **'3. Target intake'**
  String get targetIntakeSection;

  /// No description provided for @macrosSection.
  ///
  /// In en, this message translates to:
  /// **'4. Macros'**
  String get macrosSection;

  /// No description provided for @notesSection.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesSection;

  /// No description provided for @actualDeficitFormula.
  ///
  /// In en, this message translates to:
  /// **'Actual deficit = plan {planned} + remaining calories'**
  String actualDeficitFormula(String planned);

  /// No description provided for @actualDeficitForDay.
  ///
  /// In en, this message translates to:
  /// **'{day} actual deficit {kcal} kcal'**
  String actualDeficitForDay(String day, String kcal);

  /// No description provided for @remainingCaloriesLine.
  ///
  /// In en, this message translates to:
  /// **'Remaining {kcal} kcal'**
  String remainingCaloriesLine(String kcal);

  /// No description provided for @calendarRemainingHint.
  ///
  /// In en, this message translates to:
  /// **'Select a day with meal logs to see remaining calories'**
  String get calendarRemainingHint;

  /// No description provided for @legendColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get legendColors;

  /// No description provided for @legendPastOk.
  ///
  /// In en, this message translates to:
  /// **'Past · met'**
  String get legendPastOk;

  /// No description provided for @legendPastBad.
  ///
  /// In en, this message translates to:
  /// **'Past · missed'**
  String get legendPastBad;

  /// No description provided for @legendTodayOngoing.
  ///
  /// In en, this message translates to:
  /// **'Today · in progress'**
  String get legendTodayOngoing;

  /// No description provided for @legendStandardChange.
  ///
  /// In en, this message translates to:
  /// **'Standard change'**
  String get legendStandardChange;

  /// No description provided for @legendNewStandardLine.
  ///
  /// In en, this message translates to:
  /// **'Vertical line = new standard effective'**
  String get legendNewStandardLine;

  /// No description provided for @legendBeforeNeutral.
  ///
  /// In en, this message translates to:
  /// **'Before: neutral numbers'**
  String get legendBeforeNeutral;

  /// No description provided for @legendAfterGreenRed.
  ///
  /// In en, this message translates to:
  /// **'After: past green/red'**
  String get legendAfterGreenRed;

  /// No description provided for @legendCutRound.
  ///
  /// In en, this message translates to:
  /// **'Cut round'**
  String get legendCutRound;

  /// No description provided for @legendCutRoundStartLine.
  ///
  /// In en, this message translates to:
  /// **'Line = cut round starts'**
  String get legendCutRoundStartLine;

  /// No description provided for @legendCutRoundGreenRed.
  ///
  /// In en, this message translates to:
  /// **'In round: past green/red, kept across standard changes'**
  String get legendCutRoundGreenRed;

  /// No description provided for @legendGoalPeriod.
  ///
  /// In en, this message translates to:
  /// **'Goal periods'**
  String get legendGoalPeriod;

  /// No description provided for @legendPeriodStart.
  ///
  /// In en, this message translates to:
  /// **'Period starts'**
  String get legendPeriodStart;

  /// No description provided for @legendPeriodEnd.
  ///
  /// In en, this message translates to:
  /// **'Period ends'**
  String get legendPeriodEnd;

  /// No description provided for @legendStrategyChange.
  ///
  /// In en, this message translates to:
  /// **'Strategy change'**
  String get legendStrategyChange;

  /// No description provided for @legendStrategyChangeFlag.
  ///
  /// In en, this message translates to:
  /// **'Corner flag = new strategy version starts'**
  String get legendStrategyChangeFlag;

  /// No description provided for @cheatMealLabel.
  ///
  /// In en, this message translates to:
  /// **'Cheat day'**
  String get cheatMealLabel;

  /// No description provided for @restDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get restDayLabel;

  /// No description provided for @clearMarkerLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear marker'**
  String get clearMarkerLabel;

  /// No description provided for @cheatMealShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Cheat'**
  String get cheatMealShortLabel;

  /// No description provided for @restDayShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get restDayShortLabel;

  /// No description provided for @carbLoadLabel.
  ///
  /// In en, this message translates to:
  /// **'Carb-load day'**
  String get carbLoadLabel;

  /// No description provided for @carbLoadShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get carbLoadShortLabel;

  /// No description provided for @carbLoadCarbPerKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get carbLoadCarbPerKgLabel;

  /// No description provided for @carbLoadSummary.
  ///
  /// In en, this message translates to:
  /// **'Carbs {perKg} g/kg'**
  String carbLoadSummary(String perKg);

  /// No description provided for @carbLoadHint.
  ///
  /// In en, this message translates to:
  /// **'High-day protein and fat, carbs raised up to 7 g/kg'**
  String get carbLoadHint;

  /// No description provided for @carbLoadLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Marked as carb-load day — clear it first'**
  String get carbLoadLockedHint;

  /// No description provided for @dayMarkerSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Set day marker'**
  String get dayMarkerSettingsTitle;

  /// No description provided for @pauseCarbCycleLabel.
  ///
  /// In en, this message translates to:
  /// **'Delay carb cycle by one day'**
  String get pauseCarbCycleLabel;

  /// No description provided for @pauseCarbCycleSummary.
  ///
  /// In en, this message translates to:
  /// **'Cycle delayed one day'**
  String get pauseCarbCycleSummary;

  /// No description provided for @keepCarbCycleSummary.
  ///
  /// In en, this message translates to:
  /// **'Cycle unchanged'**
  String get keepCarbCycleSummary;

  /// No description provided for @pauseCarbCycleHint.
  ///
  /// In en, this message translates to:
  /// **'Move later cycle days back one day'**
  String get pauseCarbCycleHint;

  /// No description provided for @backfilledRestDayHint.
  ///
  /// In en, this message translates to:
  /// **'Marking a past day will not change later carb-cycle days.'**
  String get backfilledRestDayHint;

  /// No description provided for @noCarbCycleForDayHint.
  ///
  /// In en, this message translates to:
  /// **'No carb cycle applies on this day.'**
  String get noCarbCycleForDayHint;

  /// No description provided for @deductPetKcalLabel.
  ///
  /// In en, this message translates to:
  /// **'Deduct from food'**
  String get deductPetKcalLabel;

  /// No description provided for @deductionSummary.
  ///
  /// In en, this message translates to:
  /// **'Deduct {amount} kcal'**
  String deductionSummary(String amount);

  /// No description provided for @noDeductionSummary.
  ///
  /// In en, this message translates to:
  /// **'No food deduction'**
  String get noDeductionSummary;

  /// No description provided for @deductionAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Deduction'**
  String get deductionAmountLabel;

  /// No description provided for @positiveKcalRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number greater than 0'**
  String get positiveKcalRequired;

  /// No description provided for @waterTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap cup +250 · tap lid −250'**
  String get waterTapHint;

  /// No description provided for @noWorkoutPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'No workout plan yet'**
  String get noWorkoutPlanTitle;

  /// No description provided for @noWorkoutPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Add an exercise now, or create a plan under Records → Train.'**
  String get noWorkoutPlanBody;

  /// No description provided for @replaceTodayWorkout.
  ///
  /// In en, this message translates to:
  /// **'Replace today\'s workout'**
  String get replaceTodayWorkout;

  /// No description provided for @replaceTodayWorkoutBody.
  ///
  /// In en, this message translates to:
  /// **'Today already has a workout; replace with this plan?'**
  String get replaceTodayWorkoutBody;

  /// No description provided for @noWorkoutTodo.
  ///
  /// In en, this message translates to:
  /// **'No workout for today'**
  String get noWorkoutTodo;

  /// No description provided for @noWorkoutThatDay.
  ///
  /// In en, this message translates to:
  /// **'No workout logged that day'**
  String get noWorkoutThatDay;

  /// No description provided for @addTodayWorkout.
  ///
  /// In en, this message translates to:
  /// **'Add today\'s workout'**
  String get addTodayWorkout;

  /// No description provided for @quickAddExercise.
  ///
  /// In en, this message translates to:
  /// **'Quick-add exercise'**
  String get quickAddExercise;

  /// No description provided for @quickAddPlan.
  ///
  /// In en, this message translates to:
  /// **'Quick-add plan'**
  String get quickAddPlan;

  /// No description provided for @sectionThatDay.
  ///
  /// In en, this message translates to:
  /// **'That day'**
  String get sectionThatDay;

  /// No description provided for @foodsSeedLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load food library'**
  String get foodsSeedLoadFailed;

  /// No description provided for @enterAnyway.
  ///
  /// In en, this message translates to:
  /// **'Enter anyway'**
  String get enterAnyway;

  /// No description provided for @toolboxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Body fat · metrics · food convert · rest timer'**
  String get toolboxSubtitle;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get themeDay;

  /// No description provided for @themeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get themeNight;

  /// No description provided for @themeForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get themeForest;

  /// No description provided for @themeMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get themeMidnight;

  /// No description provided for @themeSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get themeSunrise;

  /// No description provided for @clearDataBody.
  ///
  /// In en, this message translates to:
  /// **'Clears all meals, weight, workouts, steps, notes, favorites, custom foods, and profile. Theme, language, and reminder settings are kept. Continue?'**
  String get clearDataBody;

  /// No description provided for @noInstallPackage.
  ///
  /// In en, this message translates to:
  /// **'No install package for the new version'**
  String get noInstallPackage;

  /// No description provided for @copyYesterdayConfirm.
  ///
  /// In en, this message translates to:
  /// **'Append yesterday\'s foods that are not already in this meal?'**
  String get copyYesterdayConfirm;

  /// No description provided for @activitySedentary.
  ///
  /// In en, this message translates to:
  /// **'Sedentary'**
  String get activitySedentary;

  /// No description provided for @activityLight.
  ///
  /// In en, this message translates to:
  /// **'Lightly active'**
  String get activityLight;

  /// No description provided for @activityModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderately active'**
  String get activityModerate;

  /// No description provided for @activityHigh.
  ///
  /// In en, this message translates to:
  /// **'Very active'**
  String get activityHigh;

  /// No description provided for @activityAthlete.
  ///
  /// In en, this message translates to:
  /// **'Athlete'**
  String get activityAthlete;

  /// No description provided for @goalCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get goalCut;

  /// No description provided for @goalMaintain.
  ///
  /// In en, this message translates to:
  /// **'Maintain'**
  String get goalMaintain;

  /// No description provided for @goalBulk.
  ///
  /// In en, this message translates to:
  /// **'Bulk'**
  String get goalBulk;

  /// No description provided for @mealBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get mealSnack;

  /// No description provided for @bmiUnderweight.
  ///
  /// In en, this message translates to:
  /// **'Underweight'**
  String get bmiUnderweight;

  /// No description provided for @bmiNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get bmiNormal;

  /// No description provided for @bmiOverweight.
  ///
  /// In en, this message translates to:
  /// **'Overweight'**
  String get bmiOverweight;

  /// No description provided for @bmiObese.
  ///
  /// In en, this message translates to:
  /// **'Obese'**
  String get bmiObese;

  /// No description provided for @ffmiAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get ffmiAverage;

  /// No description provided for @ffmiTrained.
  ///
  /// In en, this message translates to:
  /// **'Trained'**
  String get ffmiTrained;

  /// No description provided for @ffmiAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get ffmiAdvanced;

  /// No description provided for @ffmiElite.
  ///
  /// In en, this message translates to:
  /// **'Near elite (not a hard cut-off)'**
  String get ffmiElite;

  /// No description provided for @bmrFormulaMale.
  ///
  /// In en, this message translates to:
  /// **'Male: 10×weight + 6.25×height − 5×age + 5'**
  String get bmrFormulaMale;

  /// No description provided for @bmrFormulaFemale.
  ///
  /// In en, this message translates to:
  /// **'Female: 10×weight + 6.25×height − 5×age − 161'**
  String get bmrFormulaFemale;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load: {error}'**
  String loadFailed(String error);

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String saveFailed(String error);

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed: {error}'**
  String deleteFailed(String error);

  /// No description provided for @addFailed.
  ///
  /// In en, this message translates to:
  /// **'Add failed: {error}'**
  String addFailed(String error);

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation failed: {error}'**
  String operationFailed(String error);

  /// No description provided for @clearFailed.
  ///
  /// In en, this message translates to:
  /// **'Clear failed: {error}'**
  String clearFailed(String error);

  /// No description provided for @checkUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed: {error}'**
  String checkUpdateFailed(String error);

  /// No description provided for @cannotOpenApk.
  ///
  /// In en, this message translates to:
  /// **'Cannot open package: {message}'**
  String cannotOpenApk(String message);

  /// No description provided for @workoutLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Workout load failed: {error}'**
  String workoutLoadFailed(String error);

  /// No description provided for @loadFoodsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load foods: {error}'**
  String loadFoodsFailed(String error);

  /// No description provided for @applyPresetFailed.
  ///
  /// In en, this message translates to:
  /// **'Apply failed: {error}'**
  String applyPresetFailed(String error);

  /// No description provided for @aboutNWeeks.
  ///
  /// In en, this message translates to:
  /// **'· ~{weeks} wk'**
  String aboutNWeeks(int weeks);

  /// No description provided for @macroOverG.
  ///
  /// In en, this message translates to:
  /// **'Over {g} g'**
  String macroOverG(String g);

  /// No description provided for @macroRemainG.
  ///
  /// In en, this message translates to:
  /// **'{g} g left'**
  String macroRemainG(String g);

  /// No description provided for @kcalOver.
  ///
  /// In en, this message translates to:
  /// **'Over {n}'**
  String kcalOver(String n);

  /// No description provided for @kcalRemain.
  ///
  /// In en, this message translates to:
  /// **'{n} left'**
  String kcalRemain(String n);

  /// No description provided for @plateauHint.
  ///
  /// In en, this message translates to:
  /// **'Weight barely changed in {days} days. Trim calories slightly, or add activity first.'**
  String plateauHint(int days);

  /// No description provided for @cut100Applied.
  ///
  /// In en, this message translates to:
  /// **'Cut 100 kcal; daily intake {kcal}'**
  String cut100Applied(String kcal);

  /// No description provided for @sectionCalories.
  ///
  /// In en, this message translates to:
  /// **'{prefix} calories'**
  String sectionCalories(String prefix);

  /// No description provided for @sectionLogs.
  ///
  /// In en, this message translates to:
  /// **'{prefix} logs'**
  String sectionLogs(String prefix);

  /// No description provided for @sectionWorkout.
  ///
  /// In en, this message translates to:
  /// **'{prefix} workout'**
  String sectionWorkout(String prefix);

  /// No description provided for @deficitIntakeLine.
  ///
  /// In en, this message translates to:
  /// **'Deficit {deficit} kcal · intake {intake} kcal'**
  String deficitIntakeLine(String deficit, String intake);

  /// No description provided for @alcoholExtraKcal.
  ///
  /// In en, this message translates to:
  /// **'Alcohol ≈ {kcal} kcal extra'**
  String alcoholExtraKcal(String kcal);

  /// No description provided for @skippedItems.
  ///
  /// In en, this message translates to:
  /// **', skipped {n}'**
  String skippedItems(int n);

  /// No description provided for @copiedItems.
  ///
  /// In en, this message translates to:
  /// **'Appended {n}{skip}'**
  String copiedItems(int n, String skip);

  /// No description provided for @skippedMissingFoods.
  ///
  /// In en, this message translates to:
  /// **', skipped {n} missing foods'**
  String skippedMissingFoods(int n);

  /// No description provided for @appliedPresetItems.
  ///
  /// In en, this message translates to:
  /// **'Applied {n}{skip}'**
  String appliedPresetItems(int n, String skip);

  /// No description provided for @loggedInto.
  ///
  /// In en, this message translates to:
  /// **'Logged to {day}'**
  String loggedInto(String day);

  /// No description provided for @logMealTitle.
  ///
  /// In en, this message translates to:
  /// **'Log meal · {day}'**
  String logMealTitle(String day);

  /// No description provided for @confirmDeleteWeight.
  ///
  /// In en, this message translates to:
  /// **'Delete weight log for {date}?'**
  String confirmDeleteWeight(String date);

  /// No description provided for @bodyFatPctLine.
  ///
  /// In en, this message translates to:
  /// **'Body fat {pct}%'**
  String bodyFatPctLine(String pct);

  /// No description provided for @weightLoggedSnack.
  ///
  /// In en, this message translates to:
  /// **'Weight saved; daily intake {kcal} kcal'**
  String weightLoggedSnack(String kcal);

  /// No description provided for @confirmDeletePlan.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String confirmDeletePlan(String name);

  /// No description provided for @nSets.
  ///
  /// In en, this message translates to:
  /// **'{n} sets'**
  String nSets(int n);

  /// No description provided for @setLine.
  ///
  /// In en, this message translates to:
  /// **'{name} · set {index}'**
  String setLine(String name, int index);

  /// No description provided for @nReps.
  ///
  /// In en, this message translates to:
  /// **'{n} reps'**
  String nReps(int n);

  /// No description provided for @nSeconds.
  ///
  /// In en, this message translates to:
  /// **'{n} sec'**
  String nSeconds(int n);

  /// No description provided for @nKinds.
  ///
  /// In en, this message translates to:
  /// **'{n} items'**
  String nKinds(int n);

  /// No description provided for @editSetsHint.
  ///
  /// In en, this message translates to:
  /// **'Target {sets} sets · edit sets and {valueLabel}'**
  String editSetsHint(int sets, String valueLabel);

  /// No description provided for @confirmDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note for {title}?'**
  String confirmDeleteNote(String title);

  /// No description provided for @deleteWorkoutItem.
  ///
  /// In en, this message translates to:
  /// **'Delete exercise'**
  String get deleteWorkoutItem;

  /// No description provided for @confirmDeleteWorkoutItem.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from today\'s workout?'**
  String confirmDeleteWorkoutItem(String name);

  /// No description provided for @savedAt.
  ///
  /// In en, this message translates to:
  /// **'Saved · {time}'**
  String savedAt(String time);

  /// No description provided for @charsUpdated.
  ///
  /// In en, this message translates to:
  /// **'{chars} chars · updated {time}'**
  String charsUpdated(int chars, String time);

  /// No description provided for @waterDefaultHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for default {ml} ml'**
  String waterDefaultHint(int ml);

  /// No description provided for @checkingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates'**
  String get checkingUpdate;

  /// No description provided for @alreadyLatest.
  ///
  /// In en, this message translates to:
  /// **'Already up to date ({version})'**
  String alreadyLatest(String version);

  /// No description provided for @newVersionAsk.
  ///
  /// In en, this message translates to:
  /// **'New version {version}. Download and install?'**
  String newVersionAsk(String version);

  /// No description provided for @newVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'New version {version}'**
  String newVersionTitle(String version);

  /// No description provided for @deficitLine.
  ///
  /// In en, this message translates to:
  /// **'Deficit {kcal} kcal'**
  String deficitLine(String kcal);

  /// No description provided for @weeklyLossLine.
  ///
  /// In en, this message translates to:
  /// **'· {kg} kg/week'**
  String weeklyLossLine(String kg);

  /// No description provided for @plateauAdjLine.
  ///
  /// In en, this message translates to:
  /// **'Plateau −{kcal} kcal'**
  String plateauAdjLine(String kcal);

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{sex} · {age} yr · {height} cm · {weight} kg · {goal}'**
  String profileSubtitle(
    String sex,
    int age,
    String height,
    String weight,
    String goal,
  );

  /// No description provided for @bfWrittenSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved {pct}% body fat to today\'s weight log'**
  String bfWrittenSnack(String pct);

  /// No description provided for @whtrAboveRef.
  ///
  /// In en, this message translates to:
  /// **'Above reference {ref}'**
  String whtrAboveRef(String ref);

  /// No description provided for @whtrRef.
  ///
  /// In en, this message translates to:
  /// **'Reference {ref}'**
  String whtrRef(String ref);

  /// No description provided for @alcoholWithKcal.
  ///
  /// In en, this message translates to:
  /// **'Alcohol {g} g (~{kcal} kcal)'**
  String alcoholWithKcal(String g, String kcal);

  /// No description provided for @macroRule.
  ///
  /// In en, this message translates to:
  /// **'Protein {p} g/kg · fat 0.8 g/kg · rest carbs'**
  String macroRule(String p);

  /// No description provided for @includesPlateauAdj.
  ///
  /// In en, this message translates to:
  /// **'Includes plateau −{kcal} kcal'**
  String includesPlateauAdj(String kcal);

  /// No description provided for @maintainLine.
  ///
  /// In en, this message translates to:
  /// **'Maintain: ≈ TDEE = {kcal} kcal'**
  String maintainLine(String kcal);

  /// No description provided for @bulkLine.
  ///
  /// In en, this message translates to:
  /// **'Bulk: TDEE × 1.1 = {kcal} kcal'**
  String bulkLine(String kcal);

  /// No description provided for @needLose.
  ///
  /// In en, this message translates to:
  /// **'(lose {kg})'**
  String needLose(String kg);

  /// No description provided for @dailyDeficitLine.
  ///
  /// In en, this message translates to:
  /// **'Daily deficit {kcal} kcal'**
  String dailyDeficitLine(String kcal);

  /// No description provided for @narrowed.
  ///
  /// In en, this message translates to:
  /// **'(narrowed)'**
  String get narrowed;

  /// No description provided for @shouldEat.
  ///
  /// In en, this message translates to:
  /// **'Eat {kcal} kcal'**
  String shouldEat(String kcal);

  /// No description provided for @tempEstimate80.
  ///
  /// In en, this message translates to:
  /// **'Temp estimate: TDEE × 80% = {kcal} kcal'**
  String tempEstimate80(String kcal);

  /// No description provided for @cutDefaultsToTdeeLine.
  ///
  /// In en, this message translates to:
  /// **'No fat-loss strategy set — eating at TDEE: {kcal} kcal'**
  String cutDefaultsToTdeeLine(String kcal);

  /// No description provided for @kcalPerKgFatFact.
  ///
  /// In en, this message translates to:
  /// **'{kcalPerKg} kcal ≈ 1 kg of fat.'**
  String kcalPerKgFatFact(String kcalPerKg);

  /// No description provided for @workoutProgressHint.
  ///
  /// In en, this message translates to:
  /// **'Progress {done}/{total} · tap to edit · swipe to delete'**
  String workoutProgressHint(int done, int total);

  /// No description provided for @setsProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} sets · target {reps} {unit}'**
  String setsProgress(int done, int total, String reps, String unit);

  /// No description provided for @noteWeeklyLossTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Over 1 kg/week is not recommended (0.3–0.8 preferred). Adjusted to {rate} kg/week.'**
  String noteWeeklyLossTooHigh(String rate);

  /// No description provided for @noteWeeklyLossTooLow.
  ///
  /// In en, this message translates to:
  /// **'Weekly loss raised to at least {rate} kg/week.'**
  String noteWeeklyLossTooLow(String rate);

  /// No description provided for @noteDeficitCap.
  ///
  /// In en, this message translates to:
  /// **'Capped at {max} kcal/day deficit. About {weekly} kg/week; ~{weeks} weeks.'**
  String noteDeficitCap(String max, String weekly, int weeks);

  /// No description provided for @noteEstimateWeeks.
  ///
  /// In en, this message translates to:
  /// **'~{kcalPerKg} kcal ≈ 1 kg fat, {weekly} kg/week. About {weeks} weeks.'**
  String noteEstimateWeeks(String kcalPerKg, String weekly, int weeks);

  /// No description provided for @noteEstimateWeeksShort.
  ///
  /// In en, this message translates to:
  /// **'About {weeks} weeks to finish.'**
  String noteEstimateWeeksShort(int weeks);

  /// No description provided for @notePlateauAdj.
  ///
  /// In en, this message translates to:
  /// **'Plateau adjustment applied: −{adj} kcal/day.'**
  String notePlateauAdj(String adj);

  /// No description provided for @estimatedWeeksAtRate.
  ///
  /// In en, this message translates to:
  /// **'~{weeks} weeks at {rate} kg/week'**
  String estimatedWeeksAtRate(int weeks, String rate);

  /// No description provided for @untitledWorkoutGroup.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get untitledWorkoutGroup;

  /// No description provided for @removeDayWorkout.
  ///
  /// In en, this message translates to:
  /// **'Remove this plan'**
  String get removeDayWorkout;

  /// No description provided for @confirmRemoveDayWorkout.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" and all its exercises from today\'s workout?'**
  String confirmRemoveDayWorkout(String name);

  /// No description provided for @themeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance colors'**
  String get themeSubtitle;

  /// No description provided for @themeGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get themeGraphite;

  /// No description provided for @expandSection.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expandSection;

  /// No description provided for @collapseSection.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapseSection;

  /// No description provided for @noWorkoutShort.
  ///
  /// In en, this message translates to:
  /// **'None planned'**
  String get noWorkoutShort;

  /// No description provided for @remainingWord.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remainingWord;

  /// No description provided for @overWord.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get overWord;

  /// No description provided for @eatenWord.
  ///
  /// In en, this message translates to:
  /// **'eaten'**
  String get eatenWord;

  /// No description provided for @eatenOfTarget.
  ///
  /// In en, this message translates to:
  /// **'Eaten {eaten} / target {target}'**
  String eatenOfTarget(String eaten, String target);

  /// No description provided for @waterAddMl.
  ///
  /// In en, this message translates to:
  /// **'Add {ml} ml water'**
  String waterAddMl(int ml);

  /// No description provided for @waterUndoMl.
  ///
  /// In en, this message translates to:
  /// **'Undo {ml} ml water'**
  String waterUndoMl(int ml);

  /// No description provided for @waterCupPortion.
  ///
  /// In en, this message translates to:
  /// **'A cup'**
  String get waterCupPortion;

  /// No description provided for @waterBottlePortion.
  ///
  /// In en, this message translates to:
  /// **'A bottle'**
  String get waterBottlePortion;

  /// No description provided for @mealsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {kcal} kcal'**
  String mealsSummary(int count, String kcal);

  /// No description provided for @legacyTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Legacy estimate: this day predates per-day target records, so the target shown is derived from the current profile.'**
  String get legacyTargetHint;

  /// No description provided for @dietCompleteToggle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s food log is complete'**
  String get dietCompleteToggle;

  /// No description provided for @weeklyAvgLine.
  ///
  /// In en, this message translates to:
  /// **'Cycle avg {kcal} kcal'**
  String weeklyAvgLine(String kcal);

  /// No description provided for @nutritionTargets.
  ///
  /// In en, this message translates to:
  /// **'Nutrition targets'**
  String get nutritionTargets;

  /// No description provided for @nutritionComingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'\"{goal}\" strategy is in the works'**
  String nutritionComingSoonTitle(String goal);

  /// No description provided for @nutritionComingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'The nutrition strategy for this goal is still being designed — stay tuned. Your profile\'s base target is used in the meantime.'**
  String get nutritionComingSoonBody;

  /// No description provided for @dietStrategy.
  ///
  /// In en, this message translates to:
  /// **'Fat-loss strategy'**
  String get dietStrategy;

  /// No description provided for @noStrategyShort.
  ///
  /// In en, this message translates to:
  /// **'No strategy'**
  String get noStrategyShort;

  /// No description provided for @noStrategyForGoal.
  ///
  /// In en, this message translates to:
  /// **'No {goal} strategy'**
  String noStrategyForGoal(String goal);

  /// No description provided for @strategySelectedShort.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get strategySelectedShort;

  /// No description provided for @noStrategyYet.
  ///
  /// In en, this message translates to:
  /// **'No strategy selected. Your profile target is used as-is until you choose one.'**
  String get noStrategyYet;

  /// No description provided for @strategyOnlyForCut.
  ///
  /// In en, this message translates to:
  /// **'Strategies apply to the cut goal only. Maintain / bulk keep the profile target.'**
  String get strategyOnlyForCut;

  /// No description provided for @chooseStrategy.
  ///
  /// In en, this message translates to:
  /// **'Choose strategy'**
  String get chooseStrategy;

  /// No description provided for @canChooseDietStrategy.
  ///
  /// In en, this message translates to:
  /// **'Fat-loss strategy available'**
  String get canChooseDietStrategy;

  /// No description provided for @changeStrategy.
  ///
  /// In en, this message translates to:
  /// **'Change strategy'**
  String get changeStrategy;

  /// No description provided for @adjustSchedule.
  ///
  /// In en, this message translates to:
  /// **'Adjust schedule'**
  String get adjustSchedule;

  /// No description provided for @stopStrategy.
  ///
  /// In en, this message translates to:
  /// **'Stop strategy'**
  String get stopStrategy;

  /// No description provided for @stopStrategyBody.
  ///
  /// In en, this message translates to:
  /// **'From today the profile target applies again. Past days keep the targets that were in effect.'**
  String get stopStrategyBody;

  /// No description provided for @strategyStopped.
  ///
  /// In en, this message translates to:
  /// **'Strategy stopped'**
  String get strategyStopped;

  /// No description provided for @strategyApplied.
  ///
  /// In en, this message translates to:
  /// **'Strategy saved'**
  String get strategyApplied;

  /// No description provided for @planStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String planStartsOn(String date);

  /// No description provided for @switchGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to {goal}'**
  String switchGoalTitle(String goal);

  /// No description provided for @switchGoalAction.
  ///
  /// In en, this message translates to:
  /// **'Switch to {goal}'**
  String switchGoalAction(String goal);

  /// No description provided for @switchedGoal.
  ///
  /// In en, this message translates to:
  /// **'Switched to {goal}'**
  String switchedGoal(String goal);

  /// No description provided for @switchGoalLeaveCut.
  ///
  /// In en, this message translates to:
  /// **'This cut round is settled and closed; Kaka keeps growing from here next time.'**
  String get switchGoalLeaveCut;

  /// No description provided for @switchGoalStopStrategy.
  ///
  /// In en, this message translates to:
  /// **'The fat-loss strategy stops.'**
  String get switchGoalStopStrategy;

  /// No description provided for @switchGoalToCut.
  ///
  /// In en, this message translates to:
  /// **'A new cut round starts; next, pick a fat-loss strategy.'**
  String get switchGoalToCut;

  /// No description provided for @switchGoalToMaintain.
  ///
  /// In en, this message translates to:
  /// **'Maintenance is set to {kcal} kcal from your current weight.'**
  String switchGoalToMaintain(int kcal);

  /// No description provided for @switchGoalToBulk.
  ///
  /// In en, this message translates to:
  /// **'Daily target {kcal} kcal.'**
  String switchGoalToBulk(int kcal);

  /// No description provided for @switchGoalToCutApply.
  ///
  /// In en, this message translates to:
  /// **'A new cut round starts on {strategy}.'**
  String switchGoalToCutApply(String strategy);

  /// No description provided for @maintainStrategyTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance strategy'**
  String get maintainStrategyTitle;

  /// No description provided for @switchGoalFrom.
  ///
  /// In en, this message translates to:
  /// **'From {date}:'**
  String switchGoalFrom(String date);

  /// No description provided for @goalSwitchScheduled.
  ///
  /// In en, this message translates to:
  /// **'Booked: switching to {goal} from {date}'**
  String goalSwitchScheduled(String date, String goal);

  /// No description provided for @maintainCancelScheduledBody.
  ///
  /// In en, this message translates to:
  /// **'You won\'t switch to maintain on {date}; the current goal and strategy carry on.'**
  String maintainCancelScheduledBody(String date);

  /// No description provided for @maintainCancelScheduledAdjustBody.
  ///
  /// In en, this message translates to:
  /// **'The maintenance target won’t change on {date}; the current one stays in force.'**
  String maintainCancelScheduledAdjustBody(String date);

  /// No description provided for @maintainRatesSummary.
  ///
  /// In en, this message translates to:
  /// **'±{pct}% · {kcal} kcal'**
  String maintainRatesSummary(int pct, int kcal);

  /// No description provided for @legendMaintainDays.
  ///
  /// In en, this message translates to:
  /// **'Maintenance days'**
  String get legendMaintainDays;

  /// No description provided for @maintainStrategyName.
  ///
  /// In en, this message translates to:
  /// **'Balanced maintenance'**
  String get maintainStrategyName;

  /// No description provided for @maintainStrategyDescription.
  ///
  /// In en, this message translates to:
  /// **'Eat at maintenance, about the same every day; within ±10% of it counts as on target. The target is set from your weight when you switch to maintain; weigh-ins don\'t change it.'**
  String get maintainStrategyDescription;

  /// No description provided for @maintainKcalLabel.
  ///
  /// In en, this message translates to:
  /// **'Maintenance calories'**
  String get maintainKcalLabel;

  /// No description provided for @maintainBasisTitle.
  ///
  /// In en, this message translates to:
  /// **'Strategy basis'**
  String get maintainBasisTitle;

  /// No description provided for @maintainBandLabel.
  ///
  /// In en, this message translates to:
  /// **'On-target band'**
  String get maintainBandLabel;

  /// No description provided for @maintainBandValue.
  ///
  /// In en, this message translates to:
  /// **'{low}–{high} kcal · ±{pct}%'**
  String maintainBandValue(int low, int high, int pct);

  /// No description provided for @legendMaintainBand.
  ///
  /// In en, this message translates to:
  /// **'On target within ±{pct}% of maintenance'**
  String legendMaintainBand(int pct);

  /// No description provided for @legendBulkDays.
  ///
  /// In en, this message translates to:
  /// **'Bulk days'**
  String get legendBulkDays;

  /// No description provided for @legendBulkBand.
  ///
  /// In en, this message translates to:
  /// **'On target from the bulk calories up to +{pct}%'**
  String legendBulkBand(int pct);

  /// No description provided for @maintainBandShort.
  ///
  /// In en, this message translates to:
  /// **'band {low}–{high}'**
  String maintainBandShort(int low, int high);

  /// No description provided for @maintainTitleDay.
  ///
  /// In en, this message translates to:
  /// **'Balanced maintenance · day {n}'**
  String maintainTitleDay(int n);

  /// No description provided for @maintainFootnote.
  ///
  /// In en, this message translates to:
  /// **'On target {low}–{high} kcal · since {date}'**
  String maintainFootnote(int low, int high, String date);

  /// No description provided for @maintainWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get maintainWeightTitle;

  /// No description provided for @maintainWeightAvg7.
  ///
  /// In en, this message translates to:
  /// **'7-day average'**
  String get maintainWeightAvg7;

  /// No description provided for @maintainWeightVsStart.
  ///
  /// In en, this message translates to:
  /// **'Since maintenance began'**
  String get maintainWeightVsStart;

  /// No description provided for @maintainWeightHint.
  ///
  /// In en, this message translates to:
  /// **'Go by the 7-day average; within ±1 kg counts as stable. Coming off a diet, water and glycogen push weight up a little at first; it usually settles in 2–3 weeks.'**
  String get maintainWeightHint;

  /// No description provided for @maintainWeightTooFew.
  ///
  /// In en, this message translates to:
  /// **'Not enough weigh-ins for an average yet'**
  String get maintainWeightTooFew;

  /// No description provided for @strategyStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get strategyStatusActive;

  /// No description provided for @strategyStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get strategyStatusScheduled;

  /// No description provided for @strategyStatusPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get strategyStatusPreview;

  /// No description provided for @strategyCardTitle.
  ///
  /// In en, this message translates to:
  /// **'{kind} · v{version}'**
  String strategyCardTitle(String kind, int version);

  /// No description provided for @todayDayTypeCaption.
  ///
  /// In en, this message translates to:
  /// **'Today · {type}'**
  String todayDayTypeCaption(String type);

  /// No description provided for @firstDayCaption.
  ///
  /// In en, this message translates to:
  /// **'First day {date}'**
  String firstDayCaption(String date);

  /// No description provided for @dailyAverageCaption.
  ///
  /// In en, this message translates to:
  /// **'Daily avg'**
  String get dailyAverageCaption;

  /// No description provided for @everyDayCaption.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDayCaption;

  /// No description provided for @strategyAvgSinceLine.
  ///
  /// In en, this message translates to:
  /// **'Daily avg {kcal} kcal · since {date}'**
  String strategyAvgSinceLine(String kcal, String date);

  /// No description provided for @strategyManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get strategyManageTitle;

  /// No description provided for @strategyBasisCompare.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to} kcal'**
  String strategyBasisCompare(String from, String to);

  /// No description provided for @planActiveSince.
  ///
  /// In en, this message translates to:
  /// **'In effect since {date} · v{version}'**
  String planActiveSince(String date, int version);

  /// No description provided for @planBaselineLine.
  ///
  /// In en, this message translates to:
  /// **'Ref. weight {kg} kg · TDEE {tdee} · avg target {e0} kcal'**
  String planBaselineLine(String kg, String tdee, String e0);

  /// No description provided for @carbCyclePlanSummaryLine.
  ///
  /// In en, this message translates to:
  /// **'Ref. weight {kg} kg · {days}-day cycle · daily avg {e0} kcal'**
  String carbCyclePlanSummaryLine(String kg, String days, String e0);

  /// No description provided for @baseTargetLine.
  ///
  /// In en, this message translates to:
  /// **'Profile target {kcal} kcal'**
  String baseTargetLine(String kcal);

  /// No description provided for @strategyBasisBody.
  ///
  /// In en, this message translates to:
  /// **'TDEE is estimated with Mifflin–St Jeor × activity factor. Balanced and taper targets keep protein and fat per kg of reference weight fixed, with carbohydrate taking the remaining energy. Carb-cycle days use the selected per-kg macro rates. The taper reduces carbohydrate by 25 g (100 kcal) per stage, stopping before 130 g carbohydrate.'**
  String get strategyBasisBody;

  /// No description provided for @strategyDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Product defaults for generally healthy adults; not a clinical prescription and not medically validated. Consult a professional for medical conditions.'**
  String get strategyDisclaimer;

  /// No description provided for @strategyScopeNote.
  ///
  /// In en, this message translates to:
  /// **'Switching to maintain / bulk stops the strategy automatically. Fasting and ketogenic presets are not offered.'**
  String get strategyScopeNote;

  /// No description provided for @strategyPickerIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose one primary strategy. Protein and fat stay stable in all three; they differ in how carbohydrate and energy are arranged over time.'**
  String get strategyPickerIntro;

  /// No description provided for @configureStrategy.
  ///
  /// In en, this message translates to:
  /// **'Configure strategy'**
  String get configureStrategy;

  /// No description provided for @strategyGoalRates.
  ///
  /// In en, this message translates to:
  /// **'Targets and macros'**
  String get strategyGoalRates;

  /// No description provided for @strategyPlanDetails.
  ///
  /// In en, this message translates to:
  /// **'Plan details'**
  String get strategyPlanDetails;

  /// No description provided for @strategyCurrentProfile.
  ///
  /// In en, this message translates to:
  /// **'Current profile'**
  String get strategyCurrentProfile;

  /// No description provided for @strategySavedBasis.
  ///
  /// In en, this message translates to:
  /// **'This plan’s baseline'**
  String get strategySavedBasis;

  /// No description provided for @strategyProposedBasis.
  ///
  /// In en, this message translates to:
  /// **'Proposed target'**
  String get strategyProposedBasis;

  /// No description provided for @profileSaveStoppedStrategy.
  ///
  /// In en, this message translates to:
  /// **'Goal changed. The previous fat-loss strategy has stopped.'**
  String get profileSaveStoppedStrategy;

  /// No description provided for @profileTargetUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile calorie target updated: {oldKcal} → {newKcal} kcal'**
  String profileTargetUpdated(int oldKcal, int newKcal);

  /// No description provided for @strategyRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get strategyRulesTitle;

  /// No description provided for @defaultWord.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get defaultWord;

  /// No description provided for @currentWord.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get currentWord;

  /// No description provided for @strategyBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced deficit'**
  String get strategyBalanced;

  /// No description provided for @strategyCarbCycle.
  ///
  /// In en, this message translates to:
  /// **'Carb cycling'**
  String get strategyCarbCycle;

  /// No description provided for @strategyCarbTaper.
  ///
  /// In en, this message translates to:
  /// **'Carb taper'**
  String get strategyCarbTaper;

  /// No description provided for @strategyBalancedDesc.
  ///
  /// In en, this message translates to:
  /// **'Same energy and macros every day. Simple and easy to follow.'**
  String get strategyBalancedDesc;

  /// No description provided for @strategyCarbCycleDesc.
  ///
  /// In en, this message translates to:
  /// **'A 3-5 day cycle you assign day by day (exactly one high-carb day); low/high-carb day macros scale directly from your reference weight, and any mid-carb day averages the two.'**
  String get strategyCarbCycleDesc;

  /// No description provided for @strategyCarbTaperDesc.
  ///
  /// In en, this message translates to:
  /// **'Start at the baseline and lower carbohydrate one small step at a time; switch stages whenever you choose.'**
  String get strategyCarbTaperDesc;

  /// No description provided for @carbDayHigh.
  ///
  /// In en, this message translates to:
  /// **'High-carb day'**
  String get carbDayHigh;

  /// No description provided for @carbDayMid.
  ///
  /// In en, this message translates to:
  /// **'Mid-carb day'**
  String get carbDayMid;

  /// No description provided for @carbDayLow.
  ///
  /// In en, this message translates to:
  /// **'Low-carb day'**
  String get carbDayLow;

  /// No description provided for @carbDayHighShort.
  ///
  /// In en, this message translates to:
  /// **'H'**
  String get carbDayHighShort;

  /// No description provided for @carbDayMidShort.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get carbDayMidShort;

  /// No description provided for @carbDayLowShort.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get carbDayLowShort;

  /// No description provided for @taperStageLabel.
  ///
  /// In en, this message translates to:
  /// **'Stage {n}'**
  String taperStageLabel(int n);

  /// No description provided for @targetSourceOverride.
  ///
  /// In en, this message translates to:
  /// **'Custom target'**
  String get targetSourceOverride;

  /// No description provided for @targetSourceProfileCut.
  ///
  /// In en, this message translates to:
  /// **'Cut · profile target'**
  String get targetSourceProfileCut;

  /// No description provided for @targetLegacyEstimate.
  ///
  /// In en, this message translates to:
  /// **'Legacy estimate'**
  String get targetLegacyEstimate;

  /// No description provided for @issueInvalidWeight.
  ///
  /// In en, this message translates to:
  /// **'Reference weight must be a positive number.'**
  String get issueInvalidWeight;

  /// No description provided for @issueInvalidTdee.
  ///
  /// In en, this message translates to:
  /// **'TDEE is unavailable; complete your profile first.'**
  String get issueInvalidTdee;

  /// No description provided for @issueInvalidTargetEnergy.
  ///
  /// In en, this message translates to:
  /// **'Target energy must be a positive number.'**
  String get issueInvalidTargetEnergy;

  /// No description provided for @issueDeficitBelowRange.
  ///
  /// In en, this message translates to:
  /// **'Deficit is below the 10% minimum for a fat-loss strategy.'**
  String get issueDeficitBelowRange;

  /// No description provided for @issueDeficitAboveRange.
  ///
  /// In en, this message translates to:
  /// **'Deficit exceeds the 20% self-service maximum.'**
  String get issueDeficitAboveRange;

  /// No description provided for @issueCarbBelowMinimum.
  ///
  /// In en, this message translates to:
  /// **'Carbohydrate would fall below {g} g/day; adjust parameters or choose an earlier stage.'**
  String issueCarbBelowMinimum(int g);

  /// No description provided for @issueInvalidSchedule.
  ///
  /// In en, this message translates to:
  /// **'The cycle schedule is invalid.'**
  String get issueInvalidSchedule;

  /// No description provided for @issueInvalidCarbCycleRate.
  ///
  /// In en, this message translates to:
  /// **'A low/high-day multiplier is outside the recommended range.'**
  String get issueInvalidCarbCycleRate;

  /// No description provided for @issueCarbCycleHighDayCarbDepleted.
  ///
  /// In en, this message translates to:
  /// **'Too many mid-carb days for these rates — the high day would need negative carbs to keep the average steady. Lower the high-carb multiplier, raise the low-carb one, or use fewer mid days.'**
  String get issueCarbCycleHighDayCarbDepleted;

  /// No description provided for @issueUnderage.
  ///
  /// In en, this message translates to:
  /// **'Strategies are for adults ({age}+). Please seek professional guidance instead.'**
  String issueUnderage(int age);

  /// No description provided for @strategyParameters.
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get strategyParameters;

  /// No description provided for @referenceWeightKg.
  ///
  /// In en, this message translates to:
  /// **'Reference weight'**
  String get referenceWeightKg;

  /// No description provided for @estimatedTdee.
  ///
  /// In en, this message translates to:
  /// **'Estimated TDEE'**
  String get estimatedTdee;

  /// No description provided for @deficitFractionLabel.
  ///
  /// In en, this message translates to:
  /// **'Average deficit'**
  String get deficitFractionLabel;

  /// No description provided for @deficitFractionPercent.
  ///
  /// In en, this message translates to:
  /// **'{pct}%'**
  String deficitFractionPercent(int pct);

  /// No description provided for @averageTargetEnergy.
  ///
  /// In en, this message translates to:
  /// **'Average target energy'**
  String get averageTargetEnergy;

  /// No description provided for @proteinPerKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Protein per kg'**
  String get proteinPerKgLabel;

  /// No description provided for @carbPerKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Carb per kg'**
  String get carbPerKgLabel;

  /// No description provided for @carbCycleAdjustedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Automatically adjusted to balance mid-carb days'**
  String get carbCycleAdjustedTooltip;

  /// No description provided for @fatPerKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Fat per kg'**
  String get fatPerKgLabel;

  /// No description provided for @dailyBaselineTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily baseline'**
  String get dailyBaselineTitle;

  /// No description provided for @cycleSchedule.
  ///
  /// In en, this message translates to:
  /// **'Cycle schedule'**
  String get cycleSchedule;

  /// No description provided for @referenceWeightFromProfile.
  ///
  /// In en, this message translates to:
  /// **'Reference weight {kg} kg (from your profile)'**
  String referenceWeightFromProfile(String kg);

  /// No description provided for @cycleLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Cycle length'**
  String get cycleLengthLabel;

  /// No description provided for @cycleLengthDaysOption.
  ///
  /// In en, this message translates to:
  /// **'{n}-day'**
  String cycleLengthDaysOption(int n);

  /// No description provided for @carbCycleEditHint.
  ///
  /// In en, this message translates to:
  /// **'Every cycle has exactly one high-carb day. Tap it to move it to the other end of the cycle (first ↔ last) — the day it leaves becomes low-carb. Tap any other day to switch it between low- and mid-carb.'**
  String get carbCycleEditHint;

  /// No description provided for @lowCarbDayRatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Low-carb day (per kg reference weight)'**
  String get lowCarbDayRatesTitle;

  /// No description provided for @highCarbDayRatesTitle.
  ///
  /// In en, this message translates to:
  /// **'High-carb day (per kg reference weight)'**
  String get highCarbDayRatesTitle;

  /// No description provided for @weeklyBudgetLine.
  ///
  /// In en, this message translates to:
  /// **'Weekly budget {total} kcal · daily average {avg} kcal'**
  String weeklyBudgetLine(String total, String avg);

  /// No description provided for @taperLadderTitle.
  ///
  /// In en, this message translates to:
  /// **'Stage ladder (preview)'**
  String get taperLadderTitle;

  /// No description provided for @taperLadderHint.
  ///
  /// In en, this message translates to:
  /// **'Each step is −25 g carbohydrate / −100 kcal. Once the strategy is active you can switch stages yourself anytime — no required waiting period.'**
  String get taperLadderHint;

  /// No description provided for @taperFloorLine.
  ///
  /// In en, this message translates to:
  /// **'Minimum carbohydrate: {carb} g/day'**
  String taperFloorLine(int carb);

  /// No description provided for @currentStage.
  ///
  /// In en, this message translates to:
  /// **'Current stage'**
  String get currentStage;

  /// No description provided for @effectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get effectiveDate;

  /// No description provided for @startTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow ({date})'**
  String startTomorrow(String date);

  /// No description provided for @startToday.
  ///
  /// In en, this message translates to:
  /// **'Start today'**
  String get startToday;

  /// No description provided for @applyStrategyFrom.
  ///
  /// In en, this message translates to:
  /// **'Apply from {date}'**
  String applyStrategyFrom(String date);

  /// No description provided for @strategyAlreadyApplied.
  ///
  /// In en, this message translates to:
  /// **'Currently applied'**
  String get strategyAlreadyApplied;

  /// No description provided for @strategyAlreadyScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled to apply'**
  String get strategyAlreadyScheduled;

  /// No description provided for @lowEnergyNotice.
  ///
  /// In en, this message translates to:
  /// **'{target}: {kcal} kcal is a low daily target. Review whether it suits you; you can still apply this strategy.'**
  String lowEnergyNotice(String target, int kcal);

  /// No description provided for @taperReview.
  ///
  /// In en, this message translates to:
  /// **'Taper stages'**
  String get taperReview;

  /// No description provided for @taperNotActive.
  ///
  /// In en, this message translates to:
  /// **'The carb taper is not active.'**
  String get taperNotActive;

  /// No description provided for @taperFreeChoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Switch to any stage anytime, at your own judgment — no observation period or review required.'**
  String get taperFreeChoiceHint;

  /// No description provided for @confirmNextStageBody.
  ///
  /// In en, this message translates to:
  /// **'From tomorrow the target becomes {kcal} kcal with {carb} g carbohydrate.'**
  String confirmNextStageBody(int kcal, String carb);

  /// No description provided for @enterStage.
  ///
  /// In en, this message translates to:
  /// **'Enter stage {n}'**
  String enterStage(int n);

  /// No description provided for @taperStageConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Stage {n} confirmed from tomorrow'**
  String taperStageConfirmed(int n);

  /// No description provided for @taperRulesBody.
  ///
  /// In en, this message translates to:
  /// **'Each stage reduces carbohydrate by 25 g (100 kcal). Stages stop before carbohydrate falls below 130 g/day.'**
  String get taperRulesBody;

  /// No description provided for @cancelScheduledStrategy.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled change'**
  String get cancelScheduledStrategy;

  /// No description provided for @cancelScheduledStrategyBody.
  ///
  /// In en, this message translates to:
  /// **'The strategy that has not started yet is discarded. The strategy currently in effect keeps running.'**
  String get cancelScheduledStrategyBody;

  /// No description provided for @scheduledStrategyCancelled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled change cancelled'**
  String get scheduledStrategyCancelled;

  /// No description provided for @tabPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get tabPlans;

  /// No description provided for @tabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get tabHistory;

  /// No description provided for @tabRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get tabRecent;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @currentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get currentPlan;

  /// No description provided for @otherPlans.
  ///
  /// In en, this message translates to:
  /// **'Other plans'**
  String get otherPlans;

  /// No description provided for @exerciseSchedule.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get exerciseSchedule;

  /// No description provided for @startRecording.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get startRecording;

  /// No description provided for @continueRecording.
  ///
  /// In en, this message translates to:
  /// **'Continue recording'**
  String get continueRecording;

  /// No description provided for @viewDayRecords.
  ///
  /// In en, this message translates to:
  /// **'View daily records'**
  String get viewDayRecords;

  /// No description provided for @viewWorkoutDetails.
  ///
  /// In en, this message translates to:
  /// **'View workout'**
  String get viewWorkoutDetails;

  /// No description provided for @dailyJournal.
  ///
  /// In en, this message translates to:
  /// **'Daily journal'**
  String get dailyJournal;

  /// No description provided for @experienceTitle.
  ///
  /// In en, this message translates to:
  /// **'Lessons learned'**
  String get experienceTitle;

  /// No description provided for @experienceCount.
  ///
  /// In en, this message translates to:
  /// **'{n} items'**
  String experienceCount(int n);

  /// No description provided for @journalPrompt.
  ///
  /// In en, this message translates to:
  /// **'How are you feeling today?'**
  String get journalPrompt;

  /// No description provided for @loadRecordsFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to load records'**
  String get loadRecordsFailed;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get discardChangesTitle;

  /// No description provided for @sincePreviousRecord.
  ///
  /// In en, this message translates to:
  /// **'Since previous record'**
  String get sincePreviousRecord;

  /// No description provided for @stepsPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Permission needed'**
  String get stepsPermissionNeeded;

  /// No description provided for @stepsNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced'**
  String get stepsNotSynced;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Track food, training and progress'**
  String get appTagline;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @backToToday.
  ///
  /// In en, this message translates to:
  /// **'Back to today'**
  String get backToToday;

  /// No description provided for @noWorkoutPlannedTitle.
  ///
  /// In en, this message translates to:
  /// **'No workout planned yet'**
  String get noWorkoutPlannedTitle;

  /// No description provided for @noWorkoutPlannedHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first workout plan'**
  String get noWorkoutPlannedHint;

  /// No description provided for @noMealsTitle.
  ///
  /// In en, this message translates to:
  /// **'No meals logged yet'**
  String get noMealsTitle;

  /// No description provided for @noMealsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to log today\'s first meal'**
  String get noMealsHint;

  /// No description provided for @recordStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Record status'**
  String get recordStatusLabel;

  /// No description provided for @recordComplete.
  ///
  /// In en, this message translates to:
  /// **'Fully logged'**
  String get recordComplete;

  /// No description provided for @recordIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed'**
  String get recordIncomplete;

  /// No description provided for @mealNotLogged.
  ///
  /// In en, this message translates to:
  /// **'Not logged'**
  String get mealNotLogged;

  /// No description provided for @mealsRecordSection.
  ///
  /// In en, this message translates to:
  /// **'Food log'**
  String get mealsRecordSection;

  /// No description provided for @noRecentFoods.
  ///
  /// In en, this message translates to:
  /// **'No recent foods yet'**
  String get noRecentFoods;

  /// No description provided for @removeFromRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove from recent'**
  String get removeFromRecent;

  /// No description provided for @confirmRemoveFromRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from your recent foods? Logging it again will bring it back.'**
  String confirmRemoveFromRecent(String name);

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get removeFavorite;

  /// No description provided for @confirmRemoveFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from favorites?'**
  String confirmRemoveFavorite(String name);

  /// No description provided for @editKeywords.
  ///
  /// In en, this message translates to:
  /// **'Edit keywords'**
  String get editKeywords;

  /// No description provided for @createFood.
  ///
  /// In en, this message translates to:
  /// **'New food'**
  String get createFood;

  /// No description provided for @charCount.
  ///
  /// In en, this message translates to:
  /// **'{n} characters'**
  String charCount(int n);

  /// No description provided for @lastNDays.
  ///
  /// In en, this message translates to:
  /// **'{n} days'**
  String lastNDays(int n);

  /// No description provided for @bodyPeriodToggle.
  ///
  /// In en, this message translates to:
  /// **'Show {range}'**
  String bodyPeriodToggle(String range);

  /// No description provided for @bodyChartsAction.
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get bodyChartsAction;

  /// No description provided for @stepsChartWeekly.
  ///
  /// In en, this message translates to:
  /// **'weekly daily average'**
  String get stepsChartWeekly;

  /// No description provided for @trainChartPlanLegend.
  ///
  /// In en, this message translates to:
  /// **'Bar = days trained · dark = share of planned items done'**
  String get trainChartPlanLegend;

  /// No description provided for @trainChartCompletion.
  ///
  /// In en, this message translates to:
  /// **'{pct}% done'**
  String trainChartCompletion(int pct);

  /// No description provided for @nExercises.
  ///
  /// In en, this message translates to:
  /// **'{n} exercises'**
  String nExercises(int n);

  /// No description provided for @planSummary.
  ///
  /// In en, this message translates to:
  /// **'{exercises} exercises · {sets} sets'**
  String planSummary(int exercises, int sets);

  /// No description provided for @planProgress.
  ///
  /// In en, this message translates to:
  /// **'{planName} · {done}/{total}'**
  String planProgress(String planName, int done, int total);

  /// No description provided for @viewWorkoutHistory.
  ///
  /// In en, this message translates to:
  /// **'View workout history'**
  String get viewWorkoutHistory;

  /// No description provided for @viewHistoryRecords.
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get viewHistoryRecords;

  /// No description provided for @recentMeals.
  ///
  /// In en, this message translates to:
  /// **'Recent meals'**
  String get recentMeals;

  /// No description provided for @allMeals.
  ///
  /// In en, this message translates to:
  /// **'All meals'**
  String get allMeals;

  /// No description provided for @setsWithReps.
  ///
  /// In en, this message translates to:
  /// **'{sets} × {reps}'**
  String setsWithReps(int sets, String reps);

  /// No description provided for @recentSteps.
  ///
  /// In en, this message translates to:
  /// **'Recent steps'**
  String get recentSteps;

  /// No description provided for @allSteps.
  ///
  /// In en, this message translates to:
  /// **'All steps'**
  String get allSteps;

  /// No description provided for @allWorkouts.
  ///
  /// In en, this message translates to:
  /// **'All workouts'**
  String get allWorkouts;

  /// No description provided for @historyEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get historyEmptyDay;

  /// No description provided for @saveThisSet.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveThisSet;

  /// No description provided for @adjustStrategy.
  ///
  /// In en, this message translates to:
  /// **'Adjust strategy'**
  String get adjustStrategy;

  /// No description provided for @cycleSummary.
  ///
  /// In en, this message translates to:
  /// **'Cycle summary'**
  String get cycleSummary;

  /// No description provided for @carbDayType.
  ///
  /// In en, this message translates to:
  /// **'Carb-day type'**
  String get carbDayType;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @profileSectionBasics.
  ///
  /// In en, this message translates to:
  /// **'Basics'**
  String get profileSectionBasics;

  /// No description provided for @profileSectionGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get profileSectionGoal;

  /// No description provided for @profileSectionOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get profileSectionOther;

  /// No description provided for @profileSectionBasicsHint.
  ///
  /// In en, this message translates to:
  /// **'Used to estimate your metabolism and metrics.'**
  String get profileSectionBasicsHint;

  /// No description provided for @profileSectionGoalHint.
  ///
  /// In en, this message translates to:
  /// **'Turns those numbers into your daily calorie and macro targets.'**
  String get profileSectionGoalHint;

  /// No description provided for @profileFieldSexHint.
  ///
  /// In en, this message translates to:
  /// **'Sets which BMR and body-fat formula is used.'**
  String get profileFieldSexHint;

  /// No description provided for @profileFieldAgeHint.
  ///
  /// In en, this message translates to:
  /// **'Lowers the resting metabolic estimate as it rises.'**
  String get profileFieldAgeHint;

  /// No description provided for @profileFieldHeightHint.
  ///
  /// In en, this message translates to:
  /// **'Feeds BMI, lean body mass and ideal-weight figures.'**
  String get profileFieldHeightHint;

  /// No description provided for @profileFieldWeightHint.
  ///
  /// In en, this message translates to:
  /// **'The baseline for every calorie and macro target.'**
  String get profileFieldWeightHint;

  /// No description provided for @profileFieldActivityHint.
  ///
  /// In en, this message translates to:
  /// **'Scales BMR into your total daily energy (TDEE).'**
  String get profileFieldActivityHint;

  /// No description provided for @profileFieldGoalHint.
  ///
  /// In en, this message translates to:
  /// **'Sets the daily calorie target, how a day is judged on target, and the protein target.'**
  String get profileFieldGoalHint;

  /// No description provided for @profileFieldWaterHint.
  ///
  /// In en, this message translates to:
  /// **'The goal the water cup on the Today screen fills toward.'**
  String get profileFieldWaterHint;

  /// No description provided for @basalMetabolicRate.
  ///
  /// In en, this message translates to:
  /// **'Basal metabolic rate (BMR)'**
  String get basalMetabolicRate;

  /// No description provided for @totalDailyEnergy.
  ///
  /// In en, this message translates to:
  /// **'Total daily energy (TDEE)'**
  String get totalDailyEnergy;

  /// No description provided for @bmrMethodMifflin.
  ///
  /// In en, this message translates to:
  /// **'Mifflin-St Jeor'**
  String get bmrMethodMifflin;

  /// No description provided for @bmrMethodKatch.
  ///
  /// In en, this message translates to:
  /// **'Katch-McArdle · uses body fat'**
  String get bmrMethodKatch;

  /// No description provided for @bmrKatchFormula.
  ///
  /// In en, this message translates to:
  /// **'370 + 21.6 × {lbm} kg lean mass = {bmr} kcal'**
  String bmrKatchFormula(String lbm, String bmr);

  /// No description provided for @bmrMifflinFormula.
  ///
  /// In en, this message translates to:
  /// **'10·{w} + 6.25·{h} − 5·{age} {sexTerm} = {bmr} kcal'**
  String bmrMifflinFormula(
    String w,
    String h,
    int age,
    String sexTerm,
    String bmr,
  );

  /// No description provided for @tdeeFormula.
  ///
  /// In en, this message translates to:
  /// **'{bmr} kcal × {factor} ({activity}) = {tdee} kcal'**
  String tdeeFormula(String bmr, String factor, String activity, String tdee);

  /// No description provided for @metricsFromProfile.
  ///
  /// In en, this message translates to:
  /// **'From your profile · {sex} · {age} yr · {activity}'**
  String metricsFromProfile(String sex, int age, String activity);

  /// No description provided for @metricsFromProfileShort.
  ///
  /// In en, this message translates to:
  /// **'From your profile · {sex} · {age} yr'**
  String metricsFromProfileShort(String sex, int age);

  /// No description provided for @toolboxTagline.
  ///
  /// In en, this message translates to:
  /// **'Handy tools for your healthy routine'**
  String get toolboxTagline;

  /// No description provided for @onboardingWelcomeCta.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingWelcomeCta;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish setup'**
  String get onboardingFinish;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'{step}/{total}'**
  String onboardingStep(int step, int total);

  /// No description provided for @onboardingDataUseNote.
  ///
  /// In en, this message translates to:
  /// **'We only use this to personalise your food and training plan — nothing else.'**
  String get onboardingDataUseNote;

  /// No description provided for @onboardingBasicTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your info'**
  String get onboardingBasicTitle;

  /// No description provided for @onboardingGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your fitness goal'**
  String get onboardingGoalTitle;

  /// No description provided for @onboardingFeature1Title.
  ///
  /// In en, this message translates to:
  /// **'Log your food'**
  String get onboardingFeature1Title;

  /// No description provided for @onboardingFeature1Sub.
  ///
  /// In en, this message translates to:
  /// **'Track intake meal by meal'**
  String get onboardingFeature1Sub;

  /// No description provided for @onboardingFeature2Title.
  ///
  /// In en, this message translates to:
  /// **'Plan your training'**
  String get onboardingFeature2Title;

  /// No description provided for @onboardingFeature2Sub.
  ///
  /// In en, this message translates to:
  /// **'Build plans, stay consistent'**
  String get onboardingFeature2Sub;

  /// No description provided for @onboardingFeature3Title.
  ///
  /// In en, this message translates to:
  /// **'See your progress'**
  String get onboardingFeature3Title;

  /// No description provided for @onboardingFeature3Sub.
  ///
  /// In en, this message translates to:
  /// **'Keep logging, watch it change'**
  String get onboardingFeature3Sub;

  /// No description provided for @goalCutDesc.
  ///
  /// In en, this message translates to:
  /// **'Lose body fat for a leaner shape'**
  String get goalCutDesc;

  /// No description provided for @goalMaintainDesc.
  ///
  /// In en, this message translates to:
  /// **'Hold your current weight and shape'**
  String get goalMaintainDesc;

  /// No description provided for @goalBulkDesc.
  ///
  /// In en, this message translates to:
  /// **'Add muscle, build strength'**
  String get goalBulkDesc;

  /// No description provided for @profileTagline.
  ///
  /// In en, this message translates to:
  /// **'Keep going — a better you is coming'**
  String get profileTagline;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersionLabel(String version);

  /// No description provided for @cycleDayColumn.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get cycleDayColumn;

  /// No description provided for @targetKcalColumn.
  ///
  /// In en, this message translates to:
  /// **'Target kcal'**
  String get targetKcalColumn;

  /// No description provided for @dailyAvgKcalLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily avg'**
  String get dailyAvgKcalLabel;

  /// No description provided for @hmlDayCountLabel.
  ///
  /// In en, this message translates to:
  /// **'H / M / L days'**
  String get hmlDayCountLabel;

  /// No description provided for @servingSize.
  ///
  /// In en, this message translates to:
  /// **'Serving size'**
  String get servingSize;

  /// No description provided for @nutritionResult.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutritionResult;

  /// No description provided for @mealAddedTo.
  ///
  /// In en, this message translates to:
  /// **'Add to {meal}'**
  String mealAddedTo(String meal);

  /// No description provided for @mealLoggedTo.
  ///
  /// In en, this message translates to:
  /// **'Added to {meal}'**
  String mealLoggedTo(String meal);

  /// No description provided for @addMealNamed.
  ///
  /// In en, this message translates to:
  /// **'Add {meal}'**
  String addMealNamed(String meal);

  /// No description provided for @petPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Kaka'**
  String get petPageTitle;

  /// No description provided for @petHeroLabel.
  ///
  /// In en, this message translates to:
  /// **'My Kaka'**
  String get petHeroLabel;

  /// No description provided for @maintainHeroLabel.
  ///
  /// In en, this message translates to:
  /// **'Yin-Yang Balance'**
  String get maintainHeroLabel;

  /// No description provided for @petLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Kaka hasn\'t arrived yet'**
  String get petLockedTitle;

  /// No description provided for @petLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Kaka only grows under the \"Cut\" goal — every 7,700 kcal deficit feeds it about 1 kg worth of food. Switch to a cut goal to bring it home.'**
  String get petLockedBody;

  /// No description provided for @petLockedCta.
  ///
  /// In en, this message translates to:
  /// **'Switch to cut goal'**
  String get petLockedCta;

  /// No description provided for @petMaxCaption.
  ///
  /// In en, this message translates to:
  /// **'Blaze · Max level'**
  String get petMaxCaption;

  /// No description provided for @petMaxSubcaption.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg lost · Kaka is all grown up'**
  String petMaxSubcaption(String kg);

  /// No description provided for @petLostCaption.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg lost'**
  String petLostCaption(String kg);

  /// No description provided for @petStepsContribution.
  ///
  /// In en, this message translates to:
  /// **'Steps {kcal} kcal'**
  String petStepsContribution(String kcal);

  /// No description provided for @petDietContribution.
  ///
  /// In en, this message translates to:
  /// **'Diet {kcal} kcal'**
  String petDietContribution(String kcal);

  /// No description provided for @petCheatPenalty.
  ///
  /// In en, this message translates to:
  /// **'Cheat day default {kcal} kcal'**
  String petCheatPenalty(String kcal);

  /// No description provided for @petSideHistory.
  ///
  /// In en, this message translates to:
  /// **'Feeding log'**
  String get petSideHistory;

  /// No description provided for @petSideGuide.
  ///
  /// In en, this message translates to:
  /// **'Growth guide'**
  String get petSideGuide;

  /// No description provided for @petSideSettings.
  ///
  /// In en, this message translates to:
  /// **'Goal settings'**
  String get petSideSettings;

  /// No description provided for @petGoalLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'{goal} mode not yet unlocked'**
  String petGoalLockedTitle(String goal);

  /// No description provided for @petGoalLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Your current goal is \"{activeGoal}\" — {goal} mode only opens for users on the \"{goal}\" goal.'**
  String petGoalLockedBody(String goal, String activeGoal);

  /// No description provided for @petGoalLockedCta.
  ///
  /// In en, this message translates to:
  /// **'Go to settings'**
  String get petGoalLockedCta;

  /// No description provided for @petComingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'{goal} mode is being crafted'**
  String petComingSoonTitle(String goal);

  /// No description provided for @petComingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'This goal\'s own mode is still being designed — check back soon.'**
  String get petComingSoonBody;

  /// No description provided for @mindLayerBadge.
  ///
  /// In en, this message translates to:
  /// **'{realm} · Layer {layer}'**
  String mindLayerBadge(String realm, String layer);

  /// No description provided for @mindRealmRestless.
  ///
  /// In en, this message translates to:
  /// **'Restless Mind'**
  String get mindRealmRestless;

  /// No description provided for @mindRealmSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled Mind'**
  String get mindRealmSettled;

  /// No description provided for @mindRealmTranquil.
  ///
  /// In en, this message translates to:
  /// **'Tranquil Mind'**
  String get mindRealmTranquil;

  /// No description provided for @mindRealmStillWater.
  ///
  /// In en, this message translates to:
  /// **'Still Water'**
  String get mindRealmStillWater;

  /// No description provided for @mindRealmClarity.
  ///
  /// In en, this message translates to:
  /// **'Clear Dao Heart'**
  String get mindRealmClarity;

  /// No description provided for @maintainBalanceDeficitPan.
  ///
  /// In en, this message translates to:
  /// **'Deficit'**
  String get maintainBalanceDeficitPan;

  /// No description provided for @maintainBalanceSurplusPan.
  ///
  /// In en, this message translates to:
  /// **'Surplus'**
  String get maintainBalanceSurplusPan;

  /// No description provided for @maintainBalanceNet.
  ///
  /// In en, this message translates to:
  /// **'Net {kcal} kcal · ≈{kg} kg'**
  String maintainBalanceNet(String kcal, String kg);

  /// No description provided for @maintainBalanceSince.
  ///
  /// In en, this message translates to:
  /// **'Since {start} · {days} days on the scale'**
  String maintainBalanceSince(String start, String days);

  /// No description provided for @maintainBalanceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the scale yet'**
  String get maintainBalanceEmpty;

  /// No description provided for @maintainNextRealmCaption.
  ///
  /// In en, this message translates to:
  /// **'{days} balanced days · {left} more to {next}'**
  String maintainNextRealmCaption(String days, String left, String next);

  /// No description provided for @maintainMaxCaption.
  ///
  /// In en, this message translates to:
  /// **'Clear Dao Heart · Perfected'**
  String get maintainMaxCaption;

  /// No description provided for @maintainMaxSubcaption.
  ///
  /// In en, this message translates to:
  /// **'{days} balanced days'**
  String maintainMaxSubcaption(String days);

  /// No description provided for @maintainTodayNet.
  ///
  /// In en, this message translates to:
  /// **'Today {kcal} kcal'**
  String maintainTodayNet(String kcal);

  /// No description provided for @maintainTodayPending.
  ///
  /// In en, this message translates to:
  /// **'Not on the scale today yet — log at least two meal types'**
  String get maintainTodayPending;

  /// No description provided for @maintainBalancedTag.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get maintainBalancedTag;

  /// No description provided for @maintainEstimatedTag.
  ///
  /// In en, this message translates to:
  /// **'Indulgence estimate'**
  String get maintainEstimatedTag;

  /// No description provided for @maintainHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Balance log'**
  String get maintainHistoryTitle;

  /// No description provided for @maintainHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the scale yet. Log at least two meal types and the day\'s surplus or deficit lands on the scale.'**
  String get maintainHistoryEmpty;

  /// No description provided for @maintainHistorySegmentCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current maintenance · since {start}'**
  String maintainHistorySegmentCurrent(String start);

  /// No description provided for @maintainHistorySegmentPast.
  ///
  /// In en, this message translates to:
  /// **'Maintenance · {start} – {end}'**
  String maintainHistorySegmentPast(String start, String end);

  /// No description provided for @maintainHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'Deficit {left} · Surplus {right} · {days} balanced days'**
  String maintainHistorySummary(String left, String right, String days);

  /// No description provided for @maintainGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Balance & mind'**
  String get maintainGuideTitle;

  /// No description provided for @maintainSideGuide.
  ///
  /// In en, this message translates to:
  /// **'Mind guide'**
  String get maintainSideGuide;

  /// No description provided for @maintainGuideBody.
  ///
  /// In en, this message translates to:
  /// **'Each day is settled from the day you started maintaining: net = intake − (TDEE + steps). A deficit goes on the left pan, a surplus on the right; the beam tilts toward the heavier side. A day only lands on the scale when at least two meal types are logged; on an indulgence day that doesn\'t count diet, your own surplus figure is used instead. The scale is kept when you leave maintenance and keeps adding up next time.'**
  String get maintainGuideBody;

  /// No description provided for @maintainGuideBalancedRule.
  ///
  /// In en, this message translates to:
  /// **'A balanced day: net within ±{kcal} kcal (10% of TDEE, at least 150). Balanced days raise your mind state and are kept even if you switch goals.'**
  String maintainGuideBalancedRule(String kcal);

  /// No description provided for @maintainGuideTierDays.
  ///
  /// In en, this message translates to:
  /// **'{days}+ balanced days'**
  String maintainGuideTierDays(String days);

  /// No description provided for @petPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a goal'**
  String get petPickerTitle;

  /// No description provided for @petPickerActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get petPickerActiveBadge;

  /// No description provided for @petPickerLockedBadge.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get petPickerLockedBadge;

  /// No description provided for @petGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth guide'**
  String get petGuideTitle;

  /// No description provided for @petGuideIntro.
  ///
  /// In en, this message translates to:
  /// **'Kaka only eats kcal from the sources below: every 7,700 kcal ≈ 1 kg. It hatches at 1,000 kcal; each stage then has 9 levels, and reaching the threshold grows it into the next stage — Blaze at 40 kg.'**
  String get petGuideIntro;

  /// No description provided for @petGuideRangeLine.
  ///
  /// In en, this message translates to:
  /// **'{floor}–{ceil} kg · {kcal} kcal per level'**
  String petGuideRangeLine(String floor, String ceil, String kcal);

  /// No description provided for @petGuideMaxRangeLine.
  ///
  /// In en, this message translates to:
  /// **'≥ {floor} kg · Max level'**
  String petGuideMaxRangeLine(String floor);

  /// No description provided for @petGuideTagCurrent.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get petGuideTagCurrent;

  /// No description provided for @petGuideFootnoteTitle.
  ///
  /// In en, this message translates to:
  /// **'kcal sources:'**
  String get petGuideFootnoteTitle;

  /// No description provided for @petGuideFootnoteBody.
  ///
  /// In en, this message translates to:
  /// **'Regular days: steps × 0.04 kcal/step. Diet contributes TDEE − intake when at least two meal types and a daily TDEE are available; otherwise it contributes 0. Cheat and rest days have independent daily switches for steps and diet. On cheat days, diet replaces the fixed deduction; with diet off, a custom fixed deduction or no deduction can be chosen.'**
  String get petGuideFootnoteBody;

  /// No description provided for @petGuideFootnoteNote.
  ///
  /// In en, this message translates to:
  /// **'This feature is currently only available to users on the \"Cut\" goal.'**
  String get petGuideFootnoteNote;

  /// No description provided for @petHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Feeding log'**
  String get petHistoryTitle;

  /// No description provided for @petHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No feeding yet'**
  String get petHistoryEmpty;

  /// No description provided for @petHistoryTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get petHistoryTodayLabel;

  /// No description provided for @petHistoryStepsLabel.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get petHistoryStepsLabel;

  /// No description provided for @petHistoryDietLabel.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get petHistoryDietLabel;

  /// No description provided for @petHistoryTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get petHistoryTotalLabel;

  /// No description provided for @petHistoryWorkoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get petHistoryWorkoutLabel;

  /// No description provided for @petHistoryWorkoutProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total}'**
  String petHistoryWorkoutProgress(String done, String total);

  /// No description provided for @cutRoundDayN.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String cutRoundDayN(String day);

  /// No description provided for @cutRoundStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get cutRoundStepsTitle;

  /// No description provided for @cutRoundTotalSteps.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cutRoundTotalSteps;

  /// No description provided for @cutRoundAvgSteps.
  ///
  /// In en, this message translates to:
  /// **'Daily average'**
  String get cutRoundAvgSteps;

  /// No description provided for @cutRoundTrainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get cutRoundTrainingTitle;

  /// No description provided for @cutRoundTrainingDays.
  ///
  /// In en, this message translates to:
  /// **'Training days'**
  String get cutRoundTrainingDays;

  /// No description provided for @cutRoundPlanSessions.
  ///
  /// In en, this message translates to:
  /// **'Plan sessions'**
  String get cutRoundPlanSessions;

  /// No description provided for @cutRoundDietTitle.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get cutRoundDietTitle;

  /// No description provided for @cutRoundDietOnTarget.
  ///
  /// In en, this message translates to:
  /// **'On target'**
  String get cutRoundDietOnTarget;

  /// No description provided for @cutRoundDietOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get cutRoundDietOver;

  /// No description provided for @cutRoundWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get cutRoundWeightTitle;

  /// No description provided for @cutRoundStartWeight.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get cutRoundStartWeight;

  /// No description provided for @cutRoundWeightDelta.
  ///
  /// In en, this message translates to:
  /// **'{delta} kg vs start'**
  String cutRoundWeightDelta(String delta);

  /// No description provided for @petSideStats.
  ///
  /// In en, this message translates to:
  /// **'Cut stats'**
  String get petSideStats;

  /// No description provided for @cutRoundRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'How it\'s counted'**
  String get cutRoundRulesTitle;

  /// No description provided for @cutRoundNone.
  ///
  /// In en, this message translates to:
  /// **'Not in a cut right now'**
  String get cutRoundNone;

  /// No description provided for @cutRoundRule1.
  ///
  /// In en, this message translates to:
  /// **'This cut: from the day this cut began through today, both ends included. It ends when you switch away from the cut goal.'**
  String get cutRoundRule1;

  /// No description provided for @cutRoundRule2.
  ///
  /// In en, this message translates to:
  /// **'Steps: each day\'s logged steps added up as walked; the cheat/rest day \"steps don\'t count\" switch doesn\'t apply here. Daily average = total ÷ days in this cut.'**
  String get cutRoundRule2;

  /// No description provided for @cutRoundRule3.
  ///
  /// In en, this message translates to:
  /// **'Training days: a day counts once any exercise was checked off or had a set logged.'**
  String get cutRoundRule3;

  /// No description provided for @cutRoundRule4.
  ///
  /// In en, this message translates to:
  /// **'Plan sessions: counted by plan name. A plan counts once on a day when at least one of its exercises was done; same-named plans on one day count once. The untitled \"Other\" group isn\'t a plan.'**
  String get cutRoundRule4;

  /// No description provided for @cutRoundRule5.
  ///
  /// In en, this message translates to:
  /// **'Exercise times and sets: counted by exercise name, once per day it was done, however many groups repeat it. Sets are all sets logged for it this cut.'**
  String get cutRoundRule5;

  /// No description provided for @cutRoundRule6.
  ///
  /// In en, this message translates to:
  /// **'Diet: only days before today, and only those with a meal log and a target: on target when intake stays within the target, over otherwise. Cheat days, rest days and legacy estimates aren\'t judged; carb-load days are.'**
  String get cutRoundRule6;

  /// No description provided for @cutRoundRule7.
  ///
  /// In en, this message translates to:
  /// **'Weight: weigh-ins on a cheat day or the 3 days after it are dropped first (cheat days up to 3 days before the cut count too). Of the rest, start averages the first 3 and latest averages the last 3; with fewer than 6 they are split in halves. Change = latest − start.'**
  String get cutRoundRule7;

  /// No description provided for @cutRoundEndWeight.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get cutRoundEndWeight;

  /// No description provided for @cutRoundWeightStartAvg.
  ///
  /// In en, this message translates to:
  /// **'First {n} avg'**
  String cutRoundWeightStartAvg(String n);

  /// No description provided for @cutRoundWeightEndAvg.
  ///
  /// In en, this message translates to:
  /// **'Last {n} avg'**
  String cutRoundWeightEndAvg(String n);

  /// No description provided for @cutRoundWeightSingle.
  ///
  /// In en, this message translates to:
  /// **'Single weigh-in'**
  String get cutRoundWeightSingle;

  /// No description provided for @weightSkippedAfterCheat.
  ///
  /// In en, this message translates to:
  /// **'Logged. Weigh-ins within 3 days after a cheat day don’t update your profile.'**
  String get weightSkippedAfterCheat;

  /// No description provided for @cutRoundWeightExcluded.
  ///
  /// In en, this message translates to:
  /// **'{n} weigh-ins within 3 days after a cheat day excluded'**
  String cutRoundWeightExcluded(String n);

  /// No description provided for @cutRoundWeightAllExcluded.
  ///
  /// In en, this message translates to:
  /// **'All weigh-ins fall within 3 days after a cheat day'**
  String get cutRoundWeightAllExcluded;

  /// No description provided for @cutRoundCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Body parts'**
  String get cutRoundCategoriesTitle;

  /// No description provided for @cutRoundRule8.
  ///
  /// In en, this message translates to:
  /// **'Body parts: counted by each exercise\'s body part. A part counts once on a day any of its exercises was done; sets are summed over all its exercises.'**
  String get cutRoundRule8;

  /// No description provided for @cutRoundLiftsTitle.
  ///
  /// In en, this message translates to:
  /// **'Current strength'**
  String get cutRoundLiftsTitle;

  /// No description provided for @cutRoundLiftsHint.
  ///
  /// In en, this message translates to:
  /// **'Latest · vs first'**
  String get cutRoundLiftsHint;

  /// No description provided for @cutRoundLiftOn.
  ///
  /// In en, this message translates to:
  /// **'on {date}'**
  String cutRoundLiftOn(String date);

  /// No description provided for @cutRoundLiftDelta.
  ///
  /// In en, this message translates to:
  /// **'{delta} vs first'**
  String cutRoundLiftDelta(String delta);

  /// No description provided for @cutRoundNoLifts.
  ///
  /// In en, this message translates to:
  /// **'No loads logged this cut'**
  String get cutRoundNoLifts;

  /// No description provided for @cutRoundRule9.
  ///
  /// In en, this message translates to:
  /// **'Current strength: each exercise\'s last load entered this cut (the heaviest that day), compared with its first; only exercises checked off or with a set logged, and with a load entered, count.'**
  String get cutRoundRule9;

  /// No description provided for @cutRoundNoWeight.
  ///
  /// In en, this message translates to:
  /// **'No weigh-ins this cut'**
  String get cutRoundNoWeight;

  /// No description provided for @cutRoundPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get cutRoundPlansTitle;

  /// No description provided for @cutRoundPlansHint.
  ///
  /// In en, this message translates to:
  /// **'By name · times'**
  String get cutRoundPlansHint;

  /// No description provided for @cutRoundExercisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get cutRoundExercisesTitle;

  /// No description provided for @cutRoundExercisesHint.
  ///
  /// In en, this message translates to:
  /// **'Times · sets'**
  String get cutRoundExercisesHint;

  /// No description provided for @cutRoundNoExercises.
  ///
  /// In en, this message translates to:
  /// **'No exercises yet'**
  String get cutRoundNoExercises;

  /// No description provided for @cutRoundTimes.
  ///
  /// In en, this message translates to:
  /// **'{n}×'**
  String cutRoundTimes(String n);

  /// No description provided for @cutRoundSets.
  ///
  /// In en, this message translates to:
  /// **'{n} sets'**
  String cutRoundSets(String n);

  /// No description provided for @unitSteps.
  ///
  /// In en, this message translates to:
  /// **'steps'**
  String get unitSteps;

  /// No description provided for @unitDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get unitDays;

  /// No description provided for @unitTimes.
  ///
  /// In en, this message translates to:
  /// **'times'**
  String get unitTimes;

  /// No description provided for @cutRoundNoPlanWorkouts.
  ///
  /// In en, this message translates to:
  /// **'No plan workouts yet'**
  String get cutRoundNoPlanWorkouts;

  /// No description provided for @petHistorySegmentCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current cut · since {start}'**
  String petHistorySegmentCurrent(String start);

  /// No description provided for @petHistorySegmentPast.
  ///
  /// In en, this message translates to:
  /// **'Cut · {start} – {end}'**
  String petHistorySegmentPast(String start, String end);

  /// No description provided for @petHistorySegmentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No details in this stretch'**
  String get petHistorySegmentEmpty;

  /// No description provided for @editTrainingRecord.
  ///
  /// In en, this message translates to:
  /// **'Edit training record'**
  String get editTrainingRecord;

  /// No description provided for @saveTrainingRecord.
  ///
  /// In en, this message translates to:
  /// **'Save training record'**
  String get saveTrainingRecord;

  /// No description provided for @addTrainingNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addTrainingNote;

  /// No description provided for @trainingRepsPerSet.
  ///
  /// In en, this message translates to:
  /// **'Reps per set'**
  String get trainingRepsPerSet;

  /// No description provided for @trainingSecondsPerSet.
  ///
  /// In en, this message translates to:
  /// **'Seconds per set'**
  String get trainingSecondsPerSet;

  /// No description provided for @trainingMinutesPerSet.
  ///
  /// In en, this message translates to:
  /// **'Minutes per set'**
  String get trainingMinutesPerSet;

  /// No description provided for @decreaseCompletedSets.
  ///
  /// In en, this message translates to:
  /// **'Decrease completed sets'**
  String get decreaseCompletedSets;

  /// No description provided for @increaseCompletedSets.
  ///
  /// In en, this message translates to:
  /// **'Increase completed sets'**
  String get increaseCompletedSets;

  /// No description provided for @decreasePerSetValue.
  ///
  /// In en, this message translates to:
  /// **'Decrease per-set value'**
  String get decreasePerSetValue;

  /// No description provided for @increasePerSetValue.
  ///
  /// In en, this message translates to:
  /// **'Increase per-set value'**
  String get increasePerSetValue;

  /// No description provided for @trainingSetTarget.
  ///
  /// In en, this message translates to:
  /// **'Today’s target · {sets} sets'**
  String trainingSetTarget(int sets);

  /// No description provided for @trainingSetDenominator.
  ///
  /// In en, this message translates to:
  /// **'/ {sets} sets'**
  String trainingSetDenominator(int sets);

  /// No description provided for @stepsCountTowardPetLabel.
  ///
  /// In en, this message translates to:
  /// **'Count steps as Kaka\'s food'**
  String get stepsCountTowardPetLabel;

  /// No description provided for @dietCountTowardPetLabel.
  ///
  /// In en, this message translates to:
  /// **'Count diet calories as Kaka\'s food'**
  String get dietCountTowardPetLabel;

  /// No description provided for @stepsCountedSummary.
  ///
  /// In en, this message translates to:
  /// **'Steps counted'**
  String get stepsCountedSummary;

  /// No description provided for @stepsExcludedSummary.
  ///
  /// In en, this message translates to:
  /// **'Steps excluded'**
  String get stepsExcludedSummary;

  /// No description provided for @dietCountedSummary.
  ///
  /// In en, this message translates to:
  /// **'Diet counted'**
  String get dietCountedSummary;

  /// No description provided for @dietExcludedSummary.
  ///
  /// In en, this message translates to:
  /// **'Diet excluded'**
  String get dietExcludedSummary;

  /// No description provided for @actualDietContributionHint.
  ///
  /// In en, this message translates to:
  /// **'TDEE − intake'**
  String get actualDietContributionHint;

  /// No description provided for @dietContributionRequirementsHint.
  ///
  /// In en, this message translates to:
  /// **'Diet contributes TDEE − intake. At least two meal types and a daily TDEE are required; otherwise it contributes 0 kcal.'**
  String get dietContributionRequirementsHint;

  /// No description provided for @cheatActualDietHint.
  ///
  /// In en, this message translates to:
  /// **'Uses TDEE − intake instead of the fixed deduction. At least two meal types and a daily TDEE are required; otherwise it contributes 0 kcal.'**
  String get cheatActualDietHint;

  /// No description provided for @updateSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Download source'**
  String get updateSourceLabel;

  /// No description provided for @updateSourceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get updateSourceAuto;

  /// No description provided for @updateSourceAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Picks the fastest after a speed test'**
  String get updateSourceAutoHint;

  /// No description provided for @updateSourceGiteeHint.
  ///
  /// In en, this message translates to:
  /// **'Usually faster in mainland China'**
  String get updateSourceGiteeHint;

  /// No description provided for @updateSourceGithubHint.
  ///
  /// In en, this message translates to:
  /// **'Usually faster outside China'**
  String get updateSourceGithubHint;

  /// No description provided for @updateVersionMeta.
  ///
  /// In en, this message translates to:
  /// **'Current {current} · {size} download'**
  String updateVersionMeta(String current, String size);

  /// No description provided for @temporaryFood.
  ///
  /// In en, this message translates to:
  /// **'Temporary food'**
  String get temporaryFood;

  /// No description provided for @invalidFoodWeight.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid weight greater than 0'**
  String get invalidFoodWeight;

  /// No description provided for @invalidFoodNutrition.
  ///
  /// In en, this message translates to:
  /// **'Enter a name and valid non-negative nutrition values'**
  String get invalidFoodNutrition;

  /// No description provided for @temporaryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get temporaryNameRequired;

  /// No description provided for @addDietRecord.
  ///
  /// In en, this message translates to:
  /// **'Add to food diary'**
  String get addDietRecord;

  /// No description provided for @dietRecordAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to food diary'**
  String get dietRecordAdded;

  /// No description provided for @temporaryBadge.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get temporaryBadge;

  /// No description provided for @skippedTemporaryFoods.
  ///
  /// In en, this message translates to:
  /// **'Skipped {count} temporary food items'**
  String skippedTemporaryFoods(int count);

  /// No description provided for @optionalNutrition.
  ///
  /// In en, this message translates to:
  /// **'More nutrients (optional)'**
  String get optionalNutrition;

  /// No description provided for @recordTemporaryFood.
  ///
  /// In en, this message translates to:
  /// **'Record temporary food'**
  String get recordTemporaryFood;

  /// No description provided for @recordTemporaryCalories.
  ///
  /// In en, this message translates to:
  /// **'Record temporary calories'**
  String get recordTemporaryCalories;

  /// No description provided for @normalFoodMode.
  ///
  /// In en, this message translates to:
  /// **'Normal food'**
  String get normalFoodMode;

  /// No description provided for @temporaryCaloriesMode.
  ///
  /// In en, this message translates to:
  /// **'Temporary calories'**
  String get temporaryCaloriesMode;

  /// No description provided for @cycleFoodMode.
  ///
  /// In en, this message translates to:
  /// **'{current}; tap to switch to {next}'**
  String cycleFoodMode(String current, String next);

  /// No description provided for @actualFoodWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight eaten (g)'**
  String get actualFoodWeight;

  /// No description provided for @thisIntakeCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories consumed'**
  String get thisIntakeCalories;

  /// No description provided for @normalFoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Add custom food'**
  String get normalFoodTitle;

  /// No description provided for @presetSavedSkippedTemporary.
  ///
  /// In en, this message translates to:
  /// **'Preset saved; skipped {count} one-time items'**
  String presetSavedSkippedTemporary(int count);

  /// No description provided for @petNextLevelCaption.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal more to Lv.{level}'**
  String petNextLevelCaption(String kcal, String level);

  /// No description provided for @petNextStageCaption.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal more to grow into {stage}'**
  String petNextStageCaption(String kcal, String stage);

  /// No description provided for @petHatchCaption.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal more to hatch'**
  String petHatchCaption(String kcal);

  /// No description provided for @petLevelBadge.
  ///
  /// In en, this message translates to:
  /// **'{stage} · Lv.{level}'**
  String petLevelBadge(String stage, String level);

  /// No description provided for @petStageEgg.
  ///
  /// In en, this message translates to:
  /// **'Egg'**
  String get petStageEgg;

  /// No description provided for @petStageBaby.
  ///
  /// In en, this message translates to:
  /// **'Pup'**
  String get petStageBaby;

  /// No description provided for @petStageChild.
  ///
  /// In en, this message translates to:
  /// **'Kit'**
  String get petStageChild;

  /// No description provided for @petStageTeen.
  ///
  /// In en, this message translates to:
  /// **'Scamp'**
  String get petStageTeen;

  /// No description provided for @petStageYouth.
  ///
  /// In en, this message translates to:
  /// **'Gale'**
  String get petStageYouth;

  /// No description provided for @petStageAdult.
  ///
  /// In en, this message translates to:
  /// **'Blaze'**
  String get petStageAdult;

  /// No description provided for @petGuideHatchLine.
  ///
  /// In en, this message translates to:
  /// **'Hatches at {kcal} kcal'**
  String petGuideHatchLine(String kcal);

  /// No description provided for @petGuideLevelKg.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg'**
  String petGuideLevelKg(String kg);

  /// No description provided for @petPackAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the animation pack?'**
  String get petPackAskTitle;

  /// No description provided for @petPackAskLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get petPackAskLater;

  /// No description provided for @petPackAskDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get petPackAskDownload;

  /// No description provided for @petPackDownload.
  ///
  /// In en, this message translates to:
  /// **'Download animations ({mb} MB)'**
  String petPackDownload(String mb);

  /// No description provided for @petPackDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading animations {percent}%'**
  String petPackDownloading(String percent);

  /// No description provided for @petPackRetry.
  ///
  /// In en, this message translates to:
  /// **'Download didn\'t finish — tap to retry'**
  String get petPackRetry;

  /// No description provided for @petSoundTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on animation sounds'**
  String get petSoundTurnOn;

  /// No description provided for @petSoundTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off animation sounds'**
  String get petSoundTurnOff;

  /// No description provided for @networkOffline.
  ///
  /// In en, this message translates to:
  /// **'No network connection. Enable Wi-Fi or mobile data and try again.'**
  String get networkOffline;

  /// No description provided for @networkConnection.
  ///
  /// In en, this message translates to:
  /// **'Cannot connect to the server. Check your network or proxy settings and try again.'**
  String get networkConnection;

  /// No description provided for @networkDns.
  ///
  /// In en, this message translates to:
  /// **'Cannot resolve the server address. Check your network or DNS settings and try again.'**
  String get networkDns;

  /// No description provided for @networkTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Check your connection and try again.'**
  String get networkTimeout;

  /// No description provided for @networkSecureConnection.
  ///
  /// In en, this message translates to:
  /// **'Cannot establish a secure connection. Check your device clock and network settings.'**
  String get networkSecureConnection;

  /// No description provided for @networkForbidden.
  ///
  /// In en, this message translates to:
  /// **'The server denied access (HTTP 403). Try again later or switch networks.'**
  String get networkForbidden;

  /// No description provided for @networkNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested resource was not found (HTTP 404). Try again later.'**
  String get networkNotFound;

  /// No description provided for @networkRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests (HTTP 429). Try again later.'**
  String get networkRateLimited;

  /// No description provided for @networkHttp.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error (HTTP {status}). Try again later.'**
  String networkHttp(String status);

  /// No description provided for @networkInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'The server response or update manifest is invalid. Try again later.'**
  String get networkInvalidResponse;

  /// No description provided for @networkIntegrity.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file failed verification. Download it again.'**
  String get networkIntegrity;

  /// No description provided for @networkStorage.
  ///
  /// In en, this message translates to:
  /// **'Cannot save the download. Check storage space and access permissions.'**
  String get networkStorage;

  /// No description provided for @networkStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage space. Free up space and try again.'**
  String get networkStorageFull;

  /// No description provided for @networkMissingDownload.
  ///
  /// In en, this message translates to:
  /// **'The download task is missing. Download it again.'**
  String get networkMissingDownload;

  /// No description provided for @networkNoReleases.
  ///
  /// In en, this message translates to:
  /// **'No updates are available.'**
  String get networkNoReleases;

  /// No description provided for @networkUnknown.
  ///
  /// In en, this message translates to:
  /// **'The operation failed for an unknown reason. Try again later.'**
  String get networkUnknown;

  /// No description provided for @networkWaiting.
  ///
  /// In en, this message translates to:
  /// **'Network disconnected. Waiting for connection.'**
  String get networkWaiting;

  /// No description provided for @networkDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String networkDownloadFailed(String error);

  /// No description provided for @volumeMl.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volumeMl;

  /// No description provided for @per100ml.
  ///
  /// In en, this message translates to:
  /// **'Per 100 ml'**
  String get per100ml;

  /// No description provided for @manualVolumeToggle.
  ///
  /// In en, this message translates to:
  /// **'Enter volume manually'**
  String get manualVolumeToggle;

  /// No description provided for @invalidVolumeValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid volume greater than 0'**
  String get invalidVolumeValue;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
