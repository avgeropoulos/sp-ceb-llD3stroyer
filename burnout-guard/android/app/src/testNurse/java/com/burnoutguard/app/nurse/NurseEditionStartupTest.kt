package com.burnoutguard.app.nurse

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.BuildConfig
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.Feedback
import com.burnoutguard.app.R
import com.burnoutguard.core.ArticleLibrary
import com.burnoutguard.core.ContentConfig
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.Edition
import com.burnoutguard.core.EvidenceTopic
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.NudgeEngine
import com.burnoutguard.core.TrendPattern
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The nurse flavor sets Edition.current while the app starts (Robolectric starts
 * the real BurnoutGuardApplication, as Android does), so everything after that sees
 * Nurse Burnout Guard's content, update address and wording.
 */
@RunWith(AndroidJUnit4::class)
class NurseEditionStartupTest {
    private val context: Context get() = ApplicationProvider.getApplicationContext()

    @Test
    fun theAppStartsAsNurseBurnoutGuard() {
        assertTrue(context is BurnoutGuardApplication)
        assertEquals(Edition.NURSE, BuildConfig.EDITION)
        assertEquals(Edition.NURSE, Edition.current)
        assertEquals("com.burnoutguard.nurse", BuildConfig.APPLICATION_ID)
        assertEquals("Nurse Burnout Guard", context.getString(R.string.app_name))
        assertEquals("Nurse Burnout Guard", AppEdition.name)
        assertEquals("Nurse Burnout Guard feedback", Feedback.SUBJECT)
    }

    @Test
    fun theNurseContentIsUsedFromTheStart() {
        context // starts the Application
        assertEquals("nurse", ContentLibrary.current.edition)
        assertEquals("nurse", ContentLibrary.bundled.edition)
        assertEquals("https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/nurse/v1/content.json", ContentConfig.URL)
        assertTrue(ContentLibrary.current.evidence.any { it.topic == EvidenceTopic.SHIFTS })
        assertTrue(ArticleLibrary.all.isNotEmpty())
    }

    @Test
    fun nudgesAreWordedForNurses() {
        context
        val nudges = NudgeEngine.candidates(TrendPattern.Steady)
        val lunch = nudges.single { it.id == "steady.lunch" }
        assertEquals(NudgeAction.BREAK_REMINDER, lunch.action)
        assertTrue(nudges.none { it.action == NudgeAction.LUNCH_REMINDER })
    }

    @Test
    fun testBuildsLookForNurseTestBuilds() {
        assertTrue(
            BuildConfig.TEST_UPDATES_URL,
            BuildConfig.TEST_UPDATES_URL.endsWith("/releases/download/nurse-burnout-guard-android-test/update.json"),
        )
    }

    @Test
    fun theSharedFieldStartsAsNursing() = runTest {
        val app = context as BurnoutGuardApplication
        assertEquals("Nursing", app.container.settingsRepository.current().professionalField)
    }
}
