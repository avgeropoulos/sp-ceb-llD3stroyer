package com.burnoutguard.app.reminders

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.burnoutguard.app.MainActivity
import com.burnoutguard.app.R

/** Local notifications only. Nothing is sent to a server to show these. */
object Notifications {
    private const val CHANNEL_ID = "reminders"
    const val EXTRA_OPEN = "com.burnoutguard.app.OPEN"
    const val OPEN_TRENDS = "trends"
    /** The home-screen widget's "Check in" button. */
    const val OPEN_CHECK_IN = "checkin"
    /** Nurse Burnout Guard's Next shift widget: open the Sleep tab. */
    const val OPEN_SLEEP = "sleep"
    /** Nurse Burnout Guard's licence and certification reminders: open the Learn tab. */
    const val OPEN_LEARN = "learn"
    /** Nurse Burnout Guard's evening reminder: open the Three good things entry. */
    const val OPEN_GOOD_THINGS = "goodthings"
    /** A test-build notification: open the app and start downloading the new build. */
    const val OPEN_TEST_UPDATE = "testupdate"
    private const val TEST_BUILD_CHANNEL_ID = "test-builds"
    private const val TEST_BUILD_NOTIFICATION_ID = 9001

    /** True when the app may show notifications right now. */
    fun canPost(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        return NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    fun ensureChannel(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            context.getString(R.string.notification_channel_name),
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply { description = context.getString(R.string.notification_channel_description) }
        manager.createNotificationChannel(channel)
    }

    /** TEST builds only: "Test build {n} is ready". True if it was posted. */
    fun postTestBuild(context: Context, versionCode: Int): Boolean {
        if (!canPost(context)) return false
        val manager = context.getSystemService(NotificationManager::class.java) ?: return false
        manager.createNotificationChannel(
            NotificationChannel(
                TEST_BUILD_CHANNEL_ID,
                context.getString(R.string.test_update_channel_name),
                NotificationManager.IMPORTANCE_DEFAULT,
            ),
        )
        val open = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_OPEN, OPEN_TEST_UPDATE)
        }
        val pending = PendingIntent.getActivity(
            context, TEST_BUILD_NOTIFICATION_ID, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val body = context.getString(R.string.test_update_notification_body)
        val notification = NotificationCompat.Builder(context, TEST_BUILD_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(context.getString(R.string.test_update_available, versionCode))
            .setContentText(body)
            .setContentIntent(pending)
            .setAutoCancel(true)
            .build()
        return try {
            NotificationManagerCompat.from(context).notify(TEST_BUILD_NOTIFICATION_ID, notification)
            true
        } catch (_: SecurityException) {
            false
        }
    }

    /**
     * Posts [kind]'s reminder; the per-shift and per-credential reminders add their [slot] to the
     * notification id. [text] is the title and body for reminders whose words are worked out
     * when they go off (the credential reminders).
     */
    fun post(context: Context, kind: ReminderKind, slot: Int = 0, text: Pair<String, String>? = null) {
        if (!canPost(context)) return
        ensureChannel(context)
        val (title, body) = text ?: textOf(context, kind)
        val id = kind.notificationId + if (kind.slotCount > 1) slot.coerceIn(0, kind.slotCount - 1) else 0
        val open = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (kind == ReminderKind.WEEKLY_RECAP) putExtra(EXTRA_OPEN, OPEN_TRENDS)
            if (kind == ReminderKind.GOOD_THINGS) putExtra(EXTRA_OPEN, OPEN_GOOD_THINGS)
            if (kind == ReminderKind.CREDENTIAL) putExtra(EXTRA_OPEN, OPEN_LEARN)
        }
        val pending = PendingIntent.getActivity(
            context,
            id,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(pending)
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
        try {
            NotificationManagerCompat.from(context).notify(id, notification)
        } catch (_: SecurityException) {
            // Permission was withdrawn between the check and the post.
        }
    }

    private fun textOf(context: Context, kind: ReminderKind): Pair<String, String> {
        val (title, body) = when (kind) {
            ReminderKind.MORNING -> R.string.notification_morning_title to R.string.notification_morning_body
            ReminderKind.LUNCH -> R.string.notification_lunch_title to R.string.notification_lunch_body
            ReminderKind.WEEKLY_RECAP -> R.string.notification_recap_title to R.string.notification_recap_body
            ReminderKind.TRIAL_ENDING -> R.string.notification_trial_title to R.string.notification_trial_body
            ReminderKind.BREAK -> R.string.notification_break_title to R.string.notification_break_body
            ReminderKind.SHIFT_CAFFEINE, ReminderKind.ROSTER_CAFFEINE ->
                R.string.notification_shift_caffeine_title to R.string.notification_shift_caffeine_body
            ReminderKind.SHIFT_WIND_DOWN, ReminderKind.ROSTER_WIND_DOWN ->
                R.string.notification_shift_wind_down_title to R.string.notification_shift_wind_down_body
            ReminderKind.GOOD_THINGS -> R.string.notification_gt_title to R.string.notification_gt_body
            // Worked out when it goes off (see [post]); never reached without its text.
            ReminderKind.CREDENTIAL -> R.string.cred_title to R.string.cred_empty
            ReminderKind.STREAK -> R.string.progress_title to R.string.progress_reminder_body
        }
        return context.getString(title) to context.getString(body)
    }
}
