import java.util.Properties
import java.io.FileInputStream
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// CI (workflow Release AAB): clave de subida desde variables de entorno.
val ciKeystoreFile = System.getenv("NUTRIAI_KEYSTORE_PATH")
    ?.takeIf { it.isNotBlank() }
    ?.let { file(it) }
val hasReleaseSigning = ciKeystoreFile != null || keystorePropertiesFile.exists()

// Con NUTRIAI_REQUIRE_RELEASE_SIGNING=true, la build falla antes que firmar con la clave debug.
if (System.getenv("NUTRIAI_REQUIRE_RELEASE_SIGNING") == "true" && !hasReleaseSigning) {
    throw GradleException(
        "Release signing required: set NUTRIAI_KEYSTORE_PATH or add android/key.properties."
    )
}

android {
    namespace = "com.dfdevstudio.nutriai"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    if (hasReleaseSigning) {
        signingConfigs {
            create("release") {
                if (ciKeystoreFile != null) {
                    storeFile = ciKeystoreFile
                    storePassword = System.getenv("NUTRIAI_KEYSTORE_PASSWORD")
                    keyAlias = System.getenv("NUTRIAI_KEY_ALIAS")
                    keyPassword = System.getenv("NUTRIAI_KEY_PASSWORD")
                } else {
                    keyAlias = keystoreProperties["keyAlias"] as String
                    keyPassword = keystoreProperties["keyPassword"] as String
                    storeFile = file(keystoreProperties["storeFile"] as String)
                    storePassword = keystoreProperties["storePassword"] as String
                }
            }
        }
    }

    defaultConfig {
        applicationId = "com.dfdevstudio.nutriai"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        debug {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        release {
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
