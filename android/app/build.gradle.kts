import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // google-services.json is gitignored: CI writes it from GOOGLE_SERVICES_JSON
    // (scripts/ci-prepare-play-deploy.sh); locally, download it from the Firebase console.
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing reads android/key.properties (gitignored). When it is
// missing, release builds fall back to the debug keys so local builds keep working.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// App Links host (manifest placeholder). Read from the same .env the app loads, so the
// verified host and the links the app accepts never diverge. The build fails without it.
// Normalized like Environment.normalizeDeeplinkHost: quotes, comment, spaces and case
// would otherwise reach the manifest and break the App Link verification silently.
fun deeplinkHostFromEnvFile(): String {
    val envFile = rootProject.file("../.env")
    check(envFile.exists()) { ".env not found: copy .env.example to .env and set DEEPLINK_HOST" }
    val raw = envFile.readLines()
        .map { it.trim().removePrefix("export ").trim() }
        .firstOrNull { it.startsWith("DEEPLINK_HOST=") }
        ?.substringAfter("=")
        ?.trim()
        ?: ""
    val quote = raw.firstOrNull()?.takeIf { it == '"' || it == '\'' }
    val unquoted = if (quote != null) {
        raw.drop(1).substringBefore(quote)
    } else {
        raw.substringBefore(" #").substringBefore("\t#")
    }
    val host = unquoted.trim().lowercase()
    check(host.isNotEmpty()) { "DEEPLINK_HOST is missing or empty in .env" }
    check(!Regex("[/:\\s]").containsMatchIn(host)) {
        "DEEPLINK_HOST must be only the host (e.g. www.vanep.com.br), " +
            "without scheme, port, slash or spaces. Got \"$raw\"."
    }
    return host
}

android {
    namespace = "com.vanep.vanep_mobile"
    // Required by flutter_local_notifications 23; Flutter 3.50 defaults to 36.
    // TODO: go back to flutter.compileSdkVersion once Flutter defaults to 37+.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.vanep.vanep_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["deeplinkHost"] = deeplinkHostFromEnvFile()
    }

    // Both install side by side. Every Android build needs --flavor; iOS has no schemes for it.
    flavorDimensions += "environment"

    productFlavors {
        create("production") {
            dimension = "environment"
            manifestPlaceholders["appName"] = "Vanep"
        }
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
            manifestPlaceholders["appName"] = "Vanep Staging"
        }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
