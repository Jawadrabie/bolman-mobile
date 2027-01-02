plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// google-services.json is private, so push is optional: without the file the app
// still builds, which is what demo mode and CI rely on.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.example.bolman_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.1.12297006"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.bolman_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Real Android devices are arm64-v8a (modern) or armeabi-v7a (older/32-bit).
            // x86/x86_64 are emulator-only architectures — dropping them from the
            // release APK removes a large chunk of duplicated native libraries
            // (Flutter engine, Firebase, CameraX/MLKit) without affecting any real device.
            ndk {
                abiFilters += listOf("armeabi-v7a", "arm64-v8a")
            }
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    bundle {
        // The app language is chosen inside the app and can differ from the
        // phone's, so an app bundle must ship every language to every device.
        language {
            enableSplit = false
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
    }
}

dependencies {
    implementation(project(":boardingpass"))
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    // 16KB page-size compatible CameraX (replaces older transitive versions from mobile_scanner)
    implementation("androidx.camera:camera-core:1.5.3")
    implementation("androidx.camera:camera-camera2:1.5.3")
    implementation("androidx.camera:camera-lifecycle:1.5.3")
}

configurations.all {
    resolutionStrategy {
        force(
            "androidx.camera:camera-core:1.5.3",
            "androidx.camera:camera-camera2:1.5.3",
            "androidx.camera:camera-lifecycle:1.5.3",
        )
    }
}

flutter {
    source = "../.."
}
