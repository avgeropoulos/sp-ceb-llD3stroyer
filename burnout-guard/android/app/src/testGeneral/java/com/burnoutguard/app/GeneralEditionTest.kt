package com.burnoutguard.app

import android.content.Context
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.SourcesScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.ContentConfig
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.Edition
import com.burnoutguard.core.EvidenceLibrary
import java.util.Locale
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** Burnout Guard (the "general" flavor) is the app it always was. */
@RunWith(AndroidJUnit4::class)
class GeneralEditionTest {
    @get:Rule
    val compose = createComposeRule()

    private val context: Context get() = ApplicationProvider.getApplicationContext()

    @Test
    fun startsAsBurnoutGuardWithTheGeneralContent() {
        context // starts the Application
        assertEquals(Edition.GENERAL, BuildConfig.EDITION)
        assertEquals(Edition.GENERAL, Edition.current)
        assertEquals("com.burnoutguard.app", BuildConfig.APPLICATION_ID)
        assertEquals("general", ContentLibrary.current.edition)
        assertEquals("https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/v1/content.json", ContentConfig.URL)
        assertEquals("Burnout Guard", context.getString(R.string.app_name))
        assertEquals("Burnout Guard", AppEdition.name)
        assertEquals("Burnout Guard feedback", Feedback.SUBJECT)
        assertTrue(BuildConfig.TEST_UPDATES_URL.endsWith("/releases/download/burnout-guard-android-test/update.json"))
    }

    @Test
    fun noFieldIsPickedUntilTheUserPicksOne() = runTest {
        val app = context as BurnoutGuardApplication
        assertEquals("", app.container.settingsRepository.current().professionalField)
    }

    @Test
    fun sourcesSayWhenTheyWereLastCheckedAndWhereEachWasRead() {
        Locale.setDefault(Locale.US)
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { SourcesScreen(focusId = null, onBack = {}) } }
        compose.onNodeWithText(
            "Every number in this app comes from a published source that was read and checked. Last checked December 3, 2026.",
        ).assertExists()
        val first = EvidenceLibrary.all.first()
        compose.onNodeWithText("Read in: ${first.source}.").performScrollTo().assertExists()
    }
}
