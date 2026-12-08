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
            // ONE key for every build from v3.5.0 on, so each new APK installs
            // over the previous one without uninstalling (and without losing
            // data). The key file is never committed: the build machine puts it
            // in the repo root (CI: from the KEYSTORE_B64 secret).
            val ks = file("../../theainak.keystore")
            if (ks.exists()) {
                storeFile = ks
                // a JKS is written by keytool; a .keystore from Android Studio
                // is a PKCS12, and Gradle has to be told which one it is.
                storeType = run {
                    // 0xFEEDFEED marks a JKS; anything else (0x3082...) is a PKCS12
                    val b = ks.readBytes()
                    if (b.size > 4 && b[0] == 0xFE.toByte() && b[1] == 0xED.toByte() &&
                        b[2] == 0xFE.toByte() && b[3] == 0xED.toByte()) "JKS" else "PKCS12"
                }
                storePassword = System.getenv("AINAK_KS_PASS") ?: "theainak123"
                keyAlias = System.getenv("AINAK_KEY_ALIAS") ?: "theainak"
                keyPassword = System.getenv("AINAK_KEY_PASS") ?: "theainak123"
            }
        }
    }

    lint {
        // AGP 9's release lint crashes while parsing third-party plugin sources
        // (CommentDetector / JavaDocParser NoSuchMethodError in image_picker).
        // It is a lint bug, not a code problem: the app is checked by
        // `flutter analyze` and the 41 tests in test/ instead.
        checkReleaseBuilds = false
        abortOnError = false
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
