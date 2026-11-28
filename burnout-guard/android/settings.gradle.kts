pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "BurnoutGuard"

// Pure Kotlin: models, trend analysis, nudges, articles. No Android dependencies.
include(":core")
// The Android application.
include(":app")
