package com.burnoutguard.app.data

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.MutablePreferences
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import com.burnoutguard.core.CareEvent
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseProgress
import com.burnoutguard.core.TimeOffRange
import java.io.IOException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

/**
 * Shiftbloom's care points (docs/NURSE-PROGRESS.md): the event log, the daily goal,
 * the streak reminder switch, and what has already been celebrated or shown.
 */
data class NurseProgressRecord(
    /** One row per action, oldest first. */
    val events: List<CareEvent> = emptyList(),
    /** True once the history was rebuilt from data already stored (done once). */
    val backfilled: Boolean = false,
    /** The daily goal: 10, 20 (the default), 30 or 50. */
    val goal: Int = NurseProgress.DEFAULT_GOAL,
    /** "Streak reminder", off by default. */
    val reminderEnabled: Boolean = false,
    /** The day the goal moment last showed (once a day). */
    val goalMomentDay: DayKey? = null,
    /** The highest level already celebrated with the level-up sheet. */
    val levelSeen: Int = 1,
    /** The last shielded day Today's quiet row was shown for. */
    val shieldSeen: DayKey? = null,
    /** Simple mode (docs/SHIFTBLOOM-TRUST.md SB-10): hides the plant, points and streak. Off by default. */
    val simpleMode: Boolean = false,
    /** Time off ranges, past ones kept so the streak stays right (SB-10). Exported; cleared by Delete. */
    val timeOff: List<TimeOffRange> = emptyList(),
    /** The Simple mode offer on the first level-up sheet was shown (once). */
    val simpleOfferShown: Boolean = false,
)

/**
 * Kept in its own DataStore file on this phone. Like everything else it is left out of backups;
 * the events are written into the export and Delete clears them (the goal and the reminder
 * switch are preferences and stay).
 */
class NurseProgressRepository(private val store: DataStore<Preferences>) {
    private object Keys {
        val events = stringPreferencesKey("events")
        val backfilled = booleanPreferencesKey("backfilled")
        val goal = intPreferencesKey("goal")
        val reminder = booleanPreferencesKey("reminder")
        val goalMomentDay = stringPreferencesKey("goalMomentDay")
        val levelSeen = intPreferencesKey("levelSeen")
        val shieldSeen = stringPreferencesKey("shieldSeen")
        val simpleMode = booleanPreferencesKey("simpleMode")
        val timeOff = stringPreferencesKey("timeOff")
        val simpleOfferShown = booleanPreferencesKey("simpleOfferShown")
    }

    val record: Flow<NurseProgressRecord> = store.data
        .catch { error -> if (error is IOException) emit(emptyPreferences()) else throw error }
        .map(::read)

    suspend fun current(): NurseProgressRecord = record.first()

    /** Changes the record in one step and returns what was saved. */
    suspend fun update(change: (NurseProgressRecord) -> NurseProgressRecord): NurseProgressRecord {
        var saved = NurseProgressRecord()
        store.edit { prefs ->
            saved = change(read(prefs))
            write(prefs, saved)
        }
        return saved
    }

    /**
     * Delete: the events, Time off and what was shown go; the goal, the reminder switch and Simple
     * mode (preferences) stay, and the history is not rebuilt again.
     */
    suspend fun clear() {
        update {
            NurseProgressRecord(
                backfilled = true, goal = it.goal, reminderEnabled = it.reminderEnabled,
                simpleMode = it.simpleMode, simpleOfferShown = it.simpleOfferShown,
            )
        }
    }

    private fun read(prefs: Preferences) = NurseProgressRecord(
        events = prefs[Keys.events].orEmpty().split(',').mapNotNull { if (it.isBlank()) null else CareEvent.decode(it) },
        backfilled = prefs[Keys.backfilled] ?: false,
        goal = prefs[Keys.goal]?.takeIf { it in NurseProgress.GOALS } ?: NurseProgress.DEFAULT_GOAL,
        reminderEnabled = prefs[Keys.reminder] ?: false,
        goalMomentDay = prefs[Keys.goalMomentDay]?.let(DayKey::parse),
        levelSeen = prefs[Keys.levelSeen] ?: 1,
        shieldSeen = prefs[Keys.shieldSeen]?.let(DayKey::parse),
        simpleMode = prefs[Keys.simpleMode] ?: false,
        timeOff = TimeOffRange.decodeList(prefs[Keys.timeOff]),
        simpleOfferShown = prefs[Keys.simpleOfferShown] ?: false,
    )

    private fun write(prefs: MutablePreferences, r: NurseProgressRecord) {
        prefs[Keys.events] = r.events.joinToString(",") { it.encode() }
        prefs[Keys.backfilled] = r.backfilled
        prefs[Keys.goal] = r.goal
        prefs[Keys.reminder] = r.reminderEnabled
        r.goalMomentDay?.let { prefs[Keys.goalMomentDay] = it.toString() } ?: prefs.remove(Keys.goalMomentDay)
        prefs[Keys.levelSeen] = r.levelSeen
        r.shieldSeen?.let { prefs[Keys.shieldSeen] = it.toString() } ?: prefs.remove(Keys.shieldSeen)
        prefs[Keys.simpleMode] = r.simpleMode
        if (r.timeOff.isEmpty()) prefs.remove(Keys.timeOff) else prefs[Keys.timeOff] = TimeOffRange.encodeList(r.timeOff)
        prefs[Keys.simpleOfferShown] = r.simpleOfferShown
    }

}
