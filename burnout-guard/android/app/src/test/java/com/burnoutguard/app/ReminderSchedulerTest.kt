package com.burnoutguard.app

import android.Manifest
import android.app.Application
import android.content.Context
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.WorkManagerTestInitHelper
import android.app.Notification
import android.app.NotificationManager
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderScheduler
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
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

    private fun breakWork(): List<WorkInfo> =
        WorkManager.getInstance(context).getWorkInfosForUniqueWork(ReminderKind.BREAK.workName).get()

    @Test
    fun breakReminderIsSetFourHoursFromNowAtAnyHour() {
        allowNotifications()
        // Night shift: 23:15 becomes 03:15 the next day.
        val at = scheduler("2026-11-28T23:15").scheduleBreakReminder()
        assertEquals(ZonedDateTime.of(LocalDateTime.parse("2026-11-29T03:15"), ZoneId.of("America/Chicago")), at)
        val work = breakWork().single()
        assertEquals(WorkInfo.State.ENQUEUED, work.state)
        assertTrue(work.tags.contains(ReminderKind.BREAK.workName))
    }

    @Test
    fun breakReminderIsExactlyFourHoursAcrossAClockChange() {
        allowNotifications()
        // Clocks go back at 02:00 on 2026-11-01 in Chicago: four real hours after 23:30 is 02:30 local.
        val at = scheduler("2026-10-31T23:30").scheduleBreakReminder()!!
        val start = ZonedDateTime.of(LocalDateTime.parse("2026-10-31T23:30"), ZoneId.of("America/Chicago"))
        assertEquals(java.time.Duration.ofHours(4), java.time.Duration.between(start.toInstant(), at.toInstant()))
    }

    @Test
    fun aSecondBreakReminderReplacesTheFirst() {
        allowNotifications()
        scheduler("2026-11-28T09:00").scheduleBreakReminder()
        scheduler("2026-11-28T10:00").scheduleBreakReminder()
        assertEquals(1, breakWork().count { it.state == WorkInfo.State.ENQUEUED })
    }

    @Test
    fun breakReminderIsRefusedWithoutNotificationPermission() {
        shadowOf(context as Application).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertNull(scheduler("2026-11-28T09:00").scheduleBreakReminder())
        assertTrue(breakWork().isEmpty())
    }

    @Test
    fun breakReminderNotificationUsesTheRemindersChannelAndTheSpecWords() {
        allowNotifications()
        Notifications.post(context, ReminderKind.BREAK)
        val manager = context.getSystemService(NotificationManager::class.java)
        val posted = shadowOf(manager).allNotifications.single()
        assertEquals("reminders", posted.channelId)
        assertEquals("Time for a break", posted.extras.getString(Notification.EXTRA_TITLE))
        assertEquals(
            "If you can, step away for a few minutes: food, water, a breath.",
            posted.extras.getCharSequence(Notification.EXTRA_TEXT).toString(),
        )
    }
}
