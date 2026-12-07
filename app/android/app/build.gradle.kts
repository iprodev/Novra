plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A release is signed with the key these name, when they are there: the
// release workflow sets them from the repository's secrets. Without them
// it is signed with this machine's debug key, which is a different key on
// every machine: such a build installs, but not over one signed otherwise.
val keystore: String? = System.getenv("NOVRA_KEYSTORE")

android {
    namespace = "io.github.iprodev.novra"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.iprodev.novra"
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
    // The engine, built from ../../mobile by gomobile (make android-engine).
    implementation(files("libs/novra.aar"))
}

flutter {
    source = "../.."
}
