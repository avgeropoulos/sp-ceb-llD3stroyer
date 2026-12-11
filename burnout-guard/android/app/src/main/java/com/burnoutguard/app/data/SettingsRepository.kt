package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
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
    /** Shiftbloom (docs/SHIFTBLOOM-TRUST.md 0.2): Google Play has said yes at least once. */
    val everHadAccess: Boolean = false,
    /** The last access Google Play confirmed came from a free trial. */
    val lastAccessWasTrial: Boolean = false,
    /** When Google Play last said yes (epoch milliseconds), or null. */
    val lastAccessConfirmedAt: Long? = null,
    /** When the free trial bought on this phone ends (epoch milliseconds), from its offer's own period; null when unknown. */
    val trialEndsAt: Long? = null,
    /**
     * Shiftbloom: Google Play last said this account owns Lifetime (a one-time purchase). Kept so
     * access outlasts the 72-hour offline rule; cleared when Google Play no longer lists it (a refund).
     */
    val lifetimeOwned: Boolean = false,
    /** Shiftbloom: the "You now have Shiftbloom for life" notice was dismissed, so it is not shown again. */
    val lifetimeNoticeShown: Boolean = false,
)

/** The access facts for the export, or null when there are none. */
fun AppSettings.storedAccess(): com.burnoutguard.core.StoredAccess? =
    if (!everHadAccess && lastAccessConfirmedAt == null) null
    else com.burnoutguard.core.StoredAccess(everHadAccess, lastAccessWasTrial, lastAccessConfirmedAt?.let(java.time.Instant::ofEpochMilli))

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
        val everHadAccess = booleanPreferencesKey("everHadAccess")
        val lastAccessWasTrial = booleanPreferencesKey("lastAccessWasTrial")
        val lastAccessConfirmedAt = longPreferencesKey("lastAccessConfirmedAt")
        val trialEndsAt = longPreferencesKey("trialEndsAt")
        val lifetimeOwned = booleanPreferencesKey("lifetimeOwned")
        val lifetimeNoticeShown = booleanPreferencesKey("lifetimeNoticeShown")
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
                everHadAccess = p[Keys.everHadAccess] ?: false,
                lastAccessWasTrial = p[Keys.lastAccessWasTrial] ?: false,
                lastAccessConfirmedAt = p[Keys.lastAccessConfirmedAt],
                trialEndsAt = p[Keys.trialEndsAt],
                lifetimeOwned = p[Keys.lifetimeOwned] ?: false,
                lifetimeNoticeShown = p[Keys.lifetimeNoticeShown] ?: false,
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

    /**
     * Google Play said yes at [at]; [wasTrial] when the active purchase came from a free trial
     * (null keeps what is saved). A purchase with a trial saves [trialEndsAt]; any other answer clears it.
     */
    suspend fun recordAccessConfirmed(at: Long, wasTrial: Boolean?, trialEndsAt: Long? = null) = store.edit {
        it[Keys.everHadAccess] = true
        it[Keys.lastAccessConfirmedAt] = at
        if (wasTrial != null) it[Keys.lastAccessWasTrial] = wasTrial
        when {
            wasTrial == true && trialEndsAt != null -> it[Keys.trialEndsAt] = trialEndsAt
            wasTrial != null -> it.remove(Keys.trialEndsAt)
        }
    }

    suspend fun setLifetimeOwned(value: Boolean) = store.edit { it[Keys.lifetimeOwned] = value }
    suspend fun setLifetimeNoticeShown(value: Boolean) = store.edit { it[Keys.lifetimeNoticeShown] = value }

    suspend fun setLastAccessWasTrial(value: Boolean) = store.edit { it[Keys.lastAccessWasTrial] = value }

    /** Delete all my data: the stored access facts go too. */
    suspend fun clearAccess() = store.edit {
        it.remove(Keys.everHadAccess)
        it.remove(Keys.lastAccessWasTrial)
        it.remove(Keys.lastAccessConfirmedAt)
        it.remove(Keys.trialEndsAt)
        it.remove(Keys.lifetimeOwned)
    }

    suspend fun setReminderTime(hour: Int, minute: Int) = store.edit {
        it[Keys.reminderHour] = hour.coerceIn(0, 23)
        it[Keys.reminderMinute] = minute.coerceIn(0, 59)
    }
}
