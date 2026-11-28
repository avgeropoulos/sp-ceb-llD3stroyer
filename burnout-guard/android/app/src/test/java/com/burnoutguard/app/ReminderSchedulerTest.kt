package com.burnoutguard.app

import android.Manifest
import android.app.Application
import android.content.Context
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderScheduler
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [35])
class ReminderSchedulerTest {
    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        WorkManagerTestInitHelper.initializeTestWorkManager(context)
    }

    private fun scheduler(time: String) =
        ReminderScheduler(context) { ZonedDateTime.of(LocalDateTime.parse(time), ZoneId.of("America/Chicago")) }

    private fun allowNotifications() =
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)

    private fun lunchWork(): List<WorkInfo> =
        WorkManager.getInstance(context).getWorkInfosForUniqueWork(ReminderKind.LUNCH.workName).get()

    @Test
    fun lunchReminderIsSetBeforeHalfPastTwelve() {
        allowNotifications()
        assertTrue(scheduler("2026-11-28T09:00").scheduleLunchReminder())
        assertEquals(WorkInfo.State.ENQUEUED, lunchWork().single().state)
    }

    @Test
    fun lunchReminderIsRefusedFromHalfPastTwelve() {
        allowNotifications()
        assertFalse(scheduler("2026-11-28T12:30").scheduleLunchReminder())
        assertFalse(scheduler("2026-11-28T15:00").scheduleLunchReminder())
        assertTrue(lunchWork().isEmpty())
    }

    @Test
    fun lunchReminderIsRefusedWithoutNotificationPermission() {
        shadowOf(context as Application).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertFalse(scheduler("2026-11-28T09:00").scheduleLunchReminder())
        assertTrue(lunchWork().isEmpty())
    }

    @Test
    fun morningReminderReplacesTheEarlierOne() {
        val scheduler = scheduler("2026-11-28T09:00")
        scheduler.scheduleMorningReminder(7, 30)
        scheduler.scheduleMorningReminder(6, 45)
        val work = WorkManager.getInstance(context).getWorkInfosForUniqueWork(ReminderKind.MORNING.workName).get()
        assertEquals(1, work.count { it.state == WorkInfo.State.ENQUEUED })
        scheduler.cancelMorningReminder()
        val after = WorkManager.getInstance(context).getWorkInfosForUniqueWork(ReminderKind.MORNING.workName).get()
        assertTrue(after.all { it.state == WorkInfo.State.CANCELLED })
    }
}
