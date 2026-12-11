package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapModel
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapProjection
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NursesLikeYou
import com.burnoutguard.core.ProjectionScenarioId

/*
 * The free burnout snapshot (docs/NURSE-HOOK.md, part 1), Shiftbloom only:
 * shown once, before the paywall, to nurses with no subscription and no map result yet.
 * The intro, then the burnout map's own question pages, then the snapshot. Everything on
 * the snapshot is an existing piece of the map (NURSE-MAP.md §5, §8, §9, §10).
 */


/** From this system font scale up, the snapshot's map takes the card's full width. */
private const val LARGE_TEXT_FONT_SCALE = 1.5f

/** 12 weeks from today, the end of the projection. */
const val PLAN_DAYS = 84

/** "See where you stand": Start, or Skip for now. */
@Composable
fun SnapshotIntroScreen(onStart: () -> Unit, onSkip: () -> Unit) {
    AppScreen(title = null) {
        NurseIllustration(Illustration.MAP, Modifier.padding(top = 16.dp), maxHeight = 220.dp)
        PageTitle(stringResource(R.string.snapshot_intro_title))
        Text(stringResource(R.string.snapshot_intro_body), style = MaterialTheme.typography.bodyLarge)
        PrimaryButton(stringResource(R.string.snapshot_intro_start), onStart, Modifier.padding(top = 8.dp))
        LinkButton(stringResource(R.string.snapshot_intro_skip), onSkip, Modifier.align(Alignment.CenterHorizontally))
        WellnessDisclaimer()
    }
}

/**
 * The one projection the snapshot, the paywall, My plan and Where you could be show
 * (docs/SHIFTBLOOM-TRUST.md SB-02): the saved plan when there is one, else the standard plan
 * ([NurseMapProjections.activePlan]). The only caller of project() for these screens.
 */
fun NurseMapRecord.planProjection(plan: NurseMapPlan? = this.plan, model: NurseMapModel = NurseMapModel.bundled): NurseMapProjection? {
    val latest = latest ?: return null
    val profile = profile ?: return null
    return NurseMapProjections.project(profile, latest.cbiScore, NurseMapProjections.activePlan(plan), model)
}

/** "Your burnout snapshot": the map, the level card, where you sit, where you could be and what helps. */
@Composable
fun SnapshotScreen(
    record: NurseMapRecord,
    today: DayKey,
    onStartPlan: () -> Unit,
    onNotNow: () -> Unit,
    model: NurseMapModel = NurseMapModel.bundled,
) {
    val latest = record.latest
    val projection = record.planProjection(model = model)
    // docs/SHIFTBLOOM-FIRST-WEEK.md D.15: "Start my 12-week plan" stays visible, pinned to the bottom.
    AppScreen(
        title = stringResource(R.string.snapshot_title),
        bottomBar = if (latest == null || projection == null) {
            null
        } else {
            {
                PrimaryButton(stringResource(R.string.snapshot_start_plan), onStartPlan)
                LinkButton(stringResource(R.string.snapshot_not_now), onNotNow, Modifier.align(Alignment.CenterHorizontally))
            }
        },
    ) {
        if (latest == null || projection == null) {
            PrimaryButton(stringResource(R.string.snapshot_start_plan), onStartPlan)
            LinkButton(stringResource(R.string.snapshot_not_now), onNotNow, Modifier.align(Alignment.CenterHorizontally))
            return@AppScreen
        }
        // 1. The map (compact), with the dot.
        BgCard(spacing = 8) {
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                // Compact at normal text sizes; full width at large ones, so the bigger axis labels don't crowd the plot.
                val width = if (LocalDensity.current.fontScale >= LARGE_TEXT_FONT_SCALE) 1f else 0.62f
                MapPlot(latest, emptyList(), Modifier.fillMaxWidth(width))
            }
        }
        // 2. The level card; level 4 adds the 988 line.
        LevelCard(latest, previous = record.previousResult, showScore = true)
        if (latest.level == MapLevel.HEAVY) CrisisCard()
        // 3. Where the work pattern sits among US nurses.
        val pct = NurseMap.rounded(latest.percentile)
        Text(
            if (pct < 50) stringResource(R.string.snapshot_lighter, 100 - pct) else stringResource(R.string.snapshot_heavier, pct),
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.SemiBold,
        )
        // 3b. Nurses like you: the survey's share for the user's sex and age (docs/NURSE-MAP.md §13).
        val likeYou = remember(record.profile, model) { record.profile?.let { NursesLikeYou.of(it.sex, it.age, model) } }
        if (likeYou != null) NursesLikeYouLine(likeYou)
        // 4. Where you could be in 12 weeks, with the one plan every screen uses (SB-02).
        BgCard(spacing = 12) {
            SectionTitle(stringResource(R.string.snapshot_proj_title))
            ProjectionHeadline()
            Text(practiceLineText(NurseMapProjections.activePlan(record.plan), projection.applied.size), style = MaterialTheme.typography.bodyLarge)
            ProjectionChart(projection, Modifier.fillMaxWidth(), bandLines = setOf(ProjectionScenarioId.PLAN))
            SecondaryText(planRangeCaptionText(projection), small = true)
            projection.scenarios.forEach { scenario ->
                CardDivider()
                ScenarioRow(scenario, projection.startLevel)
            }
            CardDivider()
            SecondaryText(stringResource(R.string.map_proj_disclaimer), small = true)
        }
        // 5. The top three of What helps.
        BgCard(spacing = 12) {
            SectionTitle(stringResource(R.string.snapshot_helps_title))
            WhatHelpsTopRows(record, 3, model)
        }
        // 6. On to the plan, or not now: pinned under the page.
        WellnessDisclaimer()
    }
}
