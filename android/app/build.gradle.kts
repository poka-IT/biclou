import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Store builds sign with the upload key described in android/key.properties
// (gitignored, see docs/publication.md). The passwords may stay out of the file:
// BICLOU_UPLOAD_KEY_PASSWORD then provides both. Without the file, release
// builds keep the debug key, as before.
val uploadKeyFile = rootProject.file("key.properties")
val uploadKey = Properties().apply {
    if (uploadKeyFile.exists()) uploadKeyFile.inputStream().use { load(it) }
}
fun uploadKeySecret(name: String): String? =
    uploadKey.getProperty(name) ?: System.getenv("BICLOU_UPLOAD_KEY_PASSWORD")

// GitHub APK releases pass --dart-define=BICLOU_SELF_UPDATE=true. Only those
// builds merge REQUEST_INSTALL_PACKAGES and the updater FileProvider, keeping
// Google Play and F-Droid builds free of install permissions.
val selfUpdateEnabled: Boolean = run {
    val encoded = project.findProperty("dart-defines")?.toString().orEmpty()
    encoded.split(",").any { token ->
        if (token.isBlank()) {
            false
        } else {
            val decoded = try {
                String(Base64.getDecoder().decode(token), Charsets.UTF_8)
            } catch (_: IllegalArgumentException) {
                ""
            }
            decoded == "BICLOU_SELF_UPDATE=true"
        }
    }
}

android {
    namespace = "legal.p2p.biclou"
    // flutter_local_notifications 23 compiles against Android 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications needs java.time on old Android.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "legal.p2p.biclou"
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
        if (uploadKeyFile.exists()) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKeySecret("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKeySecret("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            val signingKey = if (uploadKeyFile.exists()) "upload" else "debug"
            signingConfig = signingConfigs.getByName(signingKey)
        }
    }

    if (selfUpdateEnabled) {
        sourceSets.getByName("main") {
            res.directories.add("src/selfUpdate/res")
        }
    }
}

if (selfUpdateEnabled) {
    androidComponents {
        onVariants { variant ->
            variant.sources.manifests.addStaticManifestFile("src/selfUpdate/AndroidManifest.xml")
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
