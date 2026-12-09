import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// The Burnout Guard Android app. Shared logic (models, engines, articles,
// evidence) lives in :core; this module is the Android UI, storage,
// reminders and Google Play subscriptions.
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.ksp)
    alias(libs.plugins.room)
}

// Google Play upload key. Set all four environment variables (CI reads them from
// repository secrets) to sign the release build with it; without them the release
// build stays unsigned, exactly as before. Debug and test builds are not affected.
val uploadKey: Map<String, String>? = listOf(
    "BG_UPLOAD_KEYSTORE_FILE", "BG_UPLOAD_KEYSTORE_PASSWORD", "BG_UPLOAD_KEY_ALIAS", "BG_UPLOAD_KEY_PASSWORD",
).associateWith { System.getenv(it).orEmpty() }.takeIf { values -> values.values.all { it.isNotBlank() } }

android {
    namespace = "com.burnoutguard.app"
    compileSdk = libs.versions.android.compileSdk.get().toInt()

    defaultConfig {
        applicationId = "com.burnoutguard.app"
        minSdk = libs.versions.android.minSdk.get().toInt()
        targetSdk = libs.versions.android.targetSdk.get().toInt()
        // CI sets BG_VERSION_CODE so every published test build has a higher number.
        versionCode = (System.getenv("BG_VERSION_CODE") ?: "1").toInt()
        versionName = "1.0"
    }

    // Two apps from one codebase (docs/PRODUCT-nurse.md). Each flavor has its own
    // application id, name, launcher icon and widget preview (src/general, src/nurse)
    // and sets Edition.current at start-up from BuildConfig.EDITION.
    flavorDimensions += "edition"
    productFlavors {
        create("general") {
            dimension = "edition"
            applicationId = "com.burnoutguard.app"
            buildConfigField("com.burnoutguard.core.Edition", "EDITION", "com.burnoutguard.core.Edition.GENERAL")
            // Where test builds look for newer test builds (published by CI). Release builds clear it below.
            buildConfigField(
                "String", "TEST_UPDATES_URL",
                "\"https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/download/burnout-guard-android-test/update.json\"",
            )
        }
        create("nurse") {
            dimension = "edition"
            applicationId = "com.burnoutguard.nurse"
            buildConfigField("com.burnoutguard.core.Edition", "EDITION", "com.burnoutguard.core.Edition.NURSE")
            buildConfigField(
                "String", "TEST_UPDATES_URL",
                "\"https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/download/nurse-burnout-guard-android-test/update.json\"",
            )
        }
    }

    signingConfigs {
        // Test builds are all signed with this one committed TEST key, so a newer
        // test build installs over the old one and keeps the user's data. It is
        // for test builds only; Google Play releases use your own upload key.
        getByName("debug") {
            storeFile = file("test-builds.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        if (uploadKey != null) {
            create("upload") {
                storeFile = file(uploadKey.getValue("BG_UPLOAD_KEYSTORE_FILE"))
                storePassword = uploadKey.getValue("BG_UPLOAD_KEYSTORE_PASSWORD")
                keyAlias = uploadKey.getValue("BG_UPLOAD_KEY_ALIAS")
                keyPassword = uploadKey.getValue("BG_UPLOAD_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        debug {
            // TEST_UPDATES_URL comes from the flavor (each app has its own test-build release).
        }
        release {
            // A build type's field wins over the flavor's: store builds never look for test builds.
            buildConfigField("String", "TEST_UPDATES_URL", "\"\"")
            if (uploadKey != null) signingConfig = signingConfigs.getByName("upload")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    // English only for now. Keeps library translations out of the APK.
    androidResources {
        localeFilters += listOf("en")
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
            all {
                it.maxHeapSize = "2g"
                it.systemProperty("robolectric.logging.enabled", "false")
                it.systemProperty("roborazzi.test.record", "true")
                val store = rootProject.layout.projectDirectory.dir("store").asFile
                if (it.name.contains("Nurse")) {
                    // The nurse app runs only its own tests (src/testNurse, package
                    // com.burnoutguard.app.nurse). Everything in src/test runs with the
                    // general app, whose wording those tests check.
                    it.filter.includeTestsMatching("com.burnoutguard.app.nurse.*")
                    // Google Play screenshots for Shiftbloom, 1080 x 1920.
                    it.systemProperty("storeScreenshotDir", File(store, "screenshots/nurse").absolutePath)
                } else {
                    it.systemProperty(
                        "screenshotDir",
                        rootProject.layout.projectDirectory.dir("screenshots").asFile.absolutePath,
                    )
                    // Google Play screenshots (StoreScreenshotTest), 1080 x 1920.
                    it.systemProperty("storeScreenshotDir", File(store, "screenshots").absolutePath)
                }
                // The widget picker previews (widget-preview-*.png), next to the store screenshots.
                it.systemProperty("widgetPreviewDir", store.absolutePath)
                // The version 1 database schema, for the migration test.
                it.systemProperty("roomSchemaDir", file("schemas").absolutePath)
                it.inputs.dir(file("schemas"))
                // Signed content fixtures shared with :core and the iOS tests (tools/make_content_fixtures.py).
                it.systemProperty("contentFixtures", rootProject.file("../evidence/golden/content").absolutePath)
                it.inputs.dir(rootProject.file("../evidence/golden/content"))
            }
        }
    }

    lint {
        abortOnError = true
        checkDependencies = false
        // Newer library versions need compileSdk 37 / AGP 9 (see libs.versions.toml).
        disable += listOf("GradleDependency", "NewerVersionAvailable", "AndroidGradlePluginVersion")
    }
}

room {
    // Commit these: they are the record of every database version that shipped.
    schemaDirectory("$projectDir/schemas")
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    implementation(project(":core"))

    implementation(libs.androidx.core.ktx)

    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    implementation(libs.androidx.compose.material3)
    debugImplementation(libs.androidx.compose.ui.tooling)
    debugImplementation(libs.androidx.compose.ui.test.manifest)

    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)

    implementation(libs.androidx.room.runtime)
    implementation(libs.androidx.room.ktx)
    ksp(libs.androidx.room.compiler)

    implementation(libs.androidx.datastore.preferences)
    implementation(libs.androidx.work.runtime.ktx)
    implementation(libs.androidx.glance.appwidget)
    implementation(libs.billing.ktx)
    implementation(libs.play.app.update.ktx)
    // Shiftbloom's store review prompt (docs/SHIFTBLOOM-GROWTH.md part 1). Burnout Guard has none.
    "nurseImplementation"(libs.play.review.ktx)
    implementation(libs.androidx.fragment)

    implementation(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.coroutines.android)

    testImplementation(libs.junit)
    testImplementation(libs.robolectric)
    testImplementation(libs.androidx.test.core)
    testImplementation(libs.androidx.test.ext.junit)
    testImplementation(libs.kotlinx.coroutines.test)
    testImplementation(libs.androidx.room.testing)
    testImplementation(libs.androidx.work.testing)
    testImplementation(platform(libs.androidx.compose.bom))
    testImplementation(libs.androidx.compose.ui.test.junit4)
}
