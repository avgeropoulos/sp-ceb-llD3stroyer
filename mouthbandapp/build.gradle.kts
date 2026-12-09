import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.mouthband"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.mouthband"
        minSdk = 24
        targetSdk = 35
        // Every CI build gets a higher version number, so Android installs it as an update.
        val build = System.getenv("GITHUB_RUN_NUMBER")?.toIntOrNull() ?: 1
        versionCode = build
        versionName = "1.$build"
    }

    // A fixed key kept in the repository. Android only installs an update over the app if it is
    // signed with the same key, and the default debug key is different on every CI machine.
    // The key is not secret: it only keeps updates installable.
    signingConfigs {
        create("mouthband") {
            storeFile = file("signing/mouthband.jks")
            storePassword = "mouthband"
            keyAlias = "mouthband"
            keyPassword = "mouthband"
        }
    }

    buildTypes {
        debug { signingConfig = signingConfigs.getByName("mouthband") }
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("mouthband")
        }
    }

    // The app is the Mouth Band web app (../mouthband), served to a WebView from the APK.
    sourceSets["main"].assets.srcDirs("../mouthband")
    androidResources { ignoreAssetsPattern = "!README.md:!test:!tools:!.*" }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    compilerOptions { jvmTarget.set(JvmTarget.JVM_17) }
}
