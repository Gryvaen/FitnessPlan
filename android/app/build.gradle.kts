import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.fitnessplan.fitness_plan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.fitnessplan.fitness_plan"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // health plugin requires API 26+
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                // Local `flutter run --release` without key.properties.
                // GitHub / distribution builds must provide android/key.properties.
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// debug / profile 版直接带上全部动画包（tool/pet_clips.py 生成的
// build/pet_packs/），本地调试不用再下载或 adb 推送。放在 APK 的
// flutter_assets/assets/pet_packs/ 下，Dart 端用 rootBundle 读得到，见
// PetPackRepository。release 版不带，仍然按需下载。
val petPacksDir = rootProject.file("../build/pet_packs")
val petPacksDevAssets = layout.buildDirectory.dir("petPacksDevAssets").get().asFile
val copyPetPacksDev = tasks.register<Sync>("copyPetPacksDev") {
    from(petPacksDir) {
        include("*.webp", "*.m4a")
    }
    into(petPacksDevAssets.resolve("flutter_assets/assets/pet_packs"))
}
android.sourceSets.getByName("debug").assets.srcDir(petPacksDevAssets)
android.sourceSets.maybeCreate("profile").assets.srcDir(petPacksDevAssets)
tasks.configureEach {
    if (name == "mergeDebugAssets" || name == "mergeProfileAssets") {
        dependsOn(copyPetPacksDev)
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    testImplementation("junit:junit:4.13.2")
}
