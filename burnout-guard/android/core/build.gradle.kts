import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// Pure Kotlin. Nothing here may depend on Android or on a third-party runtime
// library, so the same logic can be unit-tested on any machine.
plugins {
    alias(libs.plugins.kotlin.jvm)
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    testImplementation(libs.junit)
    testImplementation(libs.json)
}

tasks.test {
    useJUnit()
    // Shared with the iOS tests; written by tools/reference_engines.py.
    systemProperty("goldenFile", rootProject.file("../evidence/golden/engine_cases.json").absolutePath)
    inputs.file(rootProject.file("../evidence/golden/engine_cases.json"))
    systemProperty("contentFixtures", rootProject.file("../evidence/golden/content").absolutePath)
    inputs.dir(rootProject.file("../evidence/golden/content"))
    testLogging {
        events("failed", "skipped")
        showStandardStreams = false
    }
}
