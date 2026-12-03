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

    fun post(context: Context, kind: ReminderKind) {
        if (!canPost(context)) return
        ensureChannel(context)
        val (title, body) = when (kind) {
            ReminderKind.MORNING -> R.string.notification_morning_title to R.string.notification_morning_body
            ReminderKind.LUNCH -> R.string.notification_lunch_title to R.string.notification_lunch_body
            ReminderKind.WEEKLY_RECAP -> R.string.notification_recap_title to R.string.notification_recap_body
            ReminderKind.TRIAL_ENDING -> R.string.notification_trial_title to R.string.notification_trial_body
            ReminderKind.BREAK -> R.string.notification_break_title to R.string.notification_break_body
        }
        val open = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (kind == ReminderKind.WEEKLY_RECAP) putExtra(EXTRA_OPEN, OPEN_TRENDS)
        }
        val pending = PendingIntent.getActivity(
            context,
            kind.notificationId,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(context.getString(title))
            .setContentText(context.getString(body))
            .setStyle(NotificationCompat.BigTextStyle().bigText(context.getString(body)))
            .setContentIntent(pending)
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
        try {
            NotificationManagerCompat.from(context).notify(kind.notificationId, notification)
        } catch (_: SecurityException) {
            // Permission was withdrawn between the check and the post.
        }
    }
}
