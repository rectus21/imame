import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}
val requiredKeystoreKeys = listOf("storePassword", "keyPassword", "keyAlias", "storeFile")
val missingKeystoreKeys = requiredKeystoreKeys.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
val hasReleaseKeystore = keystorePropertiesFile.exists() && missingKeystoreKeys.isEmpty()

// Escape hatch: -PallowDebugSigning=true (or env ALLOW_DEBUG_SIGNING=true) lets a release
// build be signed with the DEBUG key. Never upload such a build to Play Console.
val allowDebugSigning: Boolean =
    (project.findProperty("allowDebugSigning") as String?)?.toBoolean()
        ?: System.getenv("ALLOW_DEBUG_SIGNING")?.toBoolean()
        ?: false

android {
    namespace = "com.rectus.tesbih_3d"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.rectus.tesbih_3d"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

// Fail loudly if a release artifact is requested without a real release key.
// (The debug fallback above only keeps configuration working for debug builds.)
gradle.taskGraph.whenReady {
    val releaseSigningTaskPattern = Regex("^(assemble|bundle|package|sign|validateSigning).*Release.*")
    val needsReleaseSigning = allTasks.any { task ->
        task.project == project && releaseSigningTaskPattern.matches(task.name)
    }
    if (needsReleaseSigning && !hasReleaseKeystore) {
        if (allowDebugSigning) {
            logger.warn(
                "WARNING: Release build is being signed with the DEBUG key " +
                    "(allowDebugSigning enabled). Do NOT upload this build to Play Console."
            )
        } else {
            throw GradleException(
                "Release signing is not configured: android/key.properties is missing or " +
                    "lacks required fields (${missingKeystoreKeys.joinToString()}). " +
                    "Copy android/key.properties.example to android/key.properties and fill it in. " +
                    "To intentionally build with the debug key (local testing only), pass " +
                    "-PallowDebugSigning=true (flutter: --android-project-arg allowDebugSigning=true) " +
                    "or set env ALLOW_DEBUG_SIGNING=true."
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
