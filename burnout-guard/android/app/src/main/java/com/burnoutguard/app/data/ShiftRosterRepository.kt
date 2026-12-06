package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.ShiftRoster
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Nurse Burnout Guard's "My shifts" (docs/NURSE-SHIFTS.md part 1): the roster, keyed by
 * calendar date, and the "Remind me before each shift" switch, as one JSON value in its own
 * DataStore file on this phone. Like everything else it is left out of backups
 * (res/xml/data_extraction_rules.xml), written into the export and removed by Delete.
 */
class ShiftRosterRepository(private val store: DataStore<Preferences>) {
    private val key = stringPreferencesKey("roster")

    /** Everything saved (an empty roster when nothing is). Callers drop old days with [ShiftRoster.loaded]. */
    val roster: Flow<ShiftRoster> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { ShiftRoster.decode(it[key]) }

    suspend fun current(): ShiftRoster = roster.first()

    /** Changes the saved roster in one step and returns what was saved. */
    suspend fun update(change: (ShiftRoster) -> ShiftRoster): ShiftRoster {
        var saved = ShiftRoster()
        store.edit { prefs ->
            saved = change(ShiftRoster.decode(prefs[key]))
            prefs[key] = saved.encode()
        }
        return saved
    }

    suspend fun clear() {
        store.edit { it.remove(key) }
    }
}
