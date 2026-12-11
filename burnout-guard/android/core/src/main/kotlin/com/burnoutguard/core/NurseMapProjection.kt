package com.burnoutguard.core

import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min

/*
 * "Where you could be" (docs/NURSE-MAP.md §9): three lines over the next 12 weeks in
 * work-related burnout score points. The reference is project(), work_changes_available(),
 * apply_changes() and ramp() in tools/nurse_map_engine.py; the golden cases are
 * `projectionCases` in evidence/golden/nurse_map_cases.json (1e-9).
 */

/** The `projection` object of model.json. */
data class NurseMapProjectionInputs(
    /** SD of the work-related burnout score (22.28). */
    val scoreSD: Double,
    /** The average program effect g, with its 95% CI. */
    val programG: Double,
    val programGLo: Double,
    val programGHi: Double,
    /** Weeks for the change to build up, then it holds. */
    val rampWeeks: Double,
    val horizonWeeks: Int,
    /** Practice days a week that count as the full program. */
    val referenceDaysPerWeek: Double,
    /** d = ln(OR) x sqrt(3)/pi. */
    val oddsToEffectSize: Double,
    /** The intervention id that g comes from. */
    val programSource: String,
    val scoreSDSource: String,
    val scoreSDCitation: String,
    val scoreSDUrl: String,
    val oddsToEffectSizeSource: String,
    val oddsToEffectSizeCitation: String,
    val oddsToEffectSizeUrl: String,
)

/** A work change the nurse can add to "Your plan", in display order. */
enum class WorkChange(val id: String) {
    BREAKS("breaks"), SHIFT("shift"), HOURS("hours");

    companion object {
        fun fromId(id: String?): WorkChange? = entries.firstOrNull { it.id == id }
    }
}

/** The three lines of the chart. */
enum class ProjectionScenarioId(val id: String) { NONE("none"), PROGRAM("program"), PLAN("plan") }

/** One week of a line: the middle estimate and its band. */
data class ProjectionPoint(val week: Int, val score: Double, val low: Double, val high: Double)

data class ProjectionScenario(
    val id: ProjectionScenarioId,
    /** The across position of the line's end point (the plan's moves with the work changes). */
    val percentile: Double,
    /** The work-pattern likelihood behind [percentile]; the map places the end point by [percentile]. */
    val likelihood: Double,
    val points: List<ProjectionPoint>,
    val endScore: Double,
    val endLevel: MapLevel,
    /** endScore minus today's score. */
    val change: Double,
)

/** Everything the "Where you could be" card shows. */
data class NurseMapProjection(
    val startScore: Double,
    val startPercentile: Double,
    val startLevel: MapLevel,
    val dose: Double,
    /** Score points from the work changes (zero or less). */
    val workPoints: Double,
    /** The chosen changes that apply to this profile, in the order chosen. */
    val applied: List<WorkChange>,
    /** none, program, plan. */
    val scenarios: List<ProjectionScenario>,
) {
    val none: ProjectionScenario get() = scenarios[0]
    val program: ProjectionScenario get() = scenarios[1]
    val plan: ProjectionScenario get() = scenarios[2]
}

/** The nurse's choices for "Your plan": saved with the map, exported, cleared by Delete. */
data class NurseMapPlan(val daysPerWeek: Int = DEFAULT_DAYS, val workChanges: List<WorkChange> = emptyList()) {
    init {
        require(daysPerWeek in DAYS_RANGE) { "daysPerWeek must be $DAYS_RANGE" }
    }

    /** With [change] added or taken away; kept in [WorkChange] order without repeats. */
    fun toggling(change: WorkChange): NurseMapPlan {
        val chosen = if (change in workChanges) workChanges - change else workChanges + change
        return copy(workChanges = WorkChange.entries.filter { it in chosen })
    }

    fun withDays(days: Int): NurseMapPlan = copy(daysPerWeek = days.coerceIn(DAYS_RANGE))

    fun toValue(): Map<String, Any> = mapOf(
        "daysPerWeek" to daysPerWeek,
        "workChanges" to workChanges.map { it.id },
    )

    companion object {
        const val DEFAULT_DAYS = 3
        val DAYS_RANGE = 0..7

        /** STANDARD_PLAN_DAYS in tools/nurse_map_engine.py: the plan every screen projects with when none is saved (SB-02). */
        const val STANDARD_PLAN_DAYS = 3

        /** 3 days a week, no work changes (golden `standardPlan`). */
        val STANDARD = NurseMapPlan(STANDARD_PLAN_DAYS, emptyList())

        /** Reads what [toValue] wrote; unknown changes are dropped and days are kept in range. */
        fun fromValue(value: Map<String, Any?>): NurseMapPlan? = try {
            val days = (value["daysPerWeek"] as Double?)?.toInt()?.coerceIn(DAYS_RANGE) ?: DEFAULT_DAYS
            val ids = (value["workChanges"] as List<*>?).orEmpty().mapNotNull { WorkChange.fromId(it as? String) }
            NurseMapPlan(days, WorkChange.entries.filter { it in ids })
        } catch (_: Exception) {
            null
        }
    }
}

object NurseMapProjections {
    private fun clamp(x: Double, lo: Double, hi: Double) = min(max(x, lo), hi)

    /** The work changes this nurse can choose, in display order (`work_changes_available`). */
    fun available(profile: NurseProfile): List<WorkChange> = buildList {
        if (profile.breaks == BreakAccess.RARELY_NEVER || profile.breaks == BreakAccess.SOMETIMES) add(WorkChange.BREAKS)
        if (profile.shiftLength == ShiftLength.TWELVE_PLUS || profile.shiftLength == ShiftLength.ABOUT_10) add(WorkChange.SHIFT)
        if (profile.hoursPerWeek > 40) add(WorkChange.HOURS)
    }

    /** The profile with [changes] made; changes that are not available are ignored (`apply_changes`). */
    fun applying(profile: NurseProfile, changes: List<WorkChange>): NurseProfile {
        val available = available(profile)
        var p = profile
        for (c in changes) {
            if (c !in available) continue
            p = when (c) {
                WorkChange.BREAKS -> p.copy(breaks = BreakAccess.ALWAYS_USUALLY)
                WorkChange.SHIFT -> p.copy(shiftLength = ShiftLength.UP_TO_8)
                WorkChange.HOURS -> p.copy(hoursPerWeek = 40)
            }
        }
        return p
    }

    /** r(w) = min(w / rampWeeks, 1). */
    fun ramp(week: Int, model: NurseMapModel = NurseMapModel.bundled): Double = min(week / model.projection.rampWeeks, 1.0)

    /** `project()` from the seven answers (null for an item the Quick check did not ask). */
    fun project(
        profile: NurseProfile,
        answers: List<Int?>,
        daysPerWeek: Int,
        changes: List<WorkChange>,
        model: NurseMapModel = NurseMapModel.bundled,
    ): NurseMapProjection = project(profile, NurseMap.cbiScore(answers), daysPerWeek, changes, model)

    /** `project()` from today's score (the saved result keeps the score, not the answers). */
    fun project(
        profile: NurseProfile,
        startScore: Double,
        daysPerWeek: Int,
        changes: List<WorkChange>,
        model: NurseMapModel = NurseMapModel.bundled,
    ): NurseMapProjection {
        val pr = model.projection
        val sd = pr.scoreSD
        val s0 = startScore
        val lp0 = NurseMap.likelihood(profile, model).linearPredictor
        val p0 = 1 / (1 + exp(-lp0))
        val pct0 = NurseMap.percentile(p0, model.quantiles)

        val like1 = NurseMap.likelihood(applying(profile, changes), model)
        val pct1 = NurseMap.percentile(like1.likelihood, model.quantiles)
        val work = (like1.linearPredictor - lp0) * pr.oddsToEffectSize * sd
        val dose = min(max(daysPerWeek, 0) / pr.referenceDaysPerWeek, 1.0)

        fun series(scale: Double, workPoints: Double): List<ProjectionPoint> = (0..pr.horizonWeeks).map { w ->
            val r = ramp(w, model)
            ProjectionPoint(
                week = w,
                score = clamp(s0 + r * (pr.programG * sd * scale + workPoints), 0.0, 100.0),
                low = clamp(s0 + r * (pr.programGLo * sd * scale + workPoints), 0.0, 100.0),
                high = clamp(s0 + r * (pr.programGHi * sd * scale + workPoints), 0.0, 100.0),
            )
        }

        fun scenario(id: ProjectionScenarioId, scale: Double, workPoints: Double, pct: Double, likelihood: Double): ProjectionScenario {
            val points = series(scale, workPoints)
            val end = points.last().score
            return ProjectionScenario(id, pct, likelihood, points, end, NurseMap.level(end, pct), end - s0)
        }

        val available = available(profile)
        return NurseMapProjection(
            startScore = s0,
            startPercentile = pct0,
            startLevel = NurseMap.level(s0, pct0),
            dose = dose,
            workPoints = work,
            applied = changes.filter { it in available },
            scenarios = listOf(
                scenario(ProjectionScenarioId.NONE, 0.0, 0.0, pct0, p0),
                scenario(ProjectionScenarioId.PROGRAM, 1.0, 0.0, pct0, p0),
                scenario(ProjectionScenarioId.PLAN, dose, work, pct1, like1.likelihood),
            ),
        )
    }

    /** For the chart and the saved plan. */
    fun project(profile: NurseProfile, startScore: Double, plan: NurseMapPlan, model: NurseMapModel = NurseMapModel.bundled): NurseMapProjection =
        project(profile, startScore, plan.daysPerWeek, plan.workChanges, model)

    // -----------------------------------------------------------------------------------------
    // Trust release (docs/SHIFTBLOOM-TRUST.md, SB-02): one plan, whole numbers. The reference is
    // trial_range, projection_summary and STANDARD_PLAN_DAYS in tools/nurse_map_engine.py.
    // -----------------------------------------------------------------------------------------

    /** The plan every screen projects with: the saved one, else [NurseMapPlan.STANDARD]. */
    fun activePlan(saved: NurseMapPlan?): NurseMapPlan = saved ?: NurseMapPlan.STANDARD

    /** X and Y of the headline: the pooled trial effect's 95% interval in score points (`trial_range`). */
    fun trialRange(model: NurseMapModel = NurseMapModel.bundled): TrialRange {
        val pr = model.projection
        return TrialRange(
            low = NurseMap.rounded(-pr.programGHi * pr.scoreSD),
            high = NurseMap.rounded(-pr.programGLo * pr.scoreSD),
        )
    }

    /** The whole numbers shown with a projection (`projection_summary`). */
    fun summary(projection: NurseMapProjection, model: NurseMapModel = NurseMapModel.bundled): ProjectionSummary = ProjectionSummary(
        startScore = NurseMap.rounded(projection.startScore),
        trialRange = trialRange(model),
        lines = projection.scenarios.map { sc ->
            val end = sc.points.last()
            ProjectionSummaryLine(sc.id, NurseMap.rounded(end.score), NurseMap.rounded(end.low), NurseMap.rounded(end.high), sc.endLevel)
        },
    )
}

/** The trial range in whole score points, smaller first (golden `trialRange`). */
data class TrialRange(val low: Int, val high: Int)

/** One line's week-12 value with its band, as whole numbers. */
data class ProjectionSummaryLine(val id: ProjectionScenarioId, val endScore: Int, val endLow: Int, val endHigh: Int, val endLevel: MapLevel)

data class ProjectionSummary(val startScore: Int, val trialRange: TrialRange, val lines: List<ProjectionSummaryLine>) {
    val plan: ProjectionSummaryLine get() = lines.first { it.id == ProjectionScenarioId.PLAN }
}

/** Why the level is what it is (`level_note`): bumped when the work-pattern rule raised it. */
data class LevelNote(val level: MapLevel, val scoreLevel: MapLevel, val bumped: Boolean, val percentWhole: Int)

