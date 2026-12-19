import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// Iliad Heroes: the same game as ../iliad, in third person and played with a game controller.
// Everything but this file comes from ../iliad (sourceSets below).
// CI stamps every build: the run number is the version code the in-app updater compares, and the
// release it publishes to is where the app looks for the next one.
val buildNumber = System.getenv("GITHUB_RUN_NUMBER")?.toIntOrNull() ?: 1
val repository = System.getenv("GITHUB_REPOSITORY").orEmpty()
val branch = System.getenv("GITHUB_REF_NAME").orEmpty()
val updateManifestUrl =
    if (repository.isNotEmpty() && branch.isNotEmpty() && System.getenv("GITHUB_EVENT_NAME") != "pull_request") {
        "https://github.com/$repository/releases/download/latest-$branch/iliad-heroes-update.json"
    } else {
        ""
    }

android {
    namespace = "com.iliad"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.avgeropoulos.iliad.heroes"
        minSdk = 24
        targetSdk = 35
        versionCode = buildNumber
        versionName = "1.$buildNumber"
        resValue("string", "app_name", "Iliad Heroes")
        // first: Odysseus' and Achilles' own eyes (game/view.js); third: over the shoulder.
        resValue("string", "view_mode", "third")
        resValue("string", "update_manifest_url", updateManifestUrl)
        resValue("color", "icon_bg", "#16121C")
        resValue("color", "icon_ring", "#C9973F")
    }

    sourceSets {
        getByName("main") {
            manifest.srcFile("../iliad/src/main/AndroidManifest.xml")
            java.srcDirs("../iliad/src/main/java")
            res.srcDirs("../iliad/src/main/res")
            assets.srcDirs("../iliad/src/main/assets")
        }
    }

    buildFeatures {
        resValues = true
    }

    signingConfigs {
        // One fixed key for every build, so a new APK installs over the old one (keeping your
        // progress). A convenience key for this hobby project, checked in on purpose; use a private
        // key for any store release.
        create("stable") {
            storeFile = file("../iliad/signing.keystore")
            storePassword = "iliadgame"
            keyAlias = "iliad"
            keyPassword = "iliadgame"
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("stable")
        }
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("stable")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    compilerOptions { jvmTarget.set(JvmTarget.JVM_17) }
}
