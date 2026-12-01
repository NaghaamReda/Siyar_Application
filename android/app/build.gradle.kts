import java.io.FileInputStream
import java.util.Properties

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
    namespace = "com.siyar.alsahaba.siyar_al_sahaba"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.siyar.alsahaba.siyar_al_sahaba"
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
        val keystorePropertiesFile = rootProject.file("key.properties")
        val keystoreProperties = Properties()
        if (keystorePropertiesFile.exists()) {
            keystoreProperties.load(FileInputStream(keystorePropertiesFile))
        }

        val propStoreFile = keystoreProperties.getProperty("storeFile")
        val resolvedPath = if (propStoreFile != null) {
            val appFile = file(propStoreFile)
            if (appFile.exists()) appFile.absolutePath else rootProject.file("app/$propStoreFile").absolutePath
        } else null

        val keystorePath = System.getenv("ANDROID_KEYSTORE_PATH")
            ?: (project.findProperty("KEYSTORE_PATH") as? String)
            ?: resolvedPath
        val keystorePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
            ?: (project.findProperty("KEYSTORE_PASSWORD") as? String)
            ?: keystoreProperties.getProperty("storePassword")
        val keyAlias = System.getenv("ANDROID_KEY_ALIAS")
            ?: (project.findProperty("KEY_ALIAS") as? String)
            ?: keystoreProperties.getProperty("keyAlias")
        val keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            ?: (project.findProperty("KEY_PASSWORD") as? String)
            ?: keystoreProperties.getProperty("keyPassword")

        if (keystorePath != null && keystorePassword != null && keyAlias != null && keyPassword != null && file(keystorePath).exists()) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = keystorePassword
                this.keyAlias = keyAlias
                this.keyPassword = keyPassword
            }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            val releaseSigning = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            signingConfig = releaseSigning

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
