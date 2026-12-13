plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// frk release signing (opt-in): only `frk release` sets FRK_RELEASE_SIGNING=1 and
// the FRK_ANDROID_* values from ~/.config/flutter-release/orbit-guard/android-signing.env.
// Every other build uses the debug key.
val frkReleaseSigning = providers.environmentVariable("FRK_RELEASE_SIGNING").orNull == "1"
fun frkSigningValue(name: String): String =
    providers.environmentVariable(name).orNull?.takeIf { it.isNotBlank() }
        ?: throw GradleException("FRK_RELEASE_SIGNING=1 but $name is not set. Release with `frk release`.")

android {
    namespace = "com.repasscloud.orbitguard"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.repasscloud.orbitguard"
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

    signingConfigs {
        if (frkReleaseSigning) {
            create("release") {
                storeFile = file(frkSigningValue("FRK_ANDROID_KEYSTORE"))
                storePassword = frkSigningValue("FRK_ANDROID_STORE_PASSWORD")
                keyAlias = frkSigningValue("FRK_ANDROID_KEY_ALIAS")
                keyPassword = frkSigningValue("FRK_ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (frkReleaseSigning) "release" else "debug")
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
