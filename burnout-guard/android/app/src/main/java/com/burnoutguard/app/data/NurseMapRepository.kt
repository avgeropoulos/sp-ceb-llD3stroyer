package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseProfile
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Nurse Burnout Guard's burnout map (docs/NURSE-MAP.md): the "About your work" profile,
 * the last 24 results and the "Your plan" choices of "Where you could be", as one JSON value in its own DataStore file on this phone.
 * Like everything else it is left out of backups (the app's files are excluded in
 * data_extraction_rules.xml and full_backup_content.xml), written into the export and
 * removed by "Delete everything".
 */
class NurseMapRepository(private val store: DataStore<Preferences>) {
    private val key = stringPreferencesKey("record")

    val record: Flow<NurseMapRecord> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { NurseMapRecord.decode(it[key]) }

    suspend fun current(): NurseMapRecord = record.first()

    /** Saves the profile and adds [result] (one per day; the newest 24 are kept). */
    suspend fun save(profile: NurseProfile, result: NurseMapResult) {
        store.edit { prefs -> prefs[key] = NurseMapRecord.decode(prefs[key]).adding(profile, result).encode() }
    }

    /** Saves the practice days and work changes chosen for "Your plan" (docs/NURSE-MAP.md §9). */
    suspend fun savePlan(plan: NurseMapPlan) {
        store.edit { prefs -> prefs[key] = NurseMapRecord.decode(prefs[key]).copy(plan = plan).encode() }
    }

    suspend fun clear() {
        store.edit { it.remove(key) }
    }
}
