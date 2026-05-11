import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after Android & Kotlin
    id("dev.flutter.flutter-gradle-plugin")
}

// Load keystore properties from android/key.properties (not committed)
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}
val hasReleaseKeystore =
    (keystoreProperties["storeFile"] as String?)?.isNotBlank() == true &&
    rootProject.file(keystoreProperties["storeFile"] as String).exists()

android {
    namespace = "com.sober.synq"

    // Let Flutter supply these, but we’ll set the toolchains explicitly below
    compileSdk = flutter.compileSdkVersion
    //ndkVersion = "27.0.12077973"
    ndkVersion = "28.2.13676358"  // ADD THIS LINE
    compileOptions {
        // ✅ Required for flutter_local_notifications (and other Java 8+ APIs on older Android)
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true   // ✅ THIS is the key line
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.sober.synq"

        // Keep your min/target from Flutter, but ensure min >= 21 (desugaring supports < 24 fine)
        minSdk = maxOf(26, flutter.minSdkVersion)  // ✅ Changed 21 to 26
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName

        ndk {
            // Debug builds only need the host emulator ABI (x86_64).
            // Excluding armeabi-v7a avoids CMake file-lock issues on Windows
            // and significantly speeds up debug builds.
            abiFilters += listOf("arm64-v8a", "x86_64")
        }
    }

    signingConfigs {
        create("release") {
            val storeFilePath = keystoreProperties["storeFile"] as String?
            if (storeFilePath != null) {
                storeFile = file(storeFilePath)
                storePassword = keystoreProperties["storePassword"] as String?
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
            }
        }
    }

    buildTypes {
        release {
            // Use release keystore if provided; otherwise fall back to debug for dev builds.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}

// Run AFTER the Flutter Gradle plugin so our abiFilters win.
// x86_64 only = single CMake config run = no Windows file-lock contention.
// Change to listOf("arm64-v8a", "x86_64") when building for physical devices.
afterEvaluate {
    android.defaultConfig.ndk {
        abiFilters.clear()
        abiFilters.add("arm64-v8a")
    }
}

dependencies {
    // ✅ Add the desugaring library
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
