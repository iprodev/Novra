plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A build is signed with the key these name, when they are there:
// scripts/android-release.sh sets them, for a release from the project's
// key and for every other build from a key it makes for that build. A
// build made without that script is signed with this machine's debug key.
val keystore: String? = System.getenv("NOVRA_KEYSTORE")

android {
    namespace = "app.iprodev.novra"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.iprodev.novra"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!keystore.isNullOrEmpty()) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("NOVRA_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("NOVRA_KEY_ALIAS")
                keyPassword = System.getenv("NOVRA_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keystore.isNullOrEmpty()) "debug" else "release")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // The engine: package mobile of the core, bound by gomobile (make android-engine).
    implementation(files("libs/novra.aar"))
    // QR codes read with the camera, and in pictures: ZXing's screen and
    // reader (Apache-2.0), which bring ZXing's core along.
    implementation("com.journeyapps:zxing-android-embedded:4.3.0")
    // Chrome's network stack, built into the app (Cronet, BSD-3-Clause
    // with its dependencies' licences): the XHTTP ways that need nothing
    // a browser would not do make their requests with it (Chrome.kt).
    implementation("org.chromium.net:cronet-bundled:500.1.0")
}

flutter {
    source = "../.."
}
