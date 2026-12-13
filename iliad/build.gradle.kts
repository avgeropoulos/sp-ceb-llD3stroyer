import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// Iliad: the first-person app, with the Odyssey's controls (touch, buttons, or swinging the phone).
// Its twin, Iliad Heroes (../iliad-heroes), builds the same game in third person for a controller.
// CI stamps every build: the run number is the version code the in-app updater compares, and the
// release it publishes to is where the app looks for the next one.
val buildNumber = System.getenv("GITHUB_RUN_NUMBER")?.toIntOrNull() ?: 1
val repository = System.getenv("GITHUB_REPOSITORY").orEmpty()
val branch = System.getenv("GITHUB_REF_NAME").orEmpty()
val updateManifestUrl =
    if (repository.isNotEmpty() && branch.isNotEmpty() && System.getenv("GITHUB_EVENT_NAME") != "pull_request") {
        "https://github.com/$repository/releases/download/latest-$branch/iliad-update.json"
    } else {
        ""
    }

android {
    namespace = "com.iliad"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.avgeropoulos.iliad"
        minSdk = 24
        targetSdk = 35
        versionCode = buildNumber
        versionName = "1.$buildNumber"
        resValue("string", "app_name", "Iliad")
        // first: Odysseus' and Achilles' own eyes (game/view.js); third: over the shoulder.
        resValue("string", "view_mode", "first")
        resValue("string", "update_manifest_url", updateManifestUrl)
        resValue("color", "icon_bg", "#B85A2E")
        resValue("color", "icon_ring", "#E8B07A")
    }

    buildFeatures {
        resValues = true
    }

    signingConfigs {
        // One fixed key for every build, so a new APK installs over the old one (keeping your
        // progress). A convenience key for this hobby project, checked in on purpose; use a private
        // key for any store release.
        create("stable") {
            storeFile = file("signing.keystore")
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
