import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesFile = rootProject.file("key.properties")
val signingProperties = Properties()
if (signingPropertiesFile.exists()) {
    signingPropertiesFile.inputStream().use { stream -> signingProperties.load(stream) }
}

val signingKeys = listOf(
    "storePassword",
    "keyPassword",
    "keyAlias",
    "storeFile",
)
val releaseSigningConfigured = signingPropertiesFile.exists() &&
    signingKeys.all { !signingProperties.getProperty(it).isNullOrBlank() }
if (signingPropertiesFile.exists() && !releaseSigningConfigured) {
    throw GradleException(
        "android/key.properties is incomplete. Configure all four Android signing properties.",
    )
}
val ciDebugReleaseSigningEnabled =
    System.getenv("CI_DEBUG_RELEASE_SIGNING") == "true"

android {
    namespace = "com.danisyam095.gps_cam"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.danisyam095.gps_cam"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningConfigured) {
            create("release") {
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
                storePassword = signingProperties.getProperty("storePassword")
                storeFile = file(signingProperties.getProperty("storeFile"))
            }
        }
    }

    buildTypes {
        release {
            if (releaseSigningConfigured) {
                signingConfig = signingConfigs.getByName("release")
            } else if (ciDebugReleaseSigningEnabled) {
                // CI-only signing proves the release build graph; never publish this key.
                signingConfig = signingConfigs.getByName("debug")
            } else {
                throw GradleException(
                    "Release signing is not configured. Add android/key.properties and the persistent upload keystore.",
                )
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
