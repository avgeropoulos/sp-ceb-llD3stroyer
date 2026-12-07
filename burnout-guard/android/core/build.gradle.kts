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
    // The burnout map: written by tools/nurse_map_engine.py --write-golden, from evidence/nurse-map/model.json.
    systemProperty("nurseMapGolden", rootProject.file("../evidence/golden/nurse_map_cases.json").absolutePath)
    inputs.file(rootProject.file("../evidence/golden/nurse_map_cases.json"))
    systemProperty("nurseMapModel", rootProject.file("../evidence/nurse-map/model.json").absolutePath)
    inputs.file(rootProject.file("../evidence/nurse-map/model.json"))
    systemProperty("nurseFindings", rootProject.file("../evidence/nurse-map/findings.json").absolutePath)
    inputs.file(rootProject.file("../evidence/nurse-map/findings.json"))
    // The shift sleep planner: written by tools/shift_sleep_engine.py --write-golden.
    systemProperty("shiftSleepGolden", rootProject.file("../evidence/golden/shift_sleep_cases.json").absolutePath)
    inputs.file(rootProject.file("../evidence/golden/shift_sleep_cases.json"))
    // The nurse tools (hours and pay, extra shifts, credentials): written by tools/nurse_tools_engine.py --write-golden.
    systemProperty("nurseToolsGolden", rootProject.file("../evidence/golden/nurse_tools_cases.json").absolutePath)
    inputs.file(rootProject.file("../evidence/golden/nurse_tools_cases.json"))
    // Calendar import and milestones: written by tools/nurse_calendar_engine.py --write-golden.
    systemProperty("nurseCalendarGolden", rootProject.file("../evidence/golden/nurse_calendar_cases.json").absolutePath)
    inputs.file(rootProject.file("../evidence/golden/nurse_calendar_cases.json"))
    // Care points, streaks, shields and levels: written by tools/nurse_progress_engine.py --write-golden.
    systemProperty("nurseProgressGolden", rootProject.file("../evidence/golden/nurse_progress_cases.json").absolutePath)
    inputs.file(rootProject.file("../evidence/golden/nurse_progress_cases.json"))
    systemProperty("contentFixtures", rootProject.file("../evidence/golden/content").absolutePath)
    inputs.dir(rootProject.file("../evidence/golden/content"))
    testLogging {
        events("failed", "skipped")
        showStandardStreams = false
    }
}
