package com.burnoutguard.core

/**
 * Which app this is. Burnout Guard (GENERAL) and Nurse Burnout Guard (NURSE)
 * share all code; the edition picks the built-in content, the update address
 * and nurse wording. The app sets it once at start-up, before anything else.
 */
enum class Edition(val key: String) {
    GENERAL("general"),
    NURSE("nurse");

    companion object {
        @Volatile
        var current: Edition = GENERAL
    }
}
