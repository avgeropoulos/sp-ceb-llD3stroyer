package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.oneDecimal
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.weekdayLong
import com.burnoutguard.app.ui.whole
import com.burnoutguard.core.WeekReview

/** "Nov 23 to Nov 29", in the phone's language. */
@Composable
fun WeekReview.rangeText(): String = stringResource(R.string.week_review_range, firstDay.shortDate(), lastDay.shortDate())

@Composable
fun WeekReview.headlineText(): String = stringResource(
    when (headline) {
        WeekReview.Headline.NO_CHECK_INS -> R.string.week_review_no_check_ins
        WeekReview.Headline.FIRST_WEEK -> R.string.week_review_first_week
        WeekReview.Headline.LIGHTER -> R.string.week_review_lighter
        WeekReview.Headline.SIMILAR -> R.string.week_review_similar
        WeekReview.Headline.HEAVIER -> R.string.week_review_heavier
    },
)

@Composable
fun WeekReview.focusText(nurse: Boolean = AppEdition.isNurse): String = stringResource(
    when (focus) {
        WeekReview.Focus.CHECK_IN -> R.string.week_review_focus_check_in
        WeekReview.Focus.DOWNTIME -> R.string.week_review_focus_downtime
        WeekReview.Focus.SLEEP -> R.string.week_review_focus_sleep
        WeekReview.Focus.LUNCH -> if (nurse) R.string.week_review_focus_lunch_nurse else R.string.week_review_focus_lunch
        WeekReview.Focus.KEEP_GOING -> R.string.week_review_focus_keep_going
    },
)

/** The card at the top of Trends. Opens [WeekReviewScreen]. */
@Composable
fun WeekReviewCard(review: WeekReview, onOpen: () -> Unit, modifier: Modifier = Modifier) {
    val openLabel = stringResource(R.string.week_review_open_cd)
    BgCard(
        modifier
            .clip(RoundedCornerShape(18.dp))
            .clickable(onClickLabel = openLabel, role = Role.Button, onClick = onOpen),
        spacing = 4,
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                SectionTitle(stringResource(R.string.week_review_title))
                SecondaryText(review.rangeText(), Modifier.padding(top = 2.dp), small = true)
                Text(review.headlineText(), Modifier.padding(top = 6.dp), style = MaterialTheme.typography.bodyMedium)
            }
            DecorativeIcon(R.drawable.ic_chevron_right, tint = Burnout.colors.secondaryText)
        }
    }
}

/** PRODUCT-v3 "Week in review": the last 7 days compared with the 7 before. */
@Composable
fun WeekReviewScreen(review: WeekReview, onBack: () -> Unit, nurse: Boolean = AppEdition.isNurse) {
    AppScreen(title = stringResource(R.string.week_review_title), onBack = onBack) {
        NurseIllustration(Illustration.BREAK, maxHeight = 160.dp, nurse = nurse)
        Column {
            SecondaryText(review.rangeText())
            Text(
                review.headlineText(),
                Modifier.padding(top = 4.dp).semantics { heading() },
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.SemiBold,
            )
        }

        BgCard(spacing = 10) {
            for (row in review.rows(nurse)) Text(row, style = MaterialTheme.typography.bodyMedium)
        }

        BgCard(spacing = 8) {
            SectionTitle(stringResource(R.string.week_review_next_week))
            Text(review.focusText(nurse), style = MaterialTheme.typography.bodyLarge)
        }

        WellnessDisclaimer()
    }
}

/**
 * The rows in PRODUCT-v3 order. A row whose value is missing is left out.
 * Shiftbloom adds the shift rows after "Check-ins" and counts meal breaks by shift.
 */
@Composable
private fun WeekReview.rows(nurse: Boolean): List<String> = buildList {
    add(stringResource(R.string.week_review_check_ins, checkIns))
    if (nurse && shiftsWorked > 0) {
        add(stringResource(R.string.week_review_shifts_nurse, shiftsWorked, nightShifts, longShifts))
        add(stringResource(R.string.week_review_stayed_late_nurse, stayedLateShifts, shiftsWorked))
    }
    val strain = averageStrain
    val previous = previousAverageStrain
    if (strain != null) {
        add(
            if (previous != null && AppEdition.isNurse) {
                weekStrainNurse(strain, previous)
            } else if (previous != null) {
                stringResource(R.string.week_review_strain_previous, strain.whole(), previous.whole())
            } else {
                stringResource(R.string.week_review_strain, strain.whole())
            },
        )
    }
    val sleep = averageSleep
    val energy = averageEnergy
    val mood = averageMood
    if (sleep != null && energy != null && mood != null) {
        add(stringResource(R.string.week_review_scores, oneDecimal(sleep), oneDecimal(energy), oneDecimal(mood)))
    }
    if (checkIns > 0) add(stringResource(R.string.week_review_downtime, downtimeDays, checkIns))
    if (lunchAnswered > 0) {
        val lunchRow = if (nurse) R.string.week_review_lunch_nurse else R.string.week_review_lunch
        add(stringResource(lunchRow, lunchBreakDays, lunchAnswered))
    }
    add(stringResource(R.string.week_review_breathing, breathingSessions))
    lightestDay?.let { add(stringResource(R.string.week_review_lightest, it.weekdayLong())) }
    heaviestDay?.let { add(stringResource(R.string.week_review_toughest, it.weekdayLong())) }
}

/** The gap under which two averages read "about the same" (the same as Your month's). */
private const val WEEK_STRAIN_GAP = 2

/**
 * Shiftbloom (docs/SHIFTBLOOM-TRUST.md SB-02b): "Average day strain: 41, down 3 from the week
 * before (lighter)", "up 3 ... (tougher)", or "about the same as the week before".
 */
@Composable
internal fun weekStrainNurse(strain: Double, previous: Double): String {
    val change = strain - previous
    val x = com.burnoutguard.core.NurseMap.rounded(kotlin.math.abs(change))
    return when {
        x < WEEK_STRAIN_GAP -> stringResource(R.string.week_review_strain_same_nurse, strain.whole())
        change < 0 -> stringResource(R.string.week_review_strain_down_nurse, strain.whole(), x)
        else -> stringResource(R.string.week_review_strain_up_nurse, strain.whole(), x)
    }
}
