package com.burnoutguard.app.ui.screens

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapProjection
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult

/*
 * One score story (docs/SHIFTBLOOM-TRUST.md SB-02): every place a map score shows says which
 * check it came from and when, every projection headline gives the trials' range, and the plan
 * is the same one everywhere (NurseMapProjections.activePlan).
 */

/** The result before the latest, if any. */
val NurseMapRecord.previousResult: NurseMapResult? get() = results.dropLast(1).lastOrNull()

/** True when the history line shows: the previous result's whole score differs from the latest's. */
fun showsScoreHistory(latest: NurseMapResult, previous: NurseMapResult?): Boolean =
    previous != null && NurseMap.rounded(previous.cbiScore) != NurseMap.rounded(latest.cbiScore)

@Composable
private fun checkName(check: MapCheck): String =
    stringResource(if (check == MapCheck.QUICK) R.string.map_check_quick else R.string.map_check_full)

/** "Your score: 54 (Full check, Nov 28)." */
@Composable
fun scoreLineText(latest: NurseMapResult): String =
    stringResource(R.string.map_score_line_nurse, NurseMap.rounded(latest.cbiScore), checkName(latest.check), latest.date.shortDate())

/** "It was 56 on your Quick check on Nov 20.", or null when the whole scores are the same. */
@Composable
fun scoreHistoryText(latest: NurseMapResult, previous: NurseMapResult?): String? {
    if (previous == null || !showsScoreHistory(latest, previous)) return null
    return stringResource(R.string.map_score_was_nurse, NurseMap.rounded(previous.cbiScore), checkName(previous.check), previous.date.shortDate())
}

/** The score line, and the history line under it when the previous whole score differs. */
@Composable
fun ScoreStoryLines(latest: NurseMapResult, previous: NurseMapResult?, modifier: Modifier = Modifier) {
    Text(scoreLineText(latest), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, modifier = modifier)
    scoreHistoryText(latest, previous)?.let { SecondaryText(it, small = true) }
}

/**
 * "Level 3 because your work load is heavier than 75 of 100 US nurses, even though your score
 * alone is in Watch.", only when the work-pattern rule raised the level; else null.
 */
@Composable
fun levelNoteText(result: NurseMapResult): String? {
    val note = NurseMap.levelNote(result.cbiScore, result.percentile)
    if (!note.bumped) return null
    return stringResource(R.string.map_level_note_nurse, note.level.number, note.percentWhole, note.scoreLevel.title)
}

/** "In trials of similar programs, scores went down by about 3 to 28 points on average. ..." */
@Composable
fun projectionHeadlineText(): String {
    val range = NurseMapProjections.trialRange()
    return stringResource(R.string.map_proj_headline_nurse, range.low, range.high)
}

@Composable
fun ProjectionHeadline(modifier: Modifier = Modifier) {
    Text(projectionHeadlineText(), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, modifier = modifier)
}

/** "Your plan line by week 12: between 36 and 48." */
@Composable
fun planRangeCaptionText(projection: NurseMapProjection): String {
    val plan = NurseMapProjections.summary(projection).plan
    return stringResource(R.string.map_proj_plan_range_nurse, plan.endLow, plan.endHigh)
}

/** "Your plan: practicing 3 days a week." (with ", plus 2 work changes" when there are some). */
@Composable
fun practiceLineText(plan: NurseMapPlan, applied: Int = plan.workChanges.size): String {
    val days = plan.daysPerWeek
    return if (applied == 0) {
        pluralStringResource(R.plurals.map_practice_line_nurse, days, days)
    } else {
        pluralStringResource(R.plurals.map_practice_line_changes_nurse, applied, pluralStringResource(R.plurals.map_practice_days_nurse, days, days), applied)
    }
}
