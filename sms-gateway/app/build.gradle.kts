import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
}

val localKeyProps = rootProject.file("key.properties")
val sharedKeyProps = rootProject.file("../mobile-app/android/key.properties")
val keystoreProperties = Properties()
val activeKeyBaseDir = when {
    localKeyProps.exists() -> {
        keystoreProperties.load(FileInputStream(localKeyProps))
        projectDir
    }
    sharedKeyProps.exists() -> {
        keystoreProperties.load(FileInputStream(sharedKeyProps))
        rootProject.file("../mobile-app/android/app")
    }
    else -> projectDir
}
val hasReleaseKey = keystoreProperties.containsKey("storeFile") &&
    File(activeKeyBaseDir, keystoreProperties.getProperty("storeFile")).exists()

android {
    namespace = "com.aqoonle.smsgateway"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.aqoonle.smsgateway"
        minSdk = 26
        targetSdk = 35
        versionCode = 3
        versionName = "2.0.0"
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = File(activeKeyBaseDir, keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                enableV1Signing = true
                enableV2Signing = true
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isReturnDefaultValues = true
    }

    lint {
        checkReleaseBuilds = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.fragment:fragment-ktx:1.7.1")
    implementation("androidx.biometric:biometric:1.1.0")
    implementation("androidx.work:work-runtime-ktx:2.10.0")
    implementation("com.squareup.okhttp3:okhttp:4.12.0")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
