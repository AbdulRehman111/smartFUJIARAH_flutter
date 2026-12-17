import java.io.FileInputStream
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
//    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

// --------------------------------------------------
// Signing configuration
// --------------------------------------------------

val keystoreProperties = Properties()

val keystorePropertiesFile =
    rootProject.file("key.properties")

if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use {
        keystoreProperties.load(it)
    }
}

// --------------------------------------------------
// Android configuration
// --------------------------------------------------

android {
    namespace = "gov.ae.fujmun.smartfujairah"

    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    // Java 17
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    // Kotlin compiler configuration
    kotlin {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
    }

    // --------------------------------------------------
    // Default configuration
    // --------------------------------------------------

    defaultConfig {
        applicationId = "gov.ae.fujmun.smartfujairah"

        minSdk = flutter.minSdkVersion
        targetSdk = 37

        versionCode = flutter.versionCode
        versionName = flutter.versionName


         buildConfigField(
            "String",
            "NGENIUS_BASE_URL",
            "\"${project.findProperty("NGENIUS_BASE_URL") ?: ""}\""
        )

        buildConfigField(
            "String",
            "NGENIUS_CHANNEL",
            "\"${project.findProperty("NGENIUS_CHANNEL") ?: ""}\""
        )
    }

    // --------------------------------------------------
    // Signing configurations
    // --------------------------------------------------

    signingConfigs {
        create("release") {
            keyAlias =
                keystoreProperties.getProperty("keyAlias")

            keyPassword =
                keystoreProperties.getProperty("keyPassword")

            storePassword =
                keystoreProperties.getProperty("storePassword")

            storeFile = file(
                keystoreProperties.getProperty("storeFile")
            )
        }
    }

    // --------------------------------------------------
    // Build types
    // --------------------------------------------------


buildTypes {
    debug {
        signingConfig =
            signingConfigs.getByName("debug")
    }

    release {
        signingConfig =
            signingConfigs.getByName("release")

        // Enable R8 code shrinking, optimization, and obfuscation.
        isMinifyEnabled = true

        // Remove unused Android resources.
        isShrinkResources = true

        // Apply the default optimized ProGuard rules and project-specific rules.
        proguardFiles(
            getDefaultProguardFile("proguard-android-optimize.txt"),
            "proguard-rules.pro"
        )
    }
}


    // --------------------------------------------------
    // Build features
    // --------------------------------------------------

    buildFeatures {
        buildConfig = true
    }
}

// --------------------------------------------------
// Repositories
// --------------------------------------------------

repositories {
    google()
    mavenCentral()

    maven {
        url = uri("https://jitpack.io")
    }

    /*
     * Microsoft Agents Client SDK
     *
     * SDK files are located in:
     * android/app/libs/
     */
    flatDir {
        dirs("libs")
    }
}

// --------------------------------------------------
// Dependencies
// --------------------------------------------------

dependencies {

    // -----------------------------------------------
    // Core library desugaring
    // -----------------------------------------------

    coreLibraryDesugaring(
        "com.android.tools:desugar_jdk_libs:2.1.4"
    )

    // -----------------------------------------------
    // AndroidX
    // -----------------------------------------------

    implementation(
        "androidx.appcompat:appcompat:1.6.1"
    )

    // -----------------------------------------------
    // Ktor
    // -----------------------------------------------

    implementation(
        "io.ktor:ktor-client-okhttp:2.3.2"
    )

    implementation(
        "io.ktor:ktor-client-content-negotiation:2.3.2"
    )

    implementation(
        "io.ktor:ktor-serialization-kotlinx-json:2.3.2"
    )

    // -----------------------------------------------
    // Microsoft Azure Speech SDK
    // -----------------------------------------------

    implementation(
        "com.microsoft.cognitiveservices.speech:client-sdk:1.41.1"
    )

    // -----------------------------------------------
    // Gson
    // -----------------------------------------------

    implementation(
        "com.google.code.gson:gson:2.10.1"
    )

    // -----------------------------------------------
    // Adaptive Cards
    // -----------------------------------------------

    implementation(
        "io.adaptivecards:adaptivecards-android:3.6.1"
    )

    // -----------------------------------------------
    // N-Genius Payment SDK
    // -----------------------------------------------

    implementation(
        "com.github.network-international.payment-sdk-android:payment-sdk-core:4.0.5"
    )

    implementation(
        "com.github.network-international.payment-sdk-android:payment-sdk:4.0.5"
    )

    // -----------------------------------------------
    // OkHttp
    // -----------------------------------------------

    implementation(
        "com.squareup.okhttp3:okhttp:4.12.0"
    )
    
    implementation(
        "com.google.android.play:integrity:1.6.0"
    )
}

// --------------------------------------------------
// Flutter
// --------------------------------------------------

flutter {
    source = "../.."
}