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

// The private upload key for Google Play, from the environment or -P properties (never committed).
// The play release is signed with it only when all four are set, and is left unsigned otherwise.
fun uploadSetting(name: String): String? =
    (System.getenv(name) ?: findProperty(name)?.toString())?.takeIf { it.isNotEmpty() }
val uploadStoreFile = uploadSetting("ILIAD_UPLOAD_STORE_FILE")
val uploadStorePassword = uploadSetting("ILIAD_UPLOAD_STORE_PASSWORD")
val uploadKeyAlias = uploadSetting("ILIAD_UPLOAD_KEY_ALIAS")
val uploadKeyPassword = uploadSetting("ILIAD_UPLOAD_KEY_PASSWORD")
val hasUploadKey = listOf(uploadStoreFile, uploadStorePassword, uploadKeyAlias, uploadKeyPassword).all { it != null }

android {
    namespace = "com.iliad"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.avgeropoulos.iliad"
        minSdk = 24
        targetSdk = 35
        // Both apps keep the run number: they have different application ids, so separate Play
        // listings, and need no per-app offset.
        versionCode = buildNumber
        versionName = "1.$buildNumber"
        resValue("string", "app_name", "Iliad")
        // first: Odysseus' and Achilles' own eyes (game/view.js); third: over the shoulder.
        resValue("string", "view_mode", "first")
        resValue("color", "icon_bg", "#B85A2E")
        resValue("color", "icon_ring", "#E8B07A")
    }

    buildFeatures {
        resValues = true
    }

    signingConfigs {
        // One fixed key for every debug and sideload build, so a new APK installs over the old one
        // (keeping your progress). A convenience key for this hobby project, checked in on purpose;
        // the play flavor uses the private upload key instead.
        create("stable") {
            storeFile = file("signing.keystore")
            storePassword = "iliadgame"
            keyAlias = "iliad"
            keyPassword = "iliadgame"
        }
        if (hasUploadKey) {
            create("upload") {
                storeFile = file(uploadStoreFile!!)
                storePassword = uploadStorePassword
                keyAlias = uploadKeyAlias
                keyPassword = uploadKeyPassword
            }
        }
    }

    // sideload: the APKs CI publishes on GitHub, which update themselves (DESIGN.md §2.2).
    // play: the Google Play build, with no updater, no install permission and the private upload key.
    flavorDimensions += "channel"
    productFlavors {
        create("sideload") {
            dimension = "channel"
            resValue("string", "update_manifest_url", updateManifestUrl)
            // The committed key, so existing sideload installs keep upgrading.
            signingConfig = signingConfigs.getByName("stable")
        }
        create("play") {
            dimension = "channel"
            resValue("string", "update_manifest_url", "")
            // Never the committed key: unsigned unless the upload key is configured.
            signingConfig = if (hasUploadKey) signingConfigs.getByName("upload") else null
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("stable")
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // No signing config here: a build type's would override the flavor's (sideload or play).
            signingConfig = null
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
