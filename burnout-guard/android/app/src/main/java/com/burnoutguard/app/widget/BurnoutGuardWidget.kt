package com.burnoutguard.app.widget

import android.content.Context
import android.content.Intent
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.Action
import androidx.glance.action.actionStartActivity
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.MainActivity
import com.burnoutguard.app.R
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.ui.theme.DarkBurnoutColors
import com.burnoutguard.app.ui.theme.LightBurnoutColors
import com.burnoutguard.core.DayKey

/**
 * The "Burnout Guard" home-screen widget (PRODUCT-v3). It shows only whether
 * today has a check-in and the streak: never scores, moods or nudges.
 */
class BurnoutGuardWidget : GlanceAppWidget() {

    override val sizeMode: SizeMode = SizeMode.Responsive(setOf(NARROW, WIDE))

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val state = loadState(context)
        provideContent { WidgetContent(state) }
    }

    private suspend fun loadState(context: Context): WidgetState {
        val app = context.applicationContext as? BurnoutGuardApplication ?: return WidgetState.NotCheckedIn
        return try {
            val state = WidgetState.of(app.container.checkInRepository.checkIns(), DayKey.today())
            // Shiftbloom's Simple mode (docs/SHIFTBLOOM-TRUST.md SB-10): no streak anywhere, the widget included.
            val simple = com.burnoutguard.app.AppEdition.isNurse && app.container.nurseProgressRepository.current().simpleMode
            state.withoutStreak(simple)
        } catch (_: Exception) {
            WidgetState.NotCheckedIn
        }
    }

    companion object {
        /** 2x1, the smallest size: the text sits above the button. */
        private val NARROW = DpSize(110.dp, 40.dp)

        /** Wider than about 3 cells: the text and the button share one line. */
        private val WIDE = DpSize(200.dp, 40.dp)

        /** Redraws every placed widget. Safe to call when there are none. */
        suspend fun refresh(context: Context) {
            BurnoutGuardWidget().updateAll(context)
        }

        suspend fun hasAny(context: Context): Boolean =
            GlanceAppWidgetManager(context).getGlanceIds(BurnoutGuardWidget::class.java).isNotEmpty()

        /** Opens the app straight into today's check-in. */
        fun checkInIntent(context: Context): Intent = Intent(context, MainActivity::class.java)
            .putExtra(Notifications.EXTRA_OPEN, Notifications.OPEN_CHECK_IN)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
    }
}

private object WidgetColors {
    val card = ColorProvider(day = LightBurnoutColors.card, night = DarkBurnoutColors.card)
    val text = ColorProvider(day = LightBurnoutColors.text, night = DarkBurnoutColors.text)
    val secondary = ColorProvider(day = LightBurnoutColors.secondaryText, night = DarkBurnoutColors.secondaryText)
    val onAccent = ColorProvider(day = LightBurnoutColors.onAccent, night = DarkBurnoutColors.onAccent)
}

@Composable
private fun WidgetContent(state: WidgetState) {
    val context = LocalContext.current
    val wide = LocalSize.current.width >= 200.dp
    Box(
        GlanceModifier
            .fillMaxSize()
            .background(ImageProvider(R.drawable.widget_background))
            .padding(horizontal = 14.dp, vertical = 10.dp)
            .clickable(actionStartActivity<MainActivity>()),
        contentAlignment = Alignment.CenterStart,
    ) {
        when (state) {
            WidgetState.NotCheckedIn -> {
                val title = context.getString(R.string.widget_good_morning)
                val checkIn = actionStartActivity(BurnoutGuardWidget.checkInIntent(context))
                if (wide) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(title, GlanceModifier.defaultWeight(), style = titleStyle(), maxLines = 1)
                        Spacer(GlanceModifier.width(8.dp))
                        CheckInButton(checkIn)
                    }
                } else {
                    Column {
                        Text(title, style = titleStyle(), maxLines = 1)
                        Spacer(GlanceModifier.height(6.dp))
                        CheckInButton(checkIn)
                    }
                }
            }
            is WidgetState.CheckedIn -> Column {
                Text(context.getString(R.string.widget_checked_in), style = titleStyle(), maxLines = 1)
                state.streak?.let { streak ->
                    Text(
                        context.resources.getQuantityString(R.plurals.today_streak, streak, streak),
                        GlanceModifier.padding(top = 2.dp),
                        style = TextStyle(color = WidgetColors.secondary, fontSize = 13.sp),
                        maxLines = 1,
                    )
                }
            }
        }
    }
}

private fun titleStyle() = TextStyle(color = WidgetColors.text, fontSize = 15.sp, fontWeight = FontWeight.Medium)

@Composable
private fun CheckInButton(onClick: Action) {
    val label = LocalContext.current.getString(R.string.widget_check_in)
    Box(
        GlanceModifier
            .background(ImageProvider(R.drawable.widget_button))
            .padding(horizontal = 14.dp, vertical = 7.dp)
            .clickable(onClick)
            .semantics { contentDescription = label },
        contentAlignment = Alignment.Center,
    ) {
        Text(label, style = TextStyle(color = WidgetColors.onAccent, fontSize = 14.sp, fontWeight = FontWeight.Medium), maxLines = 1)
    }
}

class BurnoutGuardWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = BurnoutGuardWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        WidgetRefreshWorker.scheduleAfterMidnight(context)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        WidgetRefreshWorker.cancel(context)
    }
}
