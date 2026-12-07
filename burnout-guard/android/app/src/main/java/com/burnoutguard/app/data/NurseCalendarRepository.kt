package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.core.stringSetPreferencesKey
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Nurse Burnout Guard's calendar import and milestones (docs/NURSE-CALENDAR.md): which phone
 * calendars to read, and the milestones already announced on Today.
 */
data class NurseCalendarRecord(
    /** The calendar ids chosen for the import; null until a choice is made (then every calendar is ticked). */
    val chosenCalendars: Set<Long>? = null,
    /** Milestone ids already announced on Today, in the order first seen. */
    val seenMilestones: List<String> = emptyList(),
)

/**
 * Kept in its own DataStore file on this phone. Event titles are never stored. Like everything
 * else it is left out of backups, its seen milestones are written into the export and Delete
 * removes it.
 */
class NurseCalendarRepository(private val store: DataStore<Preferences>) {
    private val calendarsKey = stringSetPreferencesKey("calendars")
    private val seenKey = stringPreferencesKey("seenMilestones")

    val record: Flow<NurseCalendarRecord> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { prefs ->
            NurseCalendarRecord(
                chosenCalendars = prefs[calendarsKey]?.mapNotNull { it.toLongOrNull() }?.toSet(),
                seenMilestones = prefs[seenKey].orEmpty().split(',').filter { it.isNotBlank() },
            )
        }

    suspend fun current(): NurseCalendarRecord = record.first()

    suspend fun setChosenCalendars(ids: Set<Long>) {
        store.edit { it[calendarsKey] = ids.map { id -> id.toString() }.toSet() }
    }

    /** Changes the seen ids in one step and returns them. */
    suspend fun updateSeen(change: (List<String>) -> List<String>): List<String> {
        var saved = emptyList<String>()
        store.edit { prefs ->
            saved = change(prefs[seenKey].orEmpty().split(',').filter { it.isNotBlank() })
            prefs[seenKey] = saved.joinToString(",")
        }
        return saved
    }

    suspend fun clear() {
        store.edit { it.clear() }
    }
}
