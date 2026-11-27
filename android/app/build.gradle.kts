import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clé de publication : android/key.properties (jamais suivi par Git) pointe
// vers le keystore, rangé hors du dépôt. Sans ce fichier (autre poste,
// intégration continue), la version « release » reste signée en débogage.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasReleaseKey = keyProperties.getProperty("storeFile") != null

// Version « site » (D-68) : sans le service d'écoute des notifications, que
// Play Protect bloque hors Play Store. Voir tool/build_site_apk.sh.
val siteBuild = (project.findProperty("pandigoSite") as String?) == "true"

android {
    namespace = "com.pandigo.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Exigé par flutter_local_notifications (notifications programmées).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.pandigo.app"
        // Android 8.0 minimum (DECISIONS_LOG D-05).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    if (siteBuild) {
        sourceSets.getByName("release").manifest.srcFile("src/site/AndroidManifest.xml")
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(
                if (hasReleaseKey) "release" else "debug",
            )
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
    // Thèmes Theme.AppCompat.* de la fenêtre, exigés par local_auth (ADR-0012).
    implementation("androidx.appcompat:appcompat:1.7.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
