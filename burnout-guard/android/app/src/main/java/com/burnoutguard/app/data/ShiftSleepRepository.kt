package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.ShiftSleepSettings
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Nurse Burnout Guard's shift sleep planner (docs/NURSE-HOOK.md, part 3): the last inputs
 * and the two reminder switches, as one JSON value in its own DataStore file on this
 * phone. Left out of backups like everything else, written into the export and removed
 * by "Delete everything". Nothing is sent anywhere.
 */
class ShiftSleepRepository(private val store: DataStore<Preferences>) {
    private val key = stringPreferencesKey("settings")

    /** Null when the planner has not been used (or after Delete). */
    val settings: Flow<ShiftSleepSettings?> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { ShiftSleepSettings.decode(it[key]) }

    suspend fun current(): ShiftSleepSettings? = settings.first()

    suspend fun save(value: ShiftSleepSettings) {
        store.edit { it[key] = value.encode() }
    }

    suspend fun clear() {
        store.edit { it.remove(key) }
    }
}
