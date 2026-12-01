<div align="center">
  <a name="top"></a>
  <img src="./docs/readme/mark.png" width="72" height="72" alt="Fitness Plan emblem">
  <br>
  <img src="./assets/branding/readme-banner.svg" width="560" alt="Fitness Plan">
  <p><strong>Know what you eat. See how you train.</strong></p>
  <p>Plan your meals, log your training, and see how your body changes.<br>Raise Kaka during a cut, or use Yin-Yang Balance to see how intake and expenditure compare in maintenance.</p>
  <p><strong><a href="#download">Download for Android</a></strong> · <a href="#features">Features</a> · <a href="#goal-experiences">Goal experiences</a> · <a href="./README_ZN.md">简体中文</a></p>
  <p>
    <a href="https://github.com/obsexion/FitnessPlan/releases"><img src="https://img.shields.io/github/v/release/obsexion/FitnessPlan?include_prereleases&amp;style=flat-square&amp;color=0F6E6B" alt="Release"></a>
    <img src="https://img.shields.io/badge/platform-Android-0F6E6B?style=flat-square&amp;logo=android&amp;logoColor=white" alt="Platform: Android">
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-Personal%20Free%20%2F%20Commercial%20Paid-0F6E6B?style=flat-square" alt="License"></a>
    <a href="#local-data"><img src="https://img.shields.io/badge/Data-On%20device-0F6E6B?style=flat-square" alt="Data: On device"></a>
  </p>
  <p><a href="./docs/readme/product-en.png"><img src="./docs/readme/product-en.png" width="840" alt="Fitness Plan app screens in English: the food library, Today dashboard, and exercise library"></a></p>
</div>

## A clear view of today

Open **Today** to see how much you’ve eaten, how much water you’ve logged, and what you planned to train. Use the same view to log a meal or pick up a workout. As the days add up, return to your records to see how your routine has changed.

<a name="features"></a>

## Make the routine yours

**Plan and log meals.** Start with calorie and macro targets based on your profile. Choose from the built-in food library or add your own foods. Save a meal you make often as a preset and log it again without rebuilding it. Depending on your goal, you can use balanced targets, carb cycling, or carb tapering.

<p align="center">
  <a href="./docs/readme/food-en.png"><img src="./docs/readme/food-en.png" width="840" alt="Food screen with three tabs, left to right: Recent, Categories, and History"></a>
</p>

**Build a workout you can come back to.** Turn exercises into reusable plans, then record sets, reps, and loads as you train. Your workout history gives you a reference for the next session. On the current source, swiping an exercise away from Today skips it for that workout and keeps it in the template.

<p align="center">
  <a href="./docs/readme/train-en.png"><img src="./docs/readme/train-en.png" width="840" alt="Training screen with three tabs, left to right: Plans, Exercise library, and History"></a>
</p>

**See change over time.** Track weigh-ins, review weight trends and plateau hints, and keep body-fat estimates and steps alongside your training records. Android can read steps from Health Connect or the phone’s sensor. The iOS project includes HealthKit integration.

<a name="goal-experiences"></a>

## Two ways to follow your goal

<a name="kaka"></a>

### Cutting with Kaka

Kaka begins as an ink-painted egg. During a cut, the calorie deficit recorded from meals and steps feeds Kaka. As Kaka grows, each new silhouette gives that progress a shape you can recognize.

<p align="center">
  <a href="./docs/readme/kaka-en.png"><img src="./docs/readme/kaka-en.png" width="840" alt="Kaka’s six growth stages in reading order: Egg, Pup, Kit, Scamp, Gale, and Blaze"></a>
</p>

Available animation packs bring Kaka to life. The still artwork stays available offline.

### Maintenance with Yin-Yang Balance

Each eligible day’s calorie balance goes onto the scale. Deficits go on the left, surpluses on the right, and the beam tilts toward the side with the greater total. Days when intake and expenditure are close count as balanced days and contribute to your state of mind.

<p align="center">
  <a href="./docs/readme/balance-art-en.png"><img src="./docs/readme/balance-art-en.png" width="840" alt="Ink-painted Yin-Yang Balance with a crescent moon in the left pan and a red sun in the right pan"></a>
</p>

<details>
<summary>How growth and balance are calculated</summary>

- **Growth.** Kaka hatches at 1,000 kcal of recorded deficit. The app uses 7,700 kcal per kilogram of in-app growth equivalent. Pup through Gale each have nine levels. Blaze unlocks at 40 kg of cumulative equivalent.
- **Maintenance.** Days with at least two recorded meal types normally go on the scale. Daily intake is compared with TDEE plus step calories. A day counts as balanced within the greater of 150 kcal and 10% of TDEE. Balanced days contribute to the app’s state-of-mind progression.

</details>

<a name="local-data"></a>

## Your records stay with you

Meals, workouts, weigh-ins, and preferences are stored on your device. Fitness Plan requires no account. Export a backup file and import it when you need your records again.

The app supports English and Simplified Chinese, with Light and Graphite themes. Set separate reminders for workouts, meals, water, and weigh-ins.

<a name="download"></a>

## Download and install

**[GitHub Releases](https://github.com/obsexion/FitnessPlan/releases)** · [Gitee mirror](https://gitee.com/obsexionx/FitnessPlan/releases)

Most Android phones use the `android-arm64-v8a.apk` variant. Choose the universal `android.apk` variant if you’re unsure. Open the downloaded APK to install it. In-app updates offer Automatic, GitHub, and Gitee sources.

The screenshots show the current source. Keeping the template intact when skipping a workout exercise was added after the `v2.7.6` release tag.

## Where the project stands

**Available today.** Meal and water logging, nutrition targets, reusable workouts, body records, Kaka for cutting, and the maintenance balance.

**In development.** A dedicated bulking experience. The app already supports calorie and macro targets for bulking.

## Run from source

[![CI](https://github.com/obsexion/FitnessPlan/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/obsexion/FitnessPlan/actions/workflows/ci.yml)

Fitness Plan is built with Flutter. From the repository root, with an Android emulator or phone connected:

```sh
flutter pub get
flutter run
```

Run `flutter test` for the test suite. See the [maintainer setup guide](./docs/maintainers/setup.md) for SDK and Android toolchain requirements.

## Support

Share feedback or report a problem in [GitHub Issues](https://github.com/obsexion/FitnessPlan/issues). If you’d like to support the project, you can [donate via Alipay](./docs/donate.md).

## License

Personal, educational, and other non-commercial use is free under the [FitnessPlan license](./LICENSE). Commercial use requires a separate paid license from the copyright holder. [Commercial licensing contact](https://github.com/Gryvaen/FitnessPlan/issues).

[Back to top](#top)
