plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.daddycarwash.customer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.daddycarwash.customer"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Newer AGP disables generated resource values by default; the flavor
    // app_name strings below need them.
    buildFeatures {
        resValues = true
    }

    // Three environments, three application IDs, so all three can sit on one
    // device at once. A tester who cannot install staging alongside production
    // ends up testing production.
    flavorDimensions += "environment"

    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "DCW Dev")
        }
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
            resValue("string", "app_name", "DCW Staging")
        }
        create("prod") {
            dimension = "environment"
            resValue("string", "app_name", "Daddy Car Wash")
        }
    }

    buildTypes {
        release {
            // Debug keys for now so `flutter run --release` works. Real signing
            // arrives with store distribution; see DECISIONS.md D034.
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
