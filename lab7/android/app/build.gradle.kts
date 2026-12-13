plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.parceltracker.parcel_tracker"
    compileSdk = flutter.compileSdkVersion
    // Локально — вже встановлений NDK 30 замість flutter.ndkVersion (28.2);
    // у CI (змінна CI=true на GitHub Actions) — стандартна версія Flutter.
    ndkVersion = if (System.getenv("CI") == "true") flutter.ndkVersion else "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.parceltracker.parcel_tracker"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Лабораторна №7: дві конфігурації застосунку (Flutter Flavors / Gradle Product Flavors).
    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            versionNameSuffix = "-dev"
            manifestPlaceholders["appName"] = "ParcelTrack Dev"
            // Окремий applicationId (".dev") дав би змогу ставити dev і prod поруч,
            // але потребує реєстрації ще однієї Android-програми у Firebase.
            // Тому обидва flavors використовують спільний Firebase-проєкт і той самий id.
        }
        create("prod") {
            dimension = "environment"
            manifestPlaceholders["appName"] = "ParcelTrack"
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
