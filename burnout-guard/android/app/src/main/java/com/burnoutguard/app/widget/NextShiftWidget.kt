package com.burnoutguard.app.widget

import android.content.Context
import android.content.Intent
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.edit
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.padding
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.work.ExistingWorkPolicy
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.MainActivity
import com.burnoutguard.app.R
import com.burnoutguard.app.nextScheduledShift
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.timeOfShiftMinute
import com.burnoutguard.app.ui.screens.reminderTimeText
import com.burnoutguard.app.ui.theme.NurseDarkColors
import com.burnoutguard.app.ui.theme.NurseLightColors
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.theme.sectionColors
import com.burnoutguard.app.ui.weekdayLong
import com.burnoutguard.app.ui.weekdayShort
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepItemId
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import java.time.ZonedDateTime

/*
 * Nurse Burnout Guard's "Next shift" home-screen widget (docs/NURSE-MONTH.md part 2). It is
 * declared only in the nurse flavor's manifest (src/nurse/AndroidManifest.xml), so Burnout
 * Guard never offers it; the code is shared so the refresh worker and the container can
 * reach it. It shows the next scheduled shift from My shifts with the planner's sleep and
 * last-caffeine times, or "Add your shifts" (also without access).
 */

/** What the Next shift widget shows. */
sealed interface NextShiftWidgetState {
    /** No scheduled shift ahead, or no access: "Add your shifts". */
    data object AddShifts : NextShiftWidgetState

    /** The next shift that has not started yet, with its plan's times on this phone's clock. */
    data class Next(
        val kind: ShiftSleepKind,
        val date: DayKey,
        val start: ZonedDateTime,
        val sleepStart: ZonedDateTime,
        val sleepEnd: ZonedDateTime,
        val lastCaffeine: ZonedDateTime,
    ) : NextShiftWidgetState

    companion object {
        /** The widget's state for [roster] (as saved) and the planner's [commute], at [now]. */
        fun of(roster: ShiftRoster, commute: Int, hasAccess: Boolean, now: ZonedDateTime): NextShiftWidgetState {
            if (!hasAccess) return AddShifts
            val next = nextScheduledShift(roster, commute, now) ?: return AddShifts
            val today = DayKey(now.toLocalDate())
            val day = next.shift.day
            fun at(minute: Int) = timeOfShiftMinute(today, day, minute, now)
            val plan = next.plan
            return Next(
                kind = next.shift.kind,
                date = today.adding(day),
                start = at(next.shift.start),
                sleepStart = at(plan.sleepStart),
                sleepEnd = at(plan.sleepEnd),
                lastCaffeine = at(plan.minute(ShiftSleepItemId.CAFFEINE_CUTOFF) ?: plan.sleepStart),
            )
        }
    }
}

/** The widget's words: the top line, the large line, two small lines and one description for screen readers. */
data class NextShiftWidgetText(
    val title: String,
    val headline: String,
    val lines: List<String>,
    val contentDescription: String,
) {
    companion object {
        fun of(context: Context, state: NextShiftWidgetState): NextShiftWidgetText = when (state) {
            NextShiftWidgetState.AddShifts -> {
                val title = context.getString(R.string.widget_shift_add)
                val line = context.getString(R.string.widget_shift_add_line)
                NextShiftWidgetText(title, title, listOf(line), context.getString(R.string.widget_shift_add_cd, title, line))
            }
            is NextShiftWidgetState.Next -> {
                fun time(t: ZonedDateTime) = reminderTimeText(context, t)
                // On the small widget "7:00 PM" never breaks before "PM"; screen readers get plain spaces.
                fun shown(t: String) = t.replace(' ', '\u00A0')
                val kind = context.getString(state.kind.widgetLabel())
                val start = time(state.start)
                val sleepStart = time(state.sleepStart)
                val sleepEnd = time(state.sleepEnd)
                val caffeine = time(state.lastCaffeine)
                NextShiftWidgetText(
                    title = context.getString(R.string.widget_shift_title),
                    headline = context.getString(R.string.widget_shift_when, kind, state.date.weekdayShort(), shown(start)),
                    lines = listOf(
                        context.getString(R.string.widget_shift_sleep, shown(sleepStart), shown(sleepEnd)),
                        context.getString(R.string.widget_shift_caffeine, shown(caffeine)),
                    ),
                    contentDescription = context.getString(
                        R.string.widget_shift_cd, kind, state.date.weekdayLong(), start, sleepStart, sleepEnd, caffeine,
                    ),
                )
            }
        }

        private fun ShiftSleepKind.widgetLabel(): Int = when (this) {
            ShiftSleepKind.DAY -> R.string.sleep_kind_day
            ShiftSleepKind.EVENING -> R.string.sleep_kind_evening
            ShiftSleepKind.NIGHT -> R.string.sleep_kind_night
        }
    }
}

/**
 * Whether the nurse had access when the app last knew (the subscription, or the debug
 * switch). The widget runs without the billing connection, so the app keeps this one flag
 * for it. It holds nothing about the user and is not part of the export.
 */
object NextShiftWidgetAccess {
    private const val PREFS = "next_shift_widget"
    private const val KEY = "hasAccess"

    fun get(context: Context): Boolean =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(KEY, false)

    /** Saves [value]; true when it changed. */
    fun set(context: Context, value: Boolean): Boolean {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.contains(KEY) && prefs.getBoolean(KEY, false) == value) return false
        prefs.edit { putBoolean(KEY, value) }
        return true
    }
}

class NextShiftWidget : GlanceAppWidget() {

    override val sizeMode: SizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val state = loadState(context, ZonedDateTime.now())
        provideContent { NextShiftContent(NextShiftWidgetText.of(LocalContext.current, state)) }
    }

    companion object {
        /** Redraws every placed Next shift widget. Does nothing in Burnout Guard or with none placed. */
        suspend fun refresh(context: Context) {
            if (AppEdition.isNurse) NextShiftWidget().updateAll(context)
        }

        suspend fun hasAny(context: Context): Boolean =
            AppEdition.isNurse && GlanceAppWidgetManager(context).getGlanceIds(NextShiftWidget::class.java).isNotEmpty()

        /** The roster, the planner's commute and the saved access, read for the widget. */
        suspend fun loadState(context: Context, now: ZonedDateTime): NextShiftWidgetState {
            val app = context.applicationContext as? BurnoutGuardApplication ?: return NextShiftWidgetState.AddShifts
            return try {
                val container = app.container
                val roster = container.shiftRosterRepository.current()
                val commute = container.shiftSleepRepository.current()?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE
                NextShiftWidgetState.of(roster, commute, NextShiftWidgetAccess.get(context), now)
            } catch (_: Exception) {
                NextShiftWidgetState.AddShifts
            }
        }

        /** Opens the app on the Sleep tab. */
        fun sleepIntent(context: Context): Intent = Intent(context, MainActivity::class.java)
            .putExtra(Notifications.EXTRA_OPEN, Notifications.OPEN_SLEEP)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
    }
}

/** The Sleep tint behind, the top line in the Sleep ink, light and dark. */
private object NextShiftColors {
    private val lightSleep = sectionColors(NurseSection.SLEEP, dark = false)
    private val darkSleep = sectionColors(NurseSection.SLEEP, dark = true)
    val ink = ColorProvider(day = lightSleep.ink, night = darkSleep.ink)
    val text = ColorProvider(day = NurseLightColors.text, night = NurseDarkColors.text)
    val secondary = ColorProvider(day = NurseLightColors.secondaryText, night = NurseDarkColors.secondaryText)
}

@Composable
private fun NextShiftContent(text: NextShiftWidgetText) {
    val context = LocalContext.current
    val description = text.contentDescription
    Column(
        GlanceModifier
            .fillMaxSize()
            .background(ImageProvider(R.drawable.widget_next_shift_background))
            .padding(horizontal = 14.dp, vertical = 12.dp)
            .clickable(actionStartActivity(NextShiftWidget.sleepIntent(context)))
            .semantics { contentDescription = description },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (text.title != text.headline) {
            Text(text.title, style = TextStyle(color = NextShiftColors.ink, fontSize = 13.sp, fontWeight = FontWeight.Bold), maxLines = 1)
        }
        Text(
            text.headline,
            GlanceModifier.padding(top = 2.dp, bottom = 4.dp),
            style = TextStyle(
                color = if (text.title != text.headline) NextShiftColors.text else NextShiftColors.ink,
                fontSize = 17.sp,
                fontWeight = FontWeight.Bold,
            ),
            maxLines = 2,
        )
        text.lines.forEach { line ->
            Text(line, GlanceModifier.padding(top = 2.dp), style = TextStyle(color = NextShiftColors.secondary, fontSize = 13.sp), maxLines = 2)
        }
    }
}

class NextShiftWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = NextShiftWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        WidgetRefreshWorker.scheduleNextShift(context, ExistingWorkPolicy.REPLACE)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        WidgetRefreshWorker.cancelNextShift(context)
    }
}
