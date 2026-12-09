package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ReviewPolicy
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/** Shiftbloom's store review dates (docs/SHIFTBLOOM-GROWTH.md part 1). */
data class ReviewRecord(
    /** The day the app was first opened, or null before it was recorded. */
    val firstOpen: DayKey? = null,
    /** The days a review was asked for, oldest first (the last 365 days). */
    val asks: List<DayKey> = emptyList(),
)

/**
 * Kept in its own DataStore file on this phone. It holds no health data, so it is left out of
 * the export; Delete clears it.
 */
class ReviewRepository(private val store: DataStore<Preferences>) {
    private object Keys {
        val firstOpen = stringPreferencesKey("firstOpen")
        val asks = stringPreferencesKey("asks")
    }

    val record: Flow<ReviewRecord> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map { p ->
            ReviewRecord(
                firstOpen = p[Keys.firstOpen]?.let(DayKey::parse),
                asks = p[Keys.asks].orEmpty().split(',').mapNotNull { if (it.isBlank()) null else DayKey.parse(it) },
            )
        }

    suspend fun current(): ReviewRecord = record.first()

    /** Records the first open once; later calls change nothing. */
    suspend fun noteFirstOpen(day: DayKey) {
        store.edit { if (it[Keys.firstOpen] == null) it[Keys.firstOpen] = day.toString() }
    }

    /** Records an ask on [day], keeping only the last 365 days. */
    suspend fun recordAsk(day: DayKey) {
        store.edit { prefs ->
            val asks = prefs[Keys.asks].orEmpty().split(',').mapNotNull { if (it.isBlank()) null else DayKey.parse(it) }
            prefs[Keys.asks] = ReviewPolicy.recording(asks, day).joinToString(",")
        }
    }

    /** Delete all my data: the first open and the asks go too. */
    suspend fun clear() {
        store.edit { it.clear() }
    }
}
