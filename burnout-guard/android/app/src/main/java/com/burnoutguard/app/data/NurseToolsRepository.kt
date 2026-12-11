package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.ShiftbloomTrust
import com.burnoutguard.core.NurseToolsRecord
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Shiftbloom's nurse tools (docs/NURSE-TOOLS.md): pay settings, licences and
 * certifications, CE entries and the private "After a hard shift" entries, as one JSON value
 * in its own DataStore file on this phone. Like everything else it is left out of backups
 * (res/xml/data_extraction_rules.xml), written into the export and removed by Delete.
 */
class NurseToolsRepository(private val store: DataStore<Preferences>) {
    private val key = stringPreferencesKey("record")

    val record: Flow<NurseToolsRecord> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { NurseToolsRecord.decode(it[key]) }

    suspend fun current(): NurseToolsRecord = record.first()

    /** Changes the saved record in one step and returns what was saved. */
    suspend fun update(change: (NurseToolsRecord) -> NurseToolsRecord): NurseToolsRecord {
        var saved = NurseToolsRecord()
        store.edit { prefs ->
            saved = change(NurseToolsRecord.decode(prefs[key]))
            prefs[key] = saved.encode()
        }
        return saved
    }

    suspend fun clear() {
        store.edit { it.remove(key) }
    }

    /**
     * docs/SHIFTBLOOM-TRUST.md SB-01: once, after the update, a saved credential named exactly
     * "RN licence" or "LPN/LVN licence" gets the US spelling. Nothing else the user wrote changes.
     */
    suspend fun migrateUsSpelling() {
        store.edit { prefs ->
            if (prefs[usSpellingDone] == true) return@edit
            val text = prefs[key]
            if (text != null) {
                val record = NurseToolsRecord.decode(text)
                val renamed = record.credentials.map { it.copy(name = ShiftbloomTrust.usCredentialName(it.name)) }
                if (renamed != record.credentials) prefs[key] = record.copy(credentials = renamed).encode()
            }
            prefs[usSpellingDone] = true
        }
    }

    private val usSpellingDone = booleanPreferencesKey("usSpellingMigrated")
}
