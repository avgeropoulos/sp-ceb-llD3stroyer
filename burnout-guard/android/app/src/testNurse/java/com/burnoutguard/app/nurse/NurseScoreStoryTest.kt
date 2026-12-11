package com.burnoutguard.app.nurse

import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollTo
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.showsScoreHistory
import com.burnoutguard.app.ui.screens.weekStrainNurse
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.MonthRecap
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.Outlook
import java.time.Instant
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** docs/SHIFTBLOOM-TRUST.md SB-02: dated scores, the level note, check-in tiles and day strain wording. */
@RunWith(AndroidJUnit4::class)
class NurseScoreStoryTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 11, 28)

    @Before
    fun english() {
        Locale.setDefault(Locale.US)
    }

    private fun record(vararg results: Triple<DayKey, Double, MapCheck>, percentile: Double = 50.0): NurseMapRecord {
        val base = BurnoutMapSamples.record.latest!!
        return results.fold(NurseMapRecord()) { r, (day, score, check) ->
            r.adding(BurnoutMapSamples.profile, base.copy(date = day, cbiScore = score, percentile = percentile, level = NurseMap.level(score, percentile), check = check))
        }
    }

    private fun snapshot(r: NurseMapRecord) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) { SnapshotScreen(r, today, onStartPlan = {}, onNotNow = {}) }
    }

    @Test
    fun theScoreHasItsCheckAndDateAndTheOneBefore() {
        snapshot(record(Triple(DayKey(2026, 11, 20), 56.0, MapCheck.QUICK), Triple(today, 54.0, MapCheck.FULL)))
        compose.onNodeWithText("Your score: 54 (Full check, Nov 28).").performScrollTo()
        compose.onNodeWithText("It was 56 on your Quick check on Nov 20.").performScrollTo()
    }

    @Test
    fun noHistoryLineWhenTheWholeScoresAreTheSame() {
        val r = record(Triple(DayKey(2026, 11, 20), 54.2, MapCheck.QUICK), Triple(today, 53.8, MapCheck.FULL))
        assertFalse(showsScoreHistory(r.latest!!, r.results.first()))
        snapshot(r)
        compose.onNodeWithText("Your score: 54 (Full check, Nov 28).").performScrollTo()
        compose.onNodeWithText("It was", substring = true).assertDoesNotExist()
    }

    @Test
    fun theLevelNoteShowsOnlyWhenTheWorkPatternRaisedTheLevel() {
        snapshot(record(Triple(today, 38.0, MapCheck.FULL), percentile = 75.2))
        compose.onNodeWithText("Level 3 because your work load is heavier than 75 of 100 US nurses, even though your score alone is in Watch.").performScrollTo()
    }

    @Test
    fun noLevelNoteWhenTheScoreSetsTheLevel() {
        snapshot(record(Triple(today, 38.0, MapCheck.FULL), percentile = 60.0))
        compose.onNodeWithText("because your work load", substring = true).assertDoesNotExist()
    }

    @Test
    fun checkInTilesSayFourOfFiveWithTheWord() {
        val checkIn = CheckIn(today, sleep = 3, energy = 4, mood = 2, bodySignals = emptySet(), hadDowntime = true, recordedAt = Instant.parse("2026-11-28T12:00:00Z"))
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = today, checkIn = checkIn, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                )
            }
        }
        compose.onNodeWithContentDescription("Energy, 4 of 5, Good").performScrollTo()
        compose.onNodeWithContentDescription("Sleep, 3 of 5", substring = true).assertExists()
    }

    @Test
    fun weekAndMonthStrainLinesHaveADirectionWord() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                Column {
                    Text(weekStrainNurse(41.0, 44.0))
                    Text(weekStrainNurse(41.0, 38.0))
                    Text(weekStrainNurse(41.0, 40.4))
                }
            }
        }
        compose.onNodeWithText("Average day strain: 41, down 3 from the week before (lighter)").assertExists()
        compose.onNodeWithText("Average day strain: 41, up 3 from the week before (tougher)").assertExists()
        compose.onNodeWithText("Average day strain: 41, about the same as the week before").assertExists()
        assertEquals("41, down 3 from last month (lighter)", MonthRecap.strainValue(41.0, -3.0))
        assertEquals("41, up 3 from last month (tougher)", MonthRecap.strainValue(41.0, 3.0))
        assertEquals("41, about the same as last month", MonthRecap.strainValue(41.0, 1.0))
        assertEquals("Average day strain", MonthRecap.DAY_STRAIN_LABEL)
        assertTrue(true)
    }
}
