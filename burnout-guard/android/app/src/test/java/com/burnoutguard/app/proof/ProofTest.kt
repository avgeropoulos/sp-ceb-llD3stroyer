package com.burnoutguard.app.proof

import android.content.Context
import android.os.Build
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ProofTest {
    @get:Rule
    val compose = createComposeRule()

    @Test
    fun roomWorksUnderRobolectric() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val db = Room.inMemoryDatabaseBuilder(context, ProofDatabase::class.java).allowMainThreadQueries().build()
        db.dao().upsert(ProofEntity("2026-11-28", 4))
        db.dao().upsert(ProofEntity("2026-11-28", 5))
        assertEquals(listOf(ProofEntity("2026-11-28", 5)), db.dao().all())
        db.close()
        println("PROOF sdk=" + Build.VERSION.SDK_INT)
    }

    @Test
    fun composeRendersUnderRobolectric() {
        compose.setContent { ProofScreen() }
        compose.onNodeWithText("Count 0").assertIsDisplayed()
    }
}
