package com.burnoutguard.app

import android.app.Activity
import android.content.ContentResolver
import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.data.storedAccess
import com.burnoutguard.app.data.NurseProgressRecord
import com.burnoutguard.app.growth.ShareCardData
import com.burnoutguard.core.ReviewMoment
import com.burnoutguard.core.ReviewPolicy
import com.burnoutguard.core.ReviewState
import com.burnoutguard.app.ui.screens.QueuedCareMoment
import com.burnoutguard.core.CareEvent
import com.burnoutguard.core.CareKind
import com.burnoutguard.core.CareProgress
import com.burnoutguard.core.CareReward
import com.burnoutguard.core.NurseProgress
import com.burnoutguard.app.reminders.PlannerReminderResult
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.GoodThingsRecord
import com.burnoutguard.core.CeEntry
import com.burnoutguard.core.Credential
import com.burnoutguard.core.HardShiftEntry
import com.burnoutguard.core.NurseToolsRecord
import com.burnoutguard.core.PaySettings
import com.burnoutguard.core.Milestone
import com.burnoutguard.core.MilestoneResult
import com.burnoutguard.core.MilestoneStats
import com.burnoutguard.core.Milestones
import com.burnoutguard.core.NurseCalendar
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepItemId
import com.burnoutguard.core.ShiftSleepSettings
import java.time.ZoneId
import androidx.work.ExistingWorkPolicy
import com.burnoutguard.core.AnonymousWeeklyInsight
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapEvaluation
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.OutlookEngine
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.TrendReport
import com.burnoutguard.core.WeekReview
import com.burnoutguard.core.WhatIf
import com.burnoutguard.core.WhatIfEngine
import com.burnoutguard.core.WhatIfKind
import java.io.IOException
import java.time.ZonedDateTime
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** What is saved for the shift sleep planner, once read: [settings] is null when it has never been used. */
data class SavedShiftSleep(val settings: ShiftSleepSettings?)

/** The shift sleep planner's two reminder switches. */
enum class PlannerReminder(val kind: ReminderKind, val item: ShiftSleepItemId) {
    CAFFEINE(ReminderKind.SHIFT_CAFFEINE, ShiftSleepItemId.CAFFEINE_CUTOFF),
    WIND_DOWN(ReminderKind.SHIFT_WIND_DOWN, ShiftSleepItemId.WIND_DOWN);

    fun isOn(settings: ShiftSleepSettings): Boolean = when (this) {
        CAFFEINE -> settings.caffeineReminder
        WIND_DOWN -> settings.windDownReminder
    }

    fun turnedOff(settings: ShiftSleepSettings): ShiftSleepSettings = when (this) {
        CAFFEINE -> settings.copy(caffeineReminder = false)
        WIND_DOWN -> settings.copy(windDownReminder = false)
    }
}

/** A planner minute (from midnight of the shift's start day) as a local date and time. */
/** SB-10: the parts of [ranges] before [day]. */
internal fun pastTimeOff(ranges: List<com.burnoutguard.core.TimeOffRange>, day: DayKey): List<com.burnoutguard.core.TimeOffRange> = ranges.mapNotNull { r ->
    when {
        r.end < day -> r
        r.start < day -> com.burnoutguard.core.TimeOffRange(r.start, day.adding(-1))
        else -> null
    }
}

/**
 * SB-10: the Time off ranges after "Save" with [start] to [end] on [day]. The days before [day]
 * stay exactly as they were (past ranges are kept, and no past day is paused afterwards, which
 * would repair a broken streak). The new range starts on [day] at the earliest; when a range is
 * current, it is edited in place, keeping its own start. A range wholly in the past saves nothing.
 */
internal fun timeOffAfterSave(
    ranges: List<com.burnoutguard.core.TimeOffRange>,
    start: DayKey,
    end: DayKey,
    day: DayKey,
): List<com.burnoutguard.core.TimeOffRange> {
    val lo = minOf(start, end)
    val hi = maxOf(start, end)
    if (hi < day) return ranges
    val past = pastTimeOff(ranges, day)
    val current = com.burnoutguard.core.TimeOffRange.current(ranges, day)
    val result = if (current != null && current.start < day && lo <= day) {
        // The current range goes on from its own start: its past part is replaced by the whole.
        past.filterNot { it.start == current.start } + com.burnoutguard.core.TimeOffRange(current.start, hi)
    } else {
        past + com.burnoutguard.core.TimeOffRange(maxOf(lo, day), hi)
    }
    return result.distinct().sortedBy { it.start }
}

fun ShiftSleepSettings.timeOf(minute: Int, zone: ZoneId): ZonedDateTime =
    startDay.date.atStartOfDay().plusMinutes(minute.toLong()).atZone(zone)

/** Days a week chosen on a What if screen. Null means "use the default". */
data class DayChoice(val current: Int? = null, val target: Int? = null)

/**
 * App-wide state. All of it lives on this device: check-ins, nudges and the
 * breathing log in Room, preferences in DataStore.
 */
@OptIn(ExperimentalCoroutinesApi::class)
class AppViewModel(
    private val container: AppContainer,
    private val clock: () -> DayKey = { DayKey.today() },
) : ViewModel() {

    private val repository = container.checkInRepository
    private val settingsRepository = container.settingsRepository
    private val nurseMapRepository = container.nurseMapRepository
    private val shiftSleepRepository = container.shiftSleepRepository
    private val shiftRosterRepository = container.shiftRosterRepository
    private val goodThingsRepository = container.goodThingsRepository
    private val nurseToolsRepository = container.nurseToolsRepository
    private val nurseCalendarRepository = container.nurseCalendarRepository
    private val nurseProgressRepository = container.nurseProgressRepository

    /** Null until the saved settings have been read. */
    val settings: StateFlow<AppSettings?> = settingsRepository.settings
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    private val _errorMessage = MutableStateFlow<String?>(null)
    val errorMessage: StateFlow<String?> = _errorMessage.asStateFlow()

    /** Null until the saved check-ins have been read. */
    val loadedCheckIns: StateFlow<List<CheckIn>?> = repository.observeCheckIns()
        .catch {
            _errorMessage.value = container.string(R.string.error_load)
            emit(emptyList())
        }
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    val checkIns: StateFlow<List<CheckIn>> = loadedCheckIns.map { it.orEmpty() }
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())

    private val _today = MutableStateFlow(clock())
    val today: StateFlow<DayKey> = _today.asStateFlow()

    val report: StateFlow<TrendReport> = combine(checkIns, today) { list, day -> TrendAnalyzer.report(list, day) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, TrendAnalyzer.report(emptyList(), clock()))

    val todaysCheckIn: StateFlow<CheckIn?> = combine(checkIns, today) { list, day -> list.lastOrNull { it.day == day } }
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    val todaysNudge: StateFlow<Nudge?> = today.flatMapLatest { repository.observeNudge(it) }
        .catch { emit(null) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    val breathingDays: StateFlow<List<DayKey>> = repository.observeBreathingDays()
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())

    /** Shiftbloom's burnout map: the profile and recent results. Empty in Burnout Guard. */
    val nurseMap: StateFlow<NurseMapRecord> = (if (AppEdition.isNurse) nurseMapRepository.record else flowOf(NurseMapRecord()))
        .catch { emit(NurseMapRecord()) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, NurseMapRecord())

    /** Like [nurseMap], but null until the saved map has been read (for the snapshot routing). */
    val loadedNurseMap: StateFlow<NurseMapRecord?> = (if (AppEdition.isNurse) nurseMapRepository.record else flowOf(NurseMapRecord()))
        .catch { emit(NurseMapRecord()) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** Shiftbloom's shift sleep planner: null until read, then what is saved (settings null if never used). */
    val shiftSleep: StateFlow<SavedShiftSleep?> = (if (AppEdition.isNurse) shiftSleepRepository.settings else flowOf(null))
        .map { SavedShiftSleep(it) }
        .catch { emit(SavedShiftSleep(null)) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /**
     * Shiftbloom's nurse tools (docs/NURSE-TOOLS.md): pay settings, credentials, CE and
     * hard-shift entries. Null until read; empty in Burnout Guard.
     */
    val nurseTools: StateFlow<NurseToolsRecord?> =
        (if (AppEdition.isNurse) nurseToolsRepository.record else flowOf(NurseToolsRecord()))
            .catch { emit(NurseToolsRecord()) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /**
     * Shiftbloom's "My shifts": null until read, then the roster from the previous pay
     * period on (for Hours and pay; yesterday at least, for the check-in; the strip shows today
     * on). Empty in Burnout Guard.
     */
    val shiftRoster: StateFlow<ShiftRoster?> =
        (
            if (AppEdition.isNurse) {
                combine(shiftRosterRepository.roster, today, nurseToolsRepository.record) { roster, day, tools ->
                    roster.loaded(day, tools.pay.previousPeriodStart(day))
                }
            } else {
                flowOf(ShiftRoster())
            }
            )
            .catch { emit(ShiftRoster()) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** The check-in's preselected answer to "Did you work a shift yesterday?": yesterday's scheduled shift, if any. */
    val yesterdaysScheduledShift: StateFlow<ShiftType?> = combine(shiftRoster, today) { roster, day -> roster?.checkInShift(day) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** B.7: the check-in's preselected shift length, from yesterday's roster times. */
    val yesterdaysScheduledLength: StateFlow<ShiftLength?> =
        combine(shiftRoster, today) { roster, day -> roster?.let { com.burnoutguard.core.FirstWeek.checkInLength(it, day) } }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** Shiftbloom's "Three good things": null until read. Empty in Burnout Guard. */
    val goodThings: StateFlow<GoodThingsRecord?> =
        (if (AppEdition.isNurse) goodThingsRepository.record else flowOf(GoodThingsRecord()))
            .catch { emit(GoodThingsRecord()) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    private val _goodThingsSheet = MutableStateFlow(false)
    /** True while the Three good things entry sheet is open (My plan, Today's "Write" or the evening reminder). */
    val goodThingsSheet: StateFlow<Boolean> = _goodThingsSheet.asStateFlow()

    fun openGoodThings() {
        if (AppEdition.isNurse) _goodThingsSheet.value = true
    }

    fun closeGoodThings() {
        _goodThingsSheet.value = false
    }

    // Calendar import and milestones (docs/NURSE-CALENDAR.md)

    /** The calendars chosen for the import: null until read or until a choice is made (then all are ticked). Empty in Burnout Guard. */
    val chosenCalendars: StateFlow<Set<Long>?> =
        (if (AppEdition.isNurse) nurseCalendarRepository.record.map { it.chosenCalendars } else flowOf(null))
            .catch { emit(null) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** Milestone ids already announced on Today, in the order first seen. */
    val seenMilestones: StateFlow<List<String>> =
        (if (AppEdition.isNurse) nurseCalendarRepository.record.map { it.seenMilestones } else flowOf(emptyList()))
            .catch { emit(emptyList()) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, emptyList())

    /**
     * What the milestones are worked out from, null until every store has been read: check-in
     * dates, map scores (oldest first), good things noted, breathing-log days, every shift saved
     * in My shifts and the saved hard-shift entries. Nothing in Burnout Guard.
     */
    val milestoneStats: StateFlow<MilestoneStats?> =
        (
            if (AppEdition.isNurse) {
                combine(
                    combine(
                        loadedCheckIns.filterNotNull(),
                        repository.observeBreathingDays().catch { emit(emptyList()) },
                        nurseMapRepository.record,
                    ) { c, b, m -> Triple(c, b, m) },
                    combine(goodThingsRepository.record, shiftRosterRepository.roster, nurseToolsRepository.record) { g, r, t -> Triple(g, r, t) },
                ) { (checkIns, breathing, map), (good, roster, tools) ->
                    MilestoneStats(
                        checkInDates = checkIns.map { it.day },
                        mapScores = map.results.sortedBy { it.date }.map { it.cbiScore },
                        goodThings = good.entries.sumOf { it.items.size },
                        sessionDays = breathing.distinct().size,
                        plannedShifts = roster.shifts.size,
                        hardShifts = tools.hardShifts.size,
                    )
                }
            } else {
                flowOf(null)
            }
            )
            .catch { emit(null) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /**
     * The milestones card: null until read (and always in Burnout Guard). Badges already
     * announced stay reached even when a count falls later (old shifts are trimmed from My shifts).
     */
    val milestones: StateFlow<MilestoneResult?> = combine(milestoneStats, seenMilestones) { stats, seen ->
        stats?.let { Milestones.keepingSeen(Milestones.milestones(it), seen) }
    }.stateIn(viewModelScope, SharingStarted.Eagerly, null)

    private val _newMilestone = MutableStateFlow<Milestone?>(null)
    /**
     * Today's one-time "New milestone" row: the newest milestone reached since the ones already
     * seen, worked out once when the app opens (so one reached now shows on a later open).
     */
    val newMilestone: StateFlow<Milestone?> = _newMilestone.asStateFlow()
    private var milestonesAtOpen: List<Milestone> = emptyList()

    init {
        if (AppEdition.isNurse) {
            viewModelScope.launch {
                try {
                    val stats = milestoneStats.filterNotNull().first()
                    val seen = nurseCalendarRepository.current().seenMilestones
                    val reached = Milestones.milestones(stats).reached
                    milestonesAtOpen = reached
                    _newMilestone.value = Milestones.unseen(reached, seen).lastOrNull()
                } catch (e: kotlinx.coroutines.CancellationException) {
                    throw e
                } catch (_: Exception) {
                    // Milestones are a nice-to-have; nothing to tell the user.
                }
            }
        }
    }

    /** Today showed the row: everything reached when the app opened is seen, so it never shows again. */
    fun milestoneShown(): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse) return null
        val reached = milestonesAtOpen
        return viewModelScope.launch {
            try {
                nurseCalendarRepository.updateSeen { Milestones.seeing(it, reached) }
            } catch (_: Exception) {
                // Shown again on a later open at worst.
            }
        }
    }

    /** The row was tapped (it opens Insights). */
    fun dismissNewMilestone() {
        _newMilestone.value = null
    }

    /** Remembers the calendars ticked for the import. */
    fun setChosenCalendars(ids: Set<Long>) {
        if (!AppEdition.isNurse) return
        viewModelScope.launch {
            try {
                nurseCalendarRepository.setChosenCalendars(ids)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /**
     * "Add {n} shifts": saves the imported shifts in My shifts and, while the switch is on,
     * reschedules the per-shift reminders. Returns the save's job.
     */
    fun addImportedShifts(shifts: List<RosterShift>, now: ZonedDateTime = ZonedDateTime.now()): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse || shifts.isEmpty()) return null
        return viewModelScope.launch {
            try {
                val day = DayKey(now.toLocalDate())
                val keepFrom = nurseToolsRepository.current().pay.previousPeriodStart(day)
                val saved = shiftRosterRepository.update { NurseCalendar.adding(it.loaded(day, keepFrom), shifts) }
                recordCare(CareKind.SLEEP_PLAN)
                if (saved.remindBeforeEachShift) scheduleRosterReminders(saved, plannerCommute(), now)
                syncRosterTimedReminders(now)
                noteShiftSaved()
                container.refreshNextShiftWidget()
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    // Care points, streaks and the plant (docs/NURSE-PROGRESS.md)

    private val _progressAccess = MutableStateFlow(false)

    /**
     * Whether actions earn care points: only with a subscription. The free snapshot, the first
     * session's free look and "After a hard shift" stay free but earn nothing until then.
     */
    fun setProgressAccess(on: Boolean) {
        val was = _progressAccess.value
        _progressAccess.value = on && AppEdition.isNurse
        // The app opened with access: a level-up held on an earlier hard-shift day shows now.
        if (!was && _progressAccess.value) {
            viewModelScope.launch {
                progressStart?.join()
                showHeldLevelUp()?.join()
            }
        }
    }

    /** The saved log, goal and switches: null until read (and always in Burnout Guard). */
    val progressRecord: StateFlow<NurseProgressRecord?> =
        (if (AppEdition.isNurse) nurseProgressRepository.record else flowOf(null))
            .catch { emit(null) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /** Today's progress: null until read (and always in Burnout Guard). */
    val careProgress: StateFlow<CareProgress?> = combine(progressRecord, today) { record, day ->
        record?.let { NurseProgress.progress(it.events, day, it.goal, it.timeOff) }
    }.stateIn(viewModelScope, SharingStarted.Eagerly, null)

    private var nextMomentId = 0L
    private val _careMoments = MutableStateFlow<List<QueuedCareMoment>>(emptyList())
    /** The toast, goal moment and level-up sheet waiting to show, first one first. */
    val careMoments: StateFlow<List<QueuedCareMoment>> = _careMoments.asStateFlow()

    /** The moment with [id] has been shown (or dismissed). */
    fun careMomentDone(id: Long) {
        _careMoments.value = _careMoments.value.filterNot { it.id == id }
    }

    private val _shieldUsed = MutableStateFlow<DayKey?>(null)
    /** Today's quiet row after a shield was used: the shielded day, worked out once when the app opens. */
    val shieldUsed: StateFlow<DayKey?> = _shieldUsed.asStateFlow()

    /** Today showed the shield row: it is not shown again for that day. */
    fun shieldUsedShown(): kotlinx.coroutines.Job? {
        val day = _shieldUsed.value ?: return null
        return viewModelScope.launch {
            try {
                nurseProgressRepository.update { it.copy(shieldSeen = maxOf(it.shieldSeen ?: day, day)) }
            } catch (_: Exception) {
                // Shown again on a later open at worst.
            }
        }
    }

    /** SB-01: the one-time US spelling of saved credential names. Its job, for tests. */
    val usSpellingMigration: kotlinx.coroutines.Job? = if (AppEdition.isNurse) {
        viewModelScope.launch {
            try {
                nurseToolsRepository.migrateUsSpelling()
            } catch (e: kotlinx.coroutines.CancellationException) {
                throw e
            } catch (_: Exception) {
                // Tried again on the next start.
            }
        }
    } else {
        null
    }

    /** The one-time rebuild of earlier events from stored data, then the shield row. Its job, for tests. */
    val progressStart: kotlinx.coroutines.Job? = if (AppEdition.isNurse) {
        viewModelScope.launch {
            try {
                backfillCareEvents()
                val record = nurseProgressRepository.current()
                val day = clock()
                _shieldUsed.value = NurseProgress.shieldToShow(NurseProgress.progress(record.events, day, record.goal, record.timeOff), day, record.shieldSeen)
            } catch (e: kotlinx.coroutines.CancellationException) {
                throw e
            } catch (_: Exception) {
                // Care points are a nice-to-have; nothing to tell the user.
            }
        }
    } else {
        null
    }

    /**
     * When the feature first ships, earlier events are rebuilt from data already stored, once.
     * What the rebuilt history reaches is not celebrated (no level-up sheet, no shield row).
     */
    private suspend fun backfillCareEvents() {
        if (nurseProgressRepository.current().backfilled) return
        val checkIns = repository.checkIns().map { it.day }
        val breathing = repository.observeBreathingDays().first()
        val good = goodThingsRepository.current().entries.map { it.date }
        val tools = nurseToolsRepository.current()
        val maps = nurseMapRepository.current().results.map { it.date }
        val day = clock()
        nurseProgressRepository.update { record ->
            if (record.backfilled) return@update record
            val events = NurseProgress.backfill(
                existing = record.events, checkIns = checkIns, breathingDays = breathing, goodThings = good,
                hardShifts = tools.hardShifts.map { it.date }, mapResults = maps, ceEntries = tools.ceEntries.map { it.date },
            )
            val progress = NurseProgress.progress(events, day, record.goal)
            record.copy(
                events = events, backfilled = true,
                levelSeen = maxOf(record.levelSeen, progress.level),
                shieldSeen = progress.shieldedDays.lastOrNull()?.let { d -> record.shieldSeen?.let { maxOf(it, d) } ?: d } ?: record.shieldSeen,
            )
        }
    }

    /**
     * Records one action for care points on [day] (subscribers only) and queues what it shows:
     * the toast or the goal moment, then the level-up sheet. Past the day's cap for its kind
     * nothing is added. Returns the save's job.
     */
    fun recordCare(kind: CareKind, day: DayKey = clock()): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse || !_progressAccess.value) return null
        return viewModelScope.launch {
            try {
                // A day with a hard-shift entry is quiet (docs/SHIFTBLOOM-FIRST-WEEK.md A.1): the
                // event counts, so the streak holds, but nothing is celebrated. A level-up waits.
                val quiet = isQuietDay(day)
                var reward: CareReward? = null
                var simple = false
                nurseProgressRepository.update { record ->
                    reward = null
                    simple = record.simpleMode
                    if (record.events.count { it.date == day && it.kind == kind } >= kind.perDay) return@update record
                    val event = CareEvent(day, kind)
                    val r = NurseProgress.reward(record.events, event, day, record.goal, record.goalMomentDay, record.levelSeen, quiet, record.timeOff)
                    reward = r
                    record.copy(
                        events = record.events + event,
                        goalMomentDay = if (r?.goalMoment == true) day else record.goalMomentDay,
                        // A quiet level-up is not seen yet: it shows on a later date.
                        levelSeen = if (r?.quiet == true) record.levelSeen else maxOf(record.levelSeen, r?.level ?: record.levelSeen),
                    )
                }
                // SB-10: Simple mode records the event but celebrates nothing.
                if (!simple) reward?.moments()?.let { moments ->
                    _careMoments.value = _careMoments.value + moments.map { QueuedCareMoment(nextMomentId++, it) }
                }
            } catch (e: kotlinx.coroutines.CancellationException) {
                throw e
            } catch (_: Exception) {
                // Care points are a nice-to-have; nothing to tell the user.
            }
        }
    }

    /** True when [day] has a saved "After a hard shift" entry: no celebrations that day. */
    private suspend fun isQuietDay(day: DayKey): Boolean =
        withContext(Dispatchers.IO) { nurseToolsRepository.current().hardShifts.any { it.date == day } }

    /**
     * A level-up held back on a hard-shift day (docs/SHIFTBLOOM-FIRST-WEEK.md A.1): shown when the
     * app is opened (or comes back) on a later date that is not quiet itself. Its job, for tests.
     */
    fun showHeldLevelUp(): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse || !_progressAccess.value) return null
        return viewModelScope.launch {
            try {
                val day = clock()
                val quiet = isQuietDay(day)
                var moment: CareMoment? = null
                nurseProgressRepository.update { record ->
                    moment = null
                    val progress = NurseProgress.progress(record.events, day, record.goal, record.timeOff)
                    val from = NurseProgress.pendingLevelUp(progress, record.levelSeen, quiet) ?: return@update record
                    moment = CareMoment.LevelUp(from, progress.level, progress.levelName)
                    record.copy(levelSeen = progress.level)
                }
                moment?.let { _careMoments.value = _careMoments.value + QueuedCareMoment(nextMomentId++, it) }
            } catch (e: kotlinx.coroutines.CancellationException) {
                throw e
            } catch (_: Exception) {
                // Shown on a later open at worst.
            }
        }
    }

    // Growth (docs/SHIFTBLOOM-GROWTH.md): the store review prompt and the share card

    /** Records the first open, once, for the review policy. Its job, for tests. */
    val firstOpenNoted: kotlinx.coroutines.Job? = if (AppEdition.isNurse) {
        viewModelScope.launch {
            try {
                container.reviewRepository.noteFirstOpen(clock())
            } catch (e: kotlinx.coroutines.CancellationException) {
                throw e
            } catch (_: Exception) {
                // Recorded on a later open at worst.
            }
        }
    } else {
        null
    }

    /**
     * A happy moment just ended (the goal moment closed, "Keep going" on the level-up sheet, or
     * the New milestone row). When [ReviewPolicy] says yes, asks Google Play's review prompt over
     * [activity] and records today. Returns the job, for tests.
     */
    fun reviewMoment(moment: ReviewMoment, activity: Activity?): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse || activity == null) return null
        return viewModelScope.launch {
            try {
                val day = clock()
                val review = container.reviewRepository.current()
                val progress = nurseProgressRepository.current().let { NurseProgress.progress(it.events, day, it.goal, it.timeOff) }
                val state = ReviewState(
                    firstOpen = review.firstOpen ?: day,
                    asks = review.asks,
                    lastHardShift = nurseToolsRepository.current().hardShifts.maxOfOrNull { it.date },
                    todayMood = repository.checkIns().lastOrNull { it.day == day }?.mood,
                    streak = progress.streak,
                )
                if (!ReviewPolicy.shouldAsk(state, moment, day)) return@launch
                container.reviewRepository.recordAsk(day)
                container.storeReview.ask(activity)
            } catch (e: kotlinx.coroutines.CancellationException) {
                throw e
            } catch (_: Exception) {
                // A review prompt is a nice-to-have; nothing to tell the user.
            }
        }
    }

    /** What the share card shows (the level, streak, care points and milestones, nothing else), or null before it is read. */
    fun shareCardData(): ShareCardData? {
        val progress = careProgress.value ?: return null
        return ShareCardData(
            level = progress.level, levelName = progress.levelName, streak = progress.streak,
            total = progress.total, milestones = milestones.value?.reached?.size ?: 0,
        )
    }

    /** Settings' "Daily care goal": 10, 20, 30 or 50. */
    fun setCareGoal(goal: Int): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse || goal !in NurseProgress.GOALS) return null
        return viewModelScope.launch {
            try {
                nurseProgressRepository.update { it.copy(goal = goal) }
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /** Settings' "Streak reminder". Returns false (and leaves it off) when notifications aren't allowed. */
    fun setStreakReminder(on: Boolean): Boolean {
        if (!AppEdition.isNurse) return false
        val scheduler = container.reminderScheduler
        val allowed = !on || scheduler.canPostNotifications()
        viewModelScope.launch {
            try {
                val saved = nurseProgressRepository.update { it.copy(reminderEnabled = on && allowed) }
                if (saved.reminderEnabled) {
                    val (roster, commute) = container.rosterAndCommute()
                    scheduler.scheduleStreakReminder(target = container.streakReminderTime(roster, commute, ZonedDateTime.now()))
                } else {
                    scheduler.cancelStreakReminder()
                }
            } catch (_: IllegalStateException) {
                // WorkManager isn't available (only in some test setups).
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
        return allowed
    }

    /** PRODUCT-v3 "Week in review": the last 7 days against the 7 before. */
    val weekReview: StateFlow<WeekReview> =
        combine(checkIns, breathingDays, today) { list, breathing, day -> WeekReview.make(list, breathing, day) }
            .stateIn(viewModelScope, SharingStarted.Eagerly, WeekReview.make(emptyList(), emptyList(), clock()))

    val outlook: StateFlow<Outlook> = combine(checkIns, today) { list, day -> OutlookEngine.outlook(list, day) }
        .flowOn(Dispatchers.Default)
        .stateIn(viewModelScope, SharingStarted.Eagerly, Outlook.NeedMoreData(0, 14, 14))

    private val _whatIfChoices = MutableStateFlow<Map<WhatIfKind, DayChoice>>(emptyMap())
    val whatIfChoices: StateFlow<Map<WhatIfKind, DayChoice>> = _whatIfChoices.asStateFlow()

    /** The four What if results, keyed by kind. */
    val whatIf: StateFlow<Map<WhatIfKind, WhatIf>> =
        combine(checkIns, today, breathingDays, whatIfChoices) { list, day, breathing, choices ->
            WhatIfKind.entries.associateWith { kind ->
                val choice = choices[kind] ?: DayChoice()
                when (kind) {
                    WhatIfKind.LUNCH, WhatIfKind.BREATHING ->
                        WhatIfEngine.habit(kind, list, day, breathing, choice.current, choice.target)
                    WhatIfKind.DOWNTIME -> WhatIfEngine.downtime(list, day, choice.current, choice.target)
                    WhatIfKind.SLEEP -> WhatIfEngine.sleep(list, day)
                }
            }
        }
            .flowOn(Dispatchers.Default)
            .stateIn(viewModelScope, SharingStarted.Eagerly, emptyMap())

    /** The exact summary that would be shared this week if the user opted in. */
    val insightPreview: StateFlow<AnonymousWeeklyInsight?> =
        combine(checkIns, today, settings) { list, day, saved ->
            val field = saved?.professionalField.orEmpty()
            AnonymousWeeklyInsight.build(list, day, field.ifEmpty { null })
        }.stateIn(viewModelScope, SharingStarted.Eagerly, null)

    /**
     * After onboarding, a user without a subscription does their first check-in
     * and then sees Today with its nudge for the rest of this session. The
     * paywall comes on the next launch or when they leave Today.
     */
    private val _firstCheckInGrace = MutableStateFlow(false)
    val firstCheckInGrace: StateFlow<Boolean> = _firstCheckInGrace.asStateFlow()

    fun endFirstCheckInGrace() {
        _firstCheckInGrace.value = false
    }

    fun clearError() {
        _errorMessage.value = null
    }

    fun refreshForNewDay() {
        val now = clock()
        if (now != _today.value) {
            _today.value = now
            // Back on a new day: a level-up held on a hard-shift day can show now.
            showHeldLevelUp()
        }
    }

    fun saveCheckIn(
        sleep: Int,
        energy: Int,
        mood: Int,
        bodySignals: Set<BodySignal>,
        hadDowntime: Boolean,
        tookLunchBreak: Boolean?,
        firstCheckIn: Boolean = false,
        shift: ShiftType? = null,
        shiftLength: ShiftLength? = null,
        stayedLate: Boolean? = null,
    ) {
        refreshForNewDay()
        val day = _today.value
        val checkIn = CheckIn(
            day = day, sleep = sleep, energy = energy, mood = mood,
            bodySignals = bodySignals, hadDowntime = hadDowntime, tookLunchBreak = tookLunchBreak,
            shift = shift, shiftLength = shiftLength, stayedLate = stayedLate,
        )
        if (firstCheckIn) _firstCheckInGrace.value = true
        viewModelScope.launch {
            try {
                // One nudge per day: editing today's answers keeps the nudge already shown.
                repository.saveCheckInAndPickNudge(checkIn, day)
                container.refreshWidget()
                recordCare(CareKind.CHECK_IN, day)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /**
     * The user finished all six breaths (or a guided session, or the breathing garden). It earns
     * care points as [kind]: a session, or an Unwind game for the garden.
     */
    fun recordBreathingSession(kind: CareKind = CareKind.SESSION) {
        val day = clock()
        viewModelScope.launch {
            try {
                repository.recordBreathingSession(day)
            } catch (_: Exception) {
                // The breathing log is a nice-to-have; nothing to tell the user.
            }
        }
        recordCare(kind, day)
    }

    /** A finished Unwind game (bubbles or calm match; the garden goes through [recordBreathingSession]). */
    fun recordUnwindGame() {
        recordCare(CareKind.UNWIND)
    }

    /**
     * Puts the answers on the burnout map, saves the result for today (with the profile)
     * and returns it straight away, so the map can show without waiting for the save. [check]
     * is which check the answers came from (a Quick check leaves unasked items null).
     */
    fun saveNurseMap(
        profile: NurseProfile,
        answers: List<Int?>,
        comparison: Int?,
        check: MapCheck = MapCheck.FULL,
    ): NurseMapEvaluation {
        val evaluation = NurseMap.evaluate(profile, answers)
        val result = NurseMapResult(
            date = clock(), cbiScore = evaluation.cbiScore, likelihood = evaluation.likelihood,
            percentile = evaluation.percentile, level = evaluation.level, comparison = comparison, check = check,
        )
        viewModelScope.launch {
            try {
                nurseMapRepository.save(profile, result)
                recordCare(CareKind.MAP_RESULT, result.date)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
        return evaluation
    }

    /** Saves the "Your plan" choices on "Where you could be" with the map. */
    fun saveNurseMapPlan(plan: NurseMapPlan) {
        if (!AppEdition.isNurse) return
        viewModelScope.launch {
            try {
                nurseMapRepository.savePlan(plan)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /** The snapshot intro's "Skip for now": not offered again. */
    fun skipSnapshot() {
        viewModelScope.launch { settingsRepository.setSnapshotSkipped(true) }
    }

    /**
     * Saves the shift sleep planner's inputs and (re)schedules the reminders whose switch is
     * on, for the times now shown. A reminder that can't be set (its time has passed, or
     * notifications are off) is switched off. Returns what happened to each switched-on one.
     */
    fun saveShiftSleep(settings: ShiftSleepSettings, now: ZonedDateTime = ZonedDateTime.now()): Map<PlannerReminder, PlannerReminderResult> {
        if (!AppEdition.isNurse) return emptyMap()
        val scheduler = container.reminderScheduler
        val plan = settings.plan
        val results = mutableMapOf<PlannerReminder, PlannerReminderResult>()
        // "Remind me before each shift" already reminds about this shift: one reminder, not two.
        val covered = shiftRoster.value?.coversPlannerShift(settings, now) == true
        for (reminder in PlannerReminder.entries) {
            if (!reminder.isOn(settings)) {
                cancelPlannerReminder(reminder)
                continue
            }
            val minute = plan?.minute(reminder.item)
            results[reminder] = if (minute == null) {
                cancelPlannerReminder(reminder)
                PlannerReminderResult.PASSED
            } else if (covered && settings.timeOf(minute, now.zone).isAfter(now)) {
                cancelPlannerReminder(reminder)
                PlannerReminderResult.SET
            } else {
                try {
                    scheduler.scheduleShiftReminder(reminder.kind, settings.timeOf(minute, now.zone))
                } catch (_: IllegalStateException) {
                    // WorkManager isn't available (only in some test setups).
                    PlannerReminderResult.NOTIFICATIONS_OFF
                }
            }
        }
        val saved = PlannerReminder.entries.fold(settings) { acc, r ->
            if (results[r] == null || results[r] == PlannerReminderResult.SET) acc else r.turnedOff(acc)
        }
        viewModelScope.launch {
            try {
                shiftSleepRepository.save(saved)
                recordCare(CareKind.SLEEP_PLAN)
                // The per-shift reminders use the planner's commute.
                val roster = shiftRosterRepository.current()
                if (roster.remindBeforeEachShift) scheduleRosterReminders(roster, saved.commute, now)
                // The Next shift widget's sleep times use the planner's commute too.
                container.refreshNextShiftWidget()
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
        return results
    }

    // My shifts

    /** Saves [shift] on [date] ("Off" when null) and, while the switch is on, reschedules the per-shift reminders. */
    fun saveRosterShift(date: DayKey, shift: RosterShift?, now: ZonedDateTime = ZonedDateTime.now()) {
        if (!AppEdition.isNurse) return
        viewModelScope.launch {
            try {
                val day = DayKey(now.toLocalDate())
                val keepFrom = nurseToolsRepository.current().pay.previousPeriodStart(day)
                val saved = shiftRosterRepository.update { it.loaded(day, keepFrom).setting(date, shift) }
                // A shift added (not "Off").
                if (shift != null) recordCare(CareKind.SLEEP_PLAN)
                if (saved.remindBeforeEachShift) scheduleRosterReminders(saved, plannerCommute(), now)
                syncRosterTimedReminders(now)
                if (shift != null) noteShiftSaved()
                container.refreshNextShiftWidget()
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /**
     * "Remind me before each shift". Turning it on schedules the caffeine and wind-down
     * reminders for every upcoming shift; off cancels them. Returns false (and leaves the
     * switch off) when notifications aren't allowed.
     */
    fun setRosterReminders(on: Boolean, now: ZonedDateTime = ZonedDateTime.now()): Boolean {
        if (!AppEdition.isNurse) return false
        val allowed = !on || container.reminderScheduler.canPostNotifications()
        if (!on || !allowed) cancelRosterReminders()
        viewModelScope.launch {
            try {
                val saved = shiftRosterRepository.update { it.copy(remindBeforeEachShift = on && allowed) }
                if (saved.remindBeforeEachShift) scheduleRosterReminders(saved, plannerCommute(), now)
                // The planner's own reminders step aside for a covered shift, or come back.
                syncRosterTimedReminders(now)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
        return allowed
    }

    private suspend fun plannerCommute(): Int = shiftSleepRepository.current()?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE

    private fun scheduleRosterReminders(roster: ShiftRoster, commute: Int, now: ZonedDateTime) {
        try {
            container.reminderScheduler.scheduleRosterReminders(rosterReminders(roster, commute, now))
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }
    }

    private fun cancelRosterReminders() {
        try {
            container.reminderScheduler.cancelRosterReminders()
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }
    }

    // Three good things

    /** Saves tonight's (or [date]'s) three good things, replacing any entry for that date. */
    fun saveGoodThings(date: DayKey, items: List<GoodThing>) {
        if (!AppEdition.isNurse) return
        viewModelScope.launch {
            try {
                goodThingsRepository.update { it.saving(date, items) }
                if (items.isNotEmpty()) recordCare(CareKind.GOOD_THINGS)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /** "Remind me each evening". Returns false (and leaves it off) when notifications aren't allowed. */
    fun setGoodThingsReminder(enabled: Boolean): Boolean {
        if (!AppEdition.isNurse) return false
        val scheduler = container.reminderScheduler
        val allowed = !enabled || scheduler.canPostNotifications()
        viewModelScope.launch {
            try {
                val saved = goodThingsRepository.update { it.copy(reminderEnabled = enabled && allowed) }
                if (saved.reminderEnabled) scheduleGoodThings(saved.reminderHour, saved.reminderMinute)
                else scheduler.cancelGoodThingsReminder()
            } catch (_: IllegalStateException) {
                // WorkManager isn't available (only in some test setups).
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
        return allowed
    }

    fun setGoodThingsReminderTime(hour: Int, minute: Int) {
        if (!AppEdition.isNurse) return
        viewModelScope.launch {
            try {
                val saved = goodThingsRepository.update { it.copy(reminderHour = hour.coerceIn(0, 23), reminderMinute = minute.coerceIn(0, 59)) }
                if (saved.reminderEnabled) scheduleGoodThings(saved.reminderHour, saved.reminderMinute)
            } catch (_: IllegalStateException) {
                // WorkManager isn't available (only in some test setups).
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /** The evening reminder at [hour]:[minute], moved or skipped around the roster (B.6). */
    private suspend fun scheduleGoodThings(hour: Int, minute: Int) {
        val (roster, commute) = container.rosterAndCommute()
        container.reminderScheduler.scheduleGoodThingsReminder(
            hour, minute, target = eveningReminderTime(roster, commute, hour, minute, ZonedDateTime.now()),
        )
    }

    // Nurse tools (docs/NURSE-TOOLS.md)

    private fun updateTools(change: (NurseToolsRecord) -> NurseToolsRecord, after: (NurseToolsRecord) -> Unit = {}) {
        if (!AppEdition.isNurse) return
        viewModelScope.launch {
            try {
                after(nurseToolsRepository.update(change))
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    /** Saves "Pay settings". */
    fun savePaySettings(settings: PaySettings) = updateTools({ it.copy(paySettings = settings) })

    /** Adds or changes a licence or certification, and reschedules the reminders. */
    fun saveCredential(credential: Credential, now: ZonedDateTime = ZonedDateTime.now()) =
        updateTools({ it.saving(credential) }) { scheduleCredentialReminders(it, now) }

    /** Deletes a credential and its CE entries, with its reminders. */
    fun deleteCredential(id: String, now: ZonedDateTime = ZonedDateTime.now()) =
        updateTools({ it.deleting(id) }) { scheduleCredentialReminders(it, now) }

    /** "Renewed": a new expiry date; the old CE entries stay. */
    fun renewCredential(id: String, expires: DayKey, now: ZonedDateTime = ZonedDateTime.now()) =
        updateTools({ it.renewing(id, expires) }) { scheduleCredentialReminders(it, now) }

    fun addCeEntry(entry: CeEntry) = updateTools({ it.adding(entry) }) { recordCare(CareKind.CE_LOGGED) }

    /** A credential's reminder switch. Returns false (and leaves it off) when turning on isn't allowed. */
    fun setCredentialReminders(id: String, on: Boolean, now: ZonedDateTime = ZonedDateTime.now()): Boolean {
        if (!AppEdition.isNurse) return false
        val allowed = !on || container.reminderScheduler.canPostNotifications()
        updateTools({ record -> record.credential(id)?.let { record.saving(it.copy(reminders = on && allowed)) } ?: record }) {
            scheduleCredentialReminders(it, now)
        }
        return allowed
    }

    private fun scheduleCredentialReminders(record: NurseToolsRecord, now: ZonedDateTime) {
        try {
            container.reminderScheduler.scheduleCredentialReminders(credentialReminders(record, now))
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }
    }

    /** "After a hard shift" step 5: saves today's feelings and note, privately. */
    fun saveHardShift(feelings: List<String>, note: String) {
        refreshForNewDay()
        val entry = HardShiftEntry(_today.value, feelings, note.take(HardShiftEntry.MAX_NOTE))
        updateTools({ it.savingHardShift(entry) }) { recordCare(CareKind.HARD_SHIFT) }
    }

    /** "I'm OK" on the next-day card. */
    fun dismissHardShiftCard() {
        val day = _today.value
        updateTools({ it.copy(hardShiftCardDismissed = day) })
    }

    private fun cancelPlannerReminder(reminder: PlannerReminder) {
        try {
            container.reminderScheduler.cancelShiftReminder(reminder.kind)
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }
    }

    // -----------------------------------------------------------------------------------------
    // Simple mode and Time off (docs/SHIFTBLOOM-TRUST.md SB-10)
    // -----------------------------------------------------------------------------------------

    /** Simple mode on or off; care events are still recorded either way. Returns the save's job. */
    fun setSimpleMode(on: Boolean): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse) return null
        return viewModelScope.launch {
            nurseProgressRepository.update { it.copy(simpleMode = on, simpleOfferShown = true) }
            // Nothing celebrates while it is on.
            if (on) _careMoments.value = emptyList()
            // The check-in widget's streak line follows the switch.
            container.refreshWidget()
        }
    }

    /**
     * The Simple mode offer on the first level-up sheet was answered ("Hide them" turns Simple
     * mode on), or just shown (false, as for "Keep it"): either way it is not offered again.
     */
    fun simpleOfferAnswered(hide: Boolean): kotlinx.coroutines.Job? =
        if (hide) setSimpleMode(true) else viewModelScope.launch { nurseProgressRepository.update { it.copy(simpleOfferShown = true) } }

    /**
     * Saves a Time off range from [start] to [end] (both included). Days already past can't be
     * paused afterwards (that would rewrite the streak), so a new range starts today at the
     * earliest, and editing the current range keeps its own start. It replaces the current and
     * upcoming ones; the days already past stay as they were, so the streak stays right.
     */
    fun saveTimeOff(start: DayKey, end: DayKey): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse) return null
        val day = clock()
        return viewModelScope.launch {
            nurseProgressRepository.update { record -> record.copy(timeOff = timeOffAfterSave(record.timeOff, start, end, day)) }
        }
    }

    /** "End time off now": the current range ends yesterday (or goes, if it started today). Upcoming ranges go too. */
    fun endTimeOffNow(): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse) return null
        val day = clock()
        return viewModelScope.launch {
            nurseProgressRepository.update { record -> record.copy(timeOff = pastTimeOff(record.timeOff, day)) }
        }
    }

    /** Returns the delete's job, so callers (tests) can wait for every store to be cleared. */
    fun deleteAllData(): kotlinx.coroutines.Job {
        if (AppEdition.isNurse) {
            // Each cancel on its own: one that fails (for example WorkManager not being
            // available) must not stop the others or the delete itself.
            listOf(
                { PlannerReminder.entries.forEach(::cancelPlannerReminder) },
                { cancelRosterReminders() },
                { container.reminderScheduler.cancelCredentialReminders() },
                { container.reminderScheduler.cancelGoodThingsReminder() },
            ).forEach { cancel -> runCatching(cancel) }
        }
        return viewModelScope.launch {
            // Every store is cleared even if another one fails; the error shows once.
            val steps = buildList<suspend () -> Unit> {
                if (AppEdition.isNurse) {
                    add { shiftRosterRepository.clear() }
                    add { goodThingsRepository.clear() }
                    add { nurseToolsRepository.clear() }
                    // The chosen calendars and the milestones already announced.
                    add { nurseCalendarRepository.clear() }
                    add {
                        _newMilestone.value = null
                        milestonesAtOpen = emptyList()
                    }
                    // The care points log, Time off and what was shown (the goal, the reminder switch and Simple mode stay).
                    add { nurseProgressRepository.clear() }
                    // The stored access facts (docs/SHIFTBLOOM-TRUST.md 0.2).
                    add { settingsRepository.clearAccess() }
                    add {
                        _careMoments.value = emptyList()
                        _shieldUsed.value = null
                    }
                    // The free snapshot can be offered again.
                    add { settingsRepository.setSnapshotSkipped(false) }
                    // The first open and the store review asks (never in the export).
                    add { container.reviewRepository.clear() }
                    // The shifts (.ics) and progress card last shared, left in the cache.
                    add { withContext(Dispatchers.IO) { container.deleteSharedFiles() } }
                }
                add { shiftSleepRepository.clear() }
                add { nurseMapRepository.clear() }
                add { repository.deleteAll() }
                add { container.refreshWidget() }
            }
            var failed = false
            for (step in steps) {
                try {
                    step()
                } catch (e: kotlinx.coroutines.CancellationException) {
                    throw e
                } catch (_: Exception) {
                    failed = true
                }
            }
            if (failed) _errorMessage.value = container.string(R.string.error_delete)
        }
    }

    /** Writes the JSON export to a file the user picked. */
    fun exportData(resolver: ContentResolver, uri: Uri) {
        viewModelScope.launch {
            try {
                val json = repository.exportJson(
                    nurseMap = if (AppEdition.isNurse) nurseMapRepository.current() else NurseMapRecord(),
                    shiftSleep = if (AppEdition.isNurse) shiftSleepRepository.current() else null,
                    myShifts = if (AppEdition.isNurse) shiftRosterRepository.current() else ShiftRoster(),
                    goodThings = if (AppEdition.isNurse) goodThingsRepository.current() else GoodThingsRecord(),
                    nurseTools = if (AppEdition.isNurse) nurseToolsRepository.current() else NurseToolsRecord(),
                    seenMilestones = if (AppEdition.isNurse) nurseCalendarRepository.current().seenMilestones else emptyList(),
                    careEvents = if (AppEdition.isNurse) nurseProgressRepository.current().events else emptyList(),
                    timeOff = if (AppEdition.isNurse) nurseProgressRepository.current().timeOff else emptyList(),
                    simpleMode = AppEdition.isNurse && nurseProgressRepository.current().simpleMode,
                    access = if (AppEdition.isNurse) settingsRepository.current().storedAccess() else null,
                )
                withContext(Dispatchers.IO) {
                    resolver.openOutputStream(uri, "wt")?.use { it.write(json.toByteArray(Charsets.UTF_8)) }
                        ?: throw IOException("No output stream")
                }
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_export)
            }
        }
    }

    fun setWhatIfCurrent(kind: WhatIfKind, value: Int) {
        _whatIfChoices.value = _whatIfChoices.value.toMutableMap().apply {
            val old = this[kind] ?: DayChoice()
            val current = value.coerceIn(0, 7)
            // The aim is never below where you are now.
            put(kind, DayChoice(current = current, target = old.target?.coerceAtLeast(current)))
        }
    }

    fun setWhatIfTarget(kind: WhatIfKind, value: Int, currentShown: Int) {
        _whatIfChoices.value = _whatIfChoices.value.toMutableMap().apply {
            val old = this[kind] ?: DayChoice()
            val current = old.current ?: currentShown
            put(kind, DayChoice(current = current, target = value.coerceIn(0, 7).coerceAtLeast(current)))
        }
    }

    // Settings

    /** Shiftbloom has no insights setting (docs/SHIFTBLOOM-TRUST.md SB-03): a no-op there. */
    fun setShareAnonymousInsights(value: Boolean) = viewModelScope.launch {
        if (!AppEdition.isNurse) settingsRepository.setShareAnonymousInsights(value)
    }
    fun setProfessionalField(value: String) = viewModelScope.launch { settingsRepository.setProfessionalField(value) }

    fun completeOnboarding(wantsReminder: Boolean, hour: Int, minute: Int) {
        viewModelScope.launch {
            settingsRepository.setReminderTime(hour, minute)
            val allowed = wantsReminder && container.reminderScheduler.canPostNotifications()
            settingsRepository.setReminderEnabled(allowed)
            if (allowed) container.reminderScheduler.scheduleMorningReminder(hour, minute)
            // Shiftbloom (docs/SHIFTBLOOM-FIRST-WEEK.md A.4): the reminder is offered on Today after the first check-in.
            if (AppEdition.isNurse && !allowed) settingsRepository.setReminderCardPending(true)
            settingsRepository.setHasOnboarded(true)
        }
    }

    /**
     * Today's "Same time tomorrow?" card (A.4): "Remind me" ([remind], permission already asked)
     * turns on the daily reminder at [hour]:[minute]; "Not now" doesn't. Either answer hides the
     * card for good. Returns false when the reminder couldn't be turned on (notifications off).
     */
    fun answerReminderCard(remind: Boolean, hour: Int, minute: Int): Boolean {
        val scheduler = container.reminderScheduler
        val allowed = remind && scheduler.canPostNotifications()
        viewModelScope.launch {
            try {
                settingsRepository.setReminderCardPending(false)
                if (allowed) {
                    settingsRepository.setReminderTime(hour, minute)
                    settingsRepository.setReminderEnabled(true)
                    scheduler.scheduleMorningReminder(hour, minute)
                }
            } catch (_: IllegalStateException) {
                // WorkManager isn't available (only in some test setups).
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
        return allowed || !remind
    }

    /** Returns false (and leaves the reminder off) when notifications aren't allowed. */
    fun setReminderEnabled(enabled: Boolean): Boolean {
        val scheduler = container.reminderScheduler
        val allowed = !enabled || scheduler.canPostNotifications()
        viewModelScope.launch {
            settingsRepository.setReminderEnabled(enabled && allowed)
            val saved = settingsRepository.current()
            if (enabled && allowed) scheduler.scheduleMorningReminder(saved.reminderHour, saved.reminderMinute)
            else scheduler.cancelMorningReminder()
        }
        return allowed
    }

    fun setReminderTime(hour: Int, minute: Int) {
        viewModelScope.launch {
            settingsRepository.setReminderTime(hour, minute)
            if (settingsRepository.current().reminderEnabled) {
                container.reminderScheduler.scheduleMorningReminder(hour, minute)
            }
        }
    }

    fun setWeeklyRecapEnabled(enabled: Boolean): Boolean {
        val scheduler = container.reminderScheduler
        val allowed = !enabled || scheduler.canPostNotifications()
        viewModelScope.launch {
            settingsRepository.setWeeklyRecapEnabled(enabled && allowed)
            if (enabled && allowed) scheduler.scheduleWeeklyRecap() else scheduler.cancelWeeklyRecap()
        }
        return allowed
    }

    /** Re-creates any reminder jobs that are missing (for example after the app was updated). */
    fun syncReminders() {
        viewModelScope.launch {
            try {
                container.reminderScheduler.sync(settingsRepository.current())
                container.syncNurseReminders()
            } catch (_: IllegalStateException) {
                // WorkManager isn't available (only in some test setups).
            }
        }
    }

    /** One reminder at 12:30 today. False if it's past 12:30 or notifications are off. */
    fun scheduleLunchReminder(): Boolean = container.reminderScheduler.scheduleLunchReminder()

    /** Shiftbloom: one reminder 4 hours from now. Its time, or null if notifications are off. */
    fun scheduleBreakReminder(): ZonedDateTime? = container.reminderScheduler.scheduleBreakReminder()

    /**
     * Shiftbloom's break nudge (docs/SHIFTBLOOM-FIRST-WEEK.md B.5): with a shift in My shifts that
     * hasn't started yet or is under way, 4 hours into it (or 4 hours from now once that has
     * passed); otherwise 4 hours from now. Its time, or null if notifications are off.
     */
    fun scheduleShiftBreakReminder(now: ZonedDateTime = ZonedDateTime.now()): ZonedDateTime? {
        val roster = shiftRoster.value ?: return scheduleBreakReminder()
        val target = rosterBreakReminder(roster, plannerCommuteNow(), now) ?: return scheduleBreakReminder()
        return container.reminderScheduler.scheduleBreakReminderAt(target)
    }

    /** The planner's commute as already read (the default until then). */
    fun plannerCommuteNow(): Int = shiftSleep.value?.settings?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE

    /**
     * D.14: subscribing from the snapshot or the personal paywall without a saved plan saves the
     * standard plan (3 days a week, no changes; SB-02), so My plan shows what the paywall promised.
     */
    fun saveSnapshotPlanIfNone(plan: NurseMapPlan): kotlinx.coroutines.Job? {
        if (!AppEdition.isNurse) return null
        return viewModelScope.launch {
            try {
                val record = nurseMapRepository.current()
                if (record.plan == null && record.latest != null) nurseMapRepository.savePlan(plan)
            } catch (_: Exception) {
                _errorMessage.value = container.string(R.string.error_save)
            }
        }
    }

    private val _widgetTip = MutableStateFlow(false)
    /** E.19: the one-time Next shift widget tip, after the first shift saved to My shifts. */
    val widgetTip: StateFlow<Boolean> = _widgetTip.asStateFlow()

    fun dismissWidgetTip() {
        _widgetTip.value = false
    }

    /** Shows the widget tip once: the first time a shift is saved to My shifts. */
    private suspend fun noteShiftSaved() {
        // Off the main thread: settings are read and written while the roster save goes on.
        val first = withContext(Dispatchers.IO) {
            if (settingsRepository.current().widgetTipShown) {
                false
            } else {
                settingsRepository.setWidgetTipShown(true)
                true
            }
        }
        if (first) _widgetTip.value = true
    }

    /** After a roster change: the evening and planner reminders follow the new shifts (B.6). */
    private suspend fun syncRosterTimedReminders(now: ZonedDateTime) {
        try {
            withContext(Dispatchers.IO) { container.syncRosterTimedReminders(ExistingWorkPolicy.REPLACE, keepRunning = true, now = now) }
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }
    }

    companion object {
        fun factory(container: AppContainer): ViewModelProvider.Factory = viewModelFactory {
            initializer { AppViewModel(container) }
        }
    }
}
