package com.burnoutguard.core

import java.math.BigDecimal
import java.math.RoundingMode
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min

/*
 * "What helps" (docs/NURSE-MAP.md §10) and "out of 100 nurses" (§11). The reference is
 * what_helps() and per_hundred() in tools/nurse_map_engine.py; the golden cases are
 * `whatHelpsCases` and `perHundredCases` in evidence/golden/nurse_map_cases.json (1e-9).
 */

/** The ways to lower burnout that "What helps" can rank, in the reference's tie-break order. */
enum class HelpId(val id: String) {
    PROGRAM("program"), BREAKS("breaks"), SHIFT("shift"), HOURS("hours"), STAFFING("staffing");

    companion object {
        fun fromId(id: String?): HelpId? = entries.firstOrNull { it.id == id }
    }
}

/** How strong the evidence behind a row is, strongest first. */
enum class HelpEvidence(val id: String) {
    POOLED_TRIALS("pooledTrials"), POOLED_SURVEYS("pooledSurveys"), SURVEYS("surveys");

    companion object {
        fun fromId(id: String?): HelpEvidence? = entries.firstOrNull { it.id == id }
    }
}

/**
 * One row of "What helps": how many points lower on the burnout score (0 to 100) it is
 * likely to leave you, with a range ([low] to [high]; the same as [points] for a single
 * survey link).
 */
data class WhatHelpsItem(
    val id: HelpId,
    val points: Double,
    val low: Double,
    val high: Double,
    val evidence: HelpEvidence,
    /** The "Your plan" change this row toggles, or null (program, staffing). */
    val workChange: WorkChange? = null,
    /** Staffing only: how many fewer patients per nurse the row is about. */
    val fewerPatients: Int? = null,
)

object WhatHelps {
    /** Staffing is ranked as this many fewer patients per nurse (or down to 1). */
    const val STAFFING_FEWER = 2

    private fun clamp(x: Double, lo: Double, hi: Double) = min(max(x, lo), hi)

    /** Python's round(x, 9), half to even on the exact value, for the tie-break. */
    private fun round9(x: Double): Double = BigDecimal(x).setScale(9, RoundingMode.HALF_EVEN).toDouble()

    /**
     * Ranked ways to lower burnout, biggest drop first (`what_helps`). A null [profile]
     * (no map yet) gives only the program.
     */
    fun rank(profile: NurseProfile?, model: NurseMapModel = NurseMapModel.bundled): List<WhatHelpsItem> {
        val pr = model.projection
        val sd = pr.scoreSD
        val k = pr.oddsToEffectSize
        val items = mutableListOf(
            WhatHelpsItem(HelpId.PROGRAM, -pr.programG * sd, -pr.programGHi * sd, -pr.programGLo * sd, HelpEvidence.POOLED_TRIALS),
        )
        if (profile != null) {
            val lp0 = NurseMap.likelihood(profile, model).linearPredictor
            for (c in NurseMapProjections.available(profile)) {
                val lp1 = NurseMap.likelihood(NurseMapProjections.applying(profile, listOf(c)), model).linearPredictor
                val pts = (lp0 - lp1) * k * sd
                val id = when (c) {
                    WorkChange.BREAKS -> HelpId.BREAKS
                    WorkChange.SHIFT -> HelpId.SHIFT
                    WorkChange.HOURS -> HelpId.HOURS
                }
                items += WhatHelpsItem(id, pts, pts, pts, HelpEvidence.SURVEYS, workChange = c)
            }
            val n = profile.patientsPerNurse
            if (n != null && profile.setting.asksPatientsPerNurse) {
                val nc = clamp(n.toDouble(), 1.0, 12.0)
                val fewer = min(STAFFING_FEWER.toDouble(), nc - 1).toInt()
                if (fewer > 0) {
                    val f = model.meta("staffing")
                    items += WhatHelpsItem(
                        HelpId.STAFFING,
                        points = f.logOR * fewer * k * sd,
                        low = ln(f.lo) * fewer * k * sd,
                        high = ln(f.hi) * fewer * k * sd,
                        evidence = HelpEvidence.POOLED_SURVEYS,
                        fewerPatients = fewer,
                    )
                }
            }
        }
        return items.sortedWith(compareBy<WhatHelpsItem> { -round9(it.points) }.thenBy { it.id.ordinal })
    }

    /**
     * Nurses out of 100 with high burnout if the latest national rate (51% in 2021) had
     * this odds ratio applied (`per_hundred`).
     */
    fun perHundred(oddsRatio: Double, model: NurseMapModel = NurseMapModel.bundled): Double {
        val base = model.latestYear.high
        val odds = base / (1 - base) * oddsRatio
        return 100 * odds / (1 + odds)
    }
}
