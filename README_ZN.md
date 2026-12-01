<div align="center">
  <a name="top"></a>
  <img src="./docs/readme/mark.png" width="72" height="72" alt="Fitness Plan 标志">
  <br>
  <img src="./assets/branding/readme-banner.svg" width="560" alt="Fitness Plan">
  <p><strong>吃得明白，练得有数。</strong></p>
  <p>规划饮食，记录训练，看见身体一点点变化。<br>减脂时养成卡卡，维持时用阴阳天秤看每天的摄入与消耗有多接近。</p>
  <p><strong><a href="#download">下载 Android 版</a></strong> · <a href="#features">了解功能</a> · <a href="#goal-experiences">目标体验</a> · <a href="./README.md">English</a></p>
  <p>
    <a href="https://github.com/obsexion/FitnessPlan/releases"><img src="https://img.shields.io/github/v/release/obsexion/FitnessPlan?include_prereleases&amp;style=flat-square&amp;color=0F6E6B" alt="Release"></a>
    <img src="https://img.shields.io/badge/platform-Android-0F6E6B?style=flat-square&amp;logo=android&amp;logoColor=white" alt="Platform: Android">
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-Personal%20Free%20%2F%20Commercial%20Paid-0F6E6B?style=flat-square" alt="License"></a>
    <a href="#local-data"><img src="https://img.shields.io/badge/Data-On%20device-0F6E6B?style=flat-square" alt="Data: On device"></a>
  </p>
  <p><a href="./docs/readme/product-zh.png"><img src="./docs/readme/product-zh.png" width="840" alt="Fitness Plan 中文界面，从左到右为食材库、今日概览和训练动作库"></a></p>
</div>

## 今天练什么，吃得怎么样

打开「今日」，就能看到已经吃了多少、喝了多少水、原本打算练什么。记下一餐，或者接着完成刚才的训练，都从这里开始。过些日子再翻看记录，就能看出自己的节奏是怎么变的。

<a name="features"></a>

## 按自己的节奏来

**给饮食做个计划。** 根据档案估算热量和三大营养素目标，从内置食材库选食材，或添加自己的食材。把常吃的一餐存成预设，下次直接记下来。可按目标选择均衡、碳水循环或碳水递减方案。

<p align="center">
  <a href="./docs/readme/food-zh.png"><img src="./docs/readme/food-zh.png" width="840" alt="食材页三个标签，从左到右：最近、分类、历史"></a>
</p>

**把常练的动作留成计划。** 用动作库整理出能反复使用的训练计划，边练边记组数、次数和重量。下次训练时，可以回看上一次的记录。当前源码支持在「今日训练」左滑跳过某个动作，模板里仍保留它。

<p align="center">
  <a href="./docs/readme/train-zh.png"><img src="./docs/readme/train-zh.png" width="840" alt="训练页三个标签，从左到右：计划、动作库、历史"></a>
</p>

**回看身体的变化。** 记录体重，查看趋势和平台期提示，也能回顾体脂估算、步数与训练历史。Android 可以通过 Health Connect 或手机计步传感器记录步数，iOS 工程包含 HealthKit 集成。

<a name="goal-experiences"></a>

## 两种目标，两种体验

<a name="kaka"></a>

### 减脂时，养成卡卡

卡卡最初是水墨画里的一颗蛋。减脂时，饮食和步数记录带来的热量缺口会变成它的口粮。过一段时间再回来看，卡卡已经换了一副模样。日常记录里的变化，也就有了看得见的样子。

<p align="center">
  <a href="./docs/readme/kaka-zh.png"><img src="./docs/readme/kaka-zh.png" width="840" alt="卡卡的六个成长阶段，按从左到右、从上到下排列：蛋、团子、奶狐、野崽、疾风、火尾"></a>
</p>

已提供的动画包可以按需下载，离线也能看静态形象。

### 维持时，看看阴阳天秤

符合条件的每日热量盈亏会上秤。亏空放左盘，盈余放右盘，横梁向累计数值较大的一侧倾斜。摄入和消耗接近的日子计为平衡日，平衡日越多，心境就会逐步提升。

<p align="center">
  <a href="./docs/readme/balance.png"><img src="./docs/readme/balance.png" width="840" alt="水墨阴阳天秤，左盘托新月，右盘托赭日"></a>
</p>

<details>
<summary>成长与平衡日如何计算</summary>

- **成长。** 累计记录 1,000 kcal 热量缺口时破壳。应用内按每 7,700 kcal 折算 1 kg 的成长进度。团子至疾风各有 9 级，累计折算达到 40 kg 时解锁火尾。
- **维持。** 通常当天记录至少两类餐次才会上秤。每日摄入与 TDEE 加步数消耗比较，差值落在 TDEE 的 10% 或 150 kcal 两者取较大的范围内，即计为平衡日。平衡日累积计入心境。

</details>

<a name="local-data"></a>

## 记录留在自己的设备上

饮食、训练、称重和偏好保存在本机，无需账号。可以把数据导出成备份文件，需要时再导入。

界面支持简体中文和英文，提供简约白和石墨黑主题。训练、饮食、饮水和称重可以分别设置提醒。

<a name="download"></a>

## 下载与安装

**[GitHub Releases](https://github.com/obsexion/FitnessPlan/releases)** · [Gitee 镜像](https://gitee.com/obsexionx/FitnessPlan/releases)

大多数 Android 手机可以选 `android-arm64-v8a.apk` 版本。不确定设备架构时，选通用的 `android.apk` 版本。下载后打开 APK 安装。应用内更新支持自动、GitHub 与 Gitee 源。

截图来自当前源码。跳过训练动作时保留模板的行为是在 `v2.7.6` 发布标签之后加入的。

## 项目进展

**已经可用。** 饮食与饮水记录、营养目标、训练计划、身体记录、减脂养成和维持天秤。

**仍在开发。** 增肌的专属玩法。应用已经支持设置增肌热量和三大营养素目标。

## 从源码运行

[![CI](https://github.com/obsexion/FitnessPlan/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/obsexion/FitnessPlan/actions/workflows/ci.yml)

Fitness Plan 使用 Flutter 开发。连接 Android 模拟器或手机后，在仓库根目录运行：

```sh
flutter pub get
flutter run
```

测试使用 `flutter test`。SDK 和 Android 工具链要求见[开发环境说明](./docs/maintainers/setup.md)。

## 支持项目

欢迎在 [GitHub Issues](https://github.com/obsexion/FitnessPlan/issues) 反馈问题。也可以[通过支付宝赞助](./docs/donate.md)。

## 许可证

根据 [FitnessPlan 许可证](./LICENSE)，个人、教育和其他非商业用途免费。商业使用需向版权所有者另行购买授权。[商业授权联系入口](https://github.com/Gryvaen/FitnessPlan/issues)。

[回到顶部](#top)
