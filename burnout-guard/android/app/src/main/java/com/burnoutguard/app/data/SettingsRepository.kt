package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/** The user's preferences. Stored on this phone only. */
data class AppSettings(
    val hasOnboarded: Boolean = false,
    /** Off unless the user turns it on. */
    val shareAnonymousInsights: Boolean = false,
    /** A [com.burnoutguard.core.ProfessionalField] raw value, or "" for prefer not to say. */
    val professionalField: String = "",
    val reminderEnabled: Boolean = false,
    val reminderHour: Int = 7,
    val reminderMinute: Int = 30,
    val weeklyRecapEnabled: Boolean = false,
    /** Shiftbloom: "Skip for now" was chosen on the snapshot intro (docs/NURSE-HOOK.md), so it is not offered again. */
    val snapshotSkipped: Boolean = false,
    /**
     * Shiftbloom (docs/SHIFTBLOOM-FIRST-WEEK.md A.4): onboarding finished without a reminder, so
     * Today offers "Same time tomorrow?" once after the first check-in. Either answer clears it.
     */
    val reminderCardPending: Boolean = false,
    /** Shiftbloom (E.19): the Next shift widget tip was shown, after the first shift saved to My shifts. */
    val widgetTipShown: Boolean = false,
)

class SettingsRepository(
    private val store: DataStore<Preferences>,
    /** Used until the user picks a field: "Nursing" in Shiftbloom, "" (prefer not to say) otherwise. */
    private val defaultProfessionalField: String = "",
) {
    private object Keys {
        val onboarded = booleanPreferencesKey("hasOnboarded")
        val shareInsights = booleanPreferencesKey("shareAnonymousInsights")
        val field = stringPreferencesKey("professionalField")
        val reminderEnabled = booleanPreferencesKey("reminderEnabled")
        val reminderHour = intPreferencesKey("reminderHour")
        val reminderMinute = intPreferencesKey("reminderMinute")
        val weeklyRecap = booleanPreferencesKey("weeklyRecapEnabled")
        val snapshotSkipped = booleanPreferencesKey("snapshotSkipped")
        val reminderCardPending = booleanPreferencesKey("reminderCardPending")
        val widgetTipShown = booleanPreferencesKey("widgetTipShown")
    }

    val settings: Flow<AppSettings> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { p ->
            AppSettings(
                hasOnboarded = p[Keys.onboarded] ?: false,
                shareAnonymousInsights = p[Keys.shareInsights] ?: false,
                professionalField = p[Keys.field] ?: defaultProfessionalField,
                reminderEnabled = p[Keys.reminderEnabled] ?: false,
                reminderHour = p[Keys.reminderHour] ?: 7,
                reminderMinute = p[Keys.reminderMinute] ?: 30,
                weeklyRecapEnabled = p[Keys.weeklyRecap] ?: false,
                snapshotSkipped = p[Keys.snapshotSkipped] ?: false,
                reminderCardPending = p[Keys.reminderCardPending] ?: false,
                widgetTipShown = p[Keys.widgetTipShown] ?: false,
            )
        }

    suspend fun current(): AppSettings = settings.first()

    suspend fun setHasOnboarded(value: Boolean) = store.edit { it[Keys.onboarded] = value }
    suspend fun setShareAnonymousInsights(value: Boolean) = store.edit { it[Keys.shareInsights] = value }
    suspend fun setProfessionalField(value: String) = store.edit { it[Keys.field] = value }
    suspend fun setReminderEnabled(value: Boolean) = store.edit { it[Keys.reminderEnabled] = value }
    suspend fun setWeeklyRecapEnabled(value: Boolean) = store.edit { it[Keys.weeklyRecap] = value }
    suspend fun setSnapshotSkipped(value: Boolean) = store.edit { it[Keys.snapshotSkipped] = value }
    suspend fun setReminderCardPending(value: Boolean) = store.edit { it[Keys.reminderCardPending] = value }
    suspend fun setWidgetTipShown(value: Boolean) = store.edit { it[Keys.widgetTipShown] = value }

    suspend fun setReminderTime(hour: Int, minute: Int) = store.edit {
        it[Keys.reminderHour] = hour.coerceIn(0, 23)
        it[Keys.reminderMinute] = minute.coerceIn(0, 59)
    }
}
