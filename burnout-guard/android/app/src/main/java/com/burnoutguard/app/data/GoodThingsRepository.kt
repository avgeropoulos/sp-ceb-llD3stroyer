package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.GoodThingsRecord
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Nurse Burnout Guard's "Three good things" (docs/NURSE-SHIFTS.md part 2): the entries and the
 * evening reminder, as one JSON value in its own DataStore file. The entries are private
 * text: they stay on this phone (left out of backups like the check-ins), are written into
 * the export and are removed by Delete. Nothing is sent anywhere.
 */
class GoodThingsRepository(private val store: DataStore<Preferences>) {
    private val key = stringPreferencesKey("record")

    val record: Flow<GoodThingsRecord> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { GoodThingsRecord.decode(it[key]) }

    suspend fun current(): GoodThingsRecord = record.first()

    /** Changes the saved record in one step and returns what was saved. */
    suspend fun update(change: (GoodThingsRecord) -> GoodThingsRecord): GoodThingsRecord {
        var saved = GoodThingsRecord()
        store.edit { prefs ->
            saved = change(GoodThingsRecord.decode(prefs[key]))
            prefs[key] = saved.encode()
        }
        return saved
    }

    suspend fun clear() {
        store.edit { it.remove(key) }
    }
}
