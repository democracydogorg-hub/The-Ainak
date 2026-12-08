plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "in.theainak.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "in.theainak.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = 38
        versionName = "3.5.0"

    }

    signingConfigs {
        create("ainak") {
            // same key as The Ainak v2.0 APK, so updates install over the old app
            val ks = file("../../theainak.keystore")
            if (ks.exists()) {
                storeFile = ks
                storePassword = System.getenv("AINAK_KS_PASS") ?: "theainak123"
                keyAlias = "theainak"
                keyPassword = System.getenv("AINAK_KEY_PASS") ?: "theainak123"
            }
        }
    }

    androidResources {
        // keep every resource (some ROM installers dislike aggressive stripping)
        ignoreAssetsPattern = null
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true   // libs are extracted at install time
        }
    }

    buildTypes {
        release {
            signingConfig = if (file("../../theainak.keystore").exists())
                signingConfigs.getByName("ainak") else signingConfigs.getByName("debug")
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
