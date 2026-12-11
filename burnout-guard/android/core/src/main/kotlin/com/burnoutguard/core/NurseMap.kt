package com.burnoutguard.core

import java.math.BigDecimal
import java.math.MathContext
import java.math.RoundingMode
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min

/*
 * The burnout map (Shiftbloom only), as written in docs/NURSE-MAP.md. The
 * reference implementation is tools/nurse_map_engine.py; the golden cases in
 * evidence/golden/nurse_map_cases.json must match to 1e-9 (NurseMapGoldenTest). The
 * numbers come from evidence/nurse-map/model.json, bundled as nurse-map-model.json.
 * Everything here runs on the phone; nothing is sent anywhere.
 */

// ---------------------------------------------------------------------------------------------
// Inputs
// ---------------------------------------------------------------------------------------------

/** `other` covers "another way" and "prefer not to say". */
enum class NurseSex(val rawValue: String) {
    FEMALE("female"), MALE("male"), OTHER("other");

    companion object {
        fun fromRawValue(raw: String?): NurseSex? = entries.firstOrNull { it.rawValue == raw }
    }
}

/** Where the nurse works most. Other inpatient = nursing home, rehab, hospice, inpatient mental health. */
enum class CareSetting(val rawValue: String) {
    HOSPITAL("hospital"), OTHER_INPATIENT("otherInpatient"), OUTPATIENT("outpatient"), NOT_PATIENT_FACING("notPatientFacing");

    /** Patients per nurse is only asked in hospitals and other inpatient settings. */
    val asksPatientsPerNurse: Boolean get() = this == HOSPITAL || this == OTHER_INPATIENT

    companion object {
        fun fromRawValue(raw: String?): CareSetting? = entries.firstOrNull { it.rawValue == raw }
    }
}

/** Able to take breaks on shift. "Not sure" is a null [BreakAccess]. */
enum class BreakAccess(val rawValue: String) {
    ALWAYS_USUALLY("alwaysUsually"), SOMETIMES("sometimes"), RARELY_NEVER("rarelyNever");

    companion object {
        fun fromRawValue(raw: String?): BreakAccess? = entries.firstOrNull { it.rawValue == raw }
    }
}

/**
 * The "About your work" answers. [shiftLength], [breaks] and [patientsPerNurse] are
 * null for "Not sure" (an unknown answer adds nothing to the estimate). The constructor
 * rejects values outside the ranges in docs/NURSE-MAP.md §1.
 */
data class NurseProfile(
    val sex: NurseSex,
    val age: Int,
    val yearsInNursing: Int,
    val hoursPerWeek: Int,
    val setting: CareSetting,
    val directCare: Boolean,
    val shiftLength: ShiftLength? = null,
    val breaks: BreakAccess? = null,
    val patientsPerNurse: Int? = null,
) {
    init {
        require(age in AGE_RANGE) { "age must be $AGE_RANGE" }
        require(yearsInNursing in YEARS_RANGE) { "yearsInNursing must be $YEARS_RANGE" }
        require(hoursPerWeek in HOURS_RANGE) { "hoursPerWeek must be $HOURS_RANGE" }
        require(patientsPerNurse == null || patientsPerNurse in PATIENTS_RANGE) { "patientsPerNurse must be $PATIENTS_RANGE" }
    }

    companion object {
        val AGE_RANGE = 18..80
        val YEARS_RANGE = 0..50
        val HOURS_RANGE = 0..100
        val PATIENTS_RANGE = 1..12
    }
}

/**
 * The 7 answers (index 0..4 each) to the Copenhagen Burnout Inventory's work-related items.
 * An item not asked (the Quick check) is null; at least 4 must be answered.
 */
data class CbiAnswers(val answers: List<Int?>) {
    init {
        require(answers.size == 7 && answers.all { it == null || it in 0..4 }) { "seven answers 0..4 (or null) required" }
        require(answers.count { it != null } >= 4) { "at least four answers required" }
    }
}

/** Which questions a result came from (docs/NURSE-MAP.md section 12). */
enum class MapCheck(val rawValue: String) {
    /** 9 questions: 5 about work and items 1, 2, 5 and 7. */
    QUICK("quick"),

    /** 17 questions: all 9 about work, all 7 items and the national comparison question. */
    FULL("full");

    companion object {
        /** Results saved before the Quick check existed were all Full checks. */
        fun fromRawValue(raw: String?): MapCheck = entries.firstOrNull { it.rawValue == raw } ?: FULL
    }
}

// ---------------------------------------------------------------------------------------------
// The model (model.json)
// ---------------------------------------------------------------------------------------------

data class NurseMapStudy(
    val id: String, val label: String, val nurses: Int?, val or: Double, val lo: Double, val hi: Double,
    val weight: Double, val outcome: String, val where: String, val citation: String, val url: String,
)

/** One pooled factor of the meta-analysis. */
data class NurseMapMetaFactor(
    val id: String, val label: String, val unit: String, val k: Int,
    val logOR: Double, val se: Double, val or: Double, val lo: Double, val hi: Double,
    val tau2: Double, val i2: Double, val q: Double, val studies: List<NurseMapStudy>,
)

/** A share of nurses who felt burned out a few times a week or more, for one group. */
data class SurveyGroupRate(val label: String, val n: Int, val high: Double)

data class SurveyYear(val year: Int, val n: Int, val high: Double, val distribution: List<Pair<String, Double>>)

data class NurseMapIntervention(
    val id: String, val plan: List<String>, val wording: String, val figure: String,
    val design: String, val citation: String, val url: String,
)

data class NurseMapCentering(
    val staffingPatients: Double, val shift12Share: Double, val shift10Share: Double,
    val breaksRarelyShare: Double, val breaksSometimesShare: Double,
    val about: String, val staffingSource: String, val shiftSource: String, val breaksSource: String,
)

data class SurveyCalibration(val decile: Int, val predicted: Double, val observed: Double)

/** One sex's share burned out a few times a week or more in 2021, with its 95% CI. */
data class SurveyShare(val n: Int, val high: Double, val lo: Double, val hi: Double)

/** One age band of `survey.bySexAge` (docs/NURSE-MAP.md §13). [maxAge] is null for the top band. */
data class SurveySexAgeRow(
    val label: String,
    val minAge: Int,
    val maxAge: Int?,
    val women: SurveyShare,
    val men: SurveyShare,
    val all: SurveyShare,
)

class NurseMapModel(
    val checkedOn: String,
    val surveyName: String,
    val surveyPublisher: String,
    val surveyUrl: String,
    val surveyOutcome: String,
    val respondents: Int,
    val modelled: Int,
    val femaleShare: Double,
    val prevalence: List<SurveyYear>,
    val byAgeGroup: List<SurveyGroupRate>,
    val byYearsInNursing: List<SurveyGroupRate>,
    val bySetting: List<SurveyGroupRate>,
    val byWeeklyHours: List<SurveyGroupRate>,
    val bySex: List<SurveyGroupRate>,
    /** β by name: const, female, age10, age10_sq, years10, hours_to40_10, hours_over40_10, hospital, inpatient_other, outpatient, patient_care. */
    val coefficients: Map<String, Double>,
    val auc: Double,
    val cvAuc: List<Double>,
    val calibration: List<SurveyCalibration>,
    /** 101 values, non-decreasing: q[0] minimum, q[100] maximum. */
    val quantiles: List<Double>,
    val meta: List<NurseMapMetaFactor>,
    val centering: NurseMapCentering,
    val interventions: List<NurseMapIntervention>,
    /** Inputs for "Where you could be" (docs/NURSE-MAP.md §9). */
    val projection: NurseMapProjectionInputs,
    /** Burnout by sex and age band (docs/NURSE-MAP.md §13); empty when the model has no table. */
    val bySexAge: List<SurveySexAgeRow> = emptyList(),
) {
    init {
        require(quantiles.size == 101) { "101 quantiles required" }
        require((0 until 100).all { quantiles[it] <= quantiles[it + 1] }) { "quantiles must not decrease" }
    }

    fun beta(name: String): Double = coefficients[name] ?: throw IllegalArgumentException("No coefficient $name")

    fun meta(id: String): NurseMapMetaFactor = meta.firstOrNull { it.id == id } ?: throw IllegalArgumentException("No meta factor $id")

    /** Pooled log odds ratio L(id). */
    fun logOR(id: String): Double = meta(id).logOR

    fun intervention(id: String): NurseMapIntervention? = interventions.firstOrNull { it.id == id }

    /** The 2021 answers to the national survey's question (the last survey year). */
    val latestYear: SurveyYear get() = prevalence.maxBy { it.year }

    companion object {
        /** The copy built into the app. */
        val bundled: NurseMapModel by lazy {
            val stream = NurseMapModel::class.java.getResourceAsStream("/nurse-map-model.json")
                ?: error("nurse-map-model.json is missing; copy evidence/nurse-map/model.json")
            stream.use { decode(it.readBytes().toString(Charsets.UTF_8)) }
        }

        @Suppress("UNCHECKED_CAST")
        fun decode(text: String): NurseMapModel {
            val root = JsonReader.parse(text) as Map<String, Any?>
            fun Map<String, Any?>.obj(k: String) = this[k] as Map<String, Any?>
            fun Map<String, Any?>.str(k: String) = this[k] as String
            fun Map<String, Any?>.num(k: String) = this[k] as Double
            fun Map<String, Any?>.int(k: String) = (this[k] as Double).toInt()
            fun Map<String, Any?>.list(k: String) = (this[k] as List<Any?>).map { it as Map<String, Any?> }
            fun Map<String, Any?>.nums(k: String) = (this[k] as List<Any?>).map { it as Double }
            fun groups(m: Map<String, Any?>, k: String) = m.list(k).map { SurveyGroupRate(it.str("label"), it.int("n"), it.num("high")) }

            val survey = root.obj("survey")
            val c = root.obj("centering")
            fun share(m: Map<String, Any?>) = SurveyShare(m.int("n"), m.num("high"), m.num("lo"), m.num("hi"))
            return NurseMapModel(
                checkedOn = root.str("checkedOn"),
                surveyName = survey.str("name"),
                surveyPublisher = survey.str("publisher"),
                surveyUrl = survey.str("url"),
                surveyOutcome = survey.str("outcome"),
                respondents = survey.int("respondents"),
                modelled = survey.int("modelled"),
                femaleShare = survey.num("femaleShare"),
                prevalence = survey.list("prevalence").map { y ->
                    SurveyYear(
                        y.int("year"), y.int("n"), y.num("high"),
                        y.obj("distribution").map { (k, v) -> k to (v as Double) },
                    )
                },
                byAgeGroup = groups(survey, "byAgeGroup"),
                byYearsInNursing = groups(survey, "byYearsInNursing"),
                bySetting = groups(survey, "bySetting"),
                byWeeklyHours = groups(survey, "byWeeklyHours"),
                bySex = groups(survey, "bySex"),
                coefficients = survey.obj("coefficients").mapValues { (_, v) -> (v as Map<String, Any?>).num("beta") },
                auc = survey.num("auc"),
                cvAuc = survey.nums("cvAuc"),
                calibration = survey.list("calibration").map { SurveyCalibration(it.int("decile"), it.num("predicted"), it.num("observed")) },
                quantiles = survey.nums("quantiles"),
                meta = root.list("meta").map { f ->
                    NurseMapMetaFactor(
                        id = f.str("id"), label = f.str("label"), unit = f.str("unit"), k = f.int("k"),
                        logOR = f.num("logOR"), se = f.num("se"), or = f.num("or"), lo = f.num("lo"), hi = f.num("hi"),
                        tau2 = f.num("tau2"), i2 = f.num("i2"), q = f.num("q"),
                        studies = f.list("studies").map { s ->
                            NurseMapStudy(
                                id = s.str("id"), label = s.str("label"), nurses = (s["nurses"] as Double?)?.toInt(),
                                or = s.num("or"), lo = s.num("lo"), hi = s.num("hi"), weight = s.num("weight"),
                                outcome = s.str("outcome"), where = s.str("where"), citation = s.str("citation"), url = s.str("url"),
                            )
                        },
                    )
                },
                centering = NurseMapCentering(
                    staffingPatients = c.num("staffingPatients"), shift12Share = c.num("shift12Share"),
                    shift10Share = c.num("shift10Share"), breaksRarelyShare = c.num("breaksRarelyShare"),
                    breaksSometimesShare = c.num("breaksSometimesShare"),
                    about = c.str("about"), staffingSource = c.str("staffingSource"),
                    shiftSource = c.str("shiftSource"), breaksSource = c.str("breaksSource"),
                ),
                interventions = root.list("interventions").map { i ->
                    NurseMapIntervention(
                        id = i.str("id"), plan = (i["plan"] as List<Any?>).map { it as String }, wording = i.str("wording"),
                        figure = i.str("figure"), design = i.str("design"), citation = i.str("citation"), url = i.str("url"),
                    )
                },
                projection = root.obj("projection").let { pr ->
                    NurseMapProjectionInputs(
                        scoreSD = pr.num("scoreSD"), programG = pr.num("programG"), programGLo = pr.num("programGLo"),
                        programGHi = pr.num("programGHi"), rampWeeks = pr.num("rampWeeks"), horizonWeeks = pr.int("horizonWeeks"),
                        referenceDaysPerWeek = pr.num("referenceDaysPerWeek"), oddsToEffectSize = pr.num("oddsToEffectSize"),
                        programSource = pr.str("programSource"),
                        scoreSDSource = pr.str("scoreSDSource"), scoreSDCitation = pr.str("scoreSDCitation"), scoreSDUrl = pr.str("scoreSDUrl"),
                        oddsToEffectSizeSource = pr.str("oddsToEffectSizeSource"),
                        oddsToEffectSizeCitation = pr.str("oddsToEffectSizeCitation"), oddsToEffectSizeUrl = pr.str("oddsToEffectSizeUrl"),
                    )
                },
                bySexAge = (survey["bySexAge"] as List<Any?>?).orEmpty().map { it as Map<String, Any?> }.map { r ->
                    SurveySexAgeRow(
                        label = r.str("label"), minAge = r.int("minAge"), maxAge = (r["maxAge"] as Double?)?.toInt(),
                        women = share(r.obj("women")), men = share(r.obj("men")), all = share(r.obj("all")),
                    )
                },
            )
        }
    }
}

// ---------------------------------------------------------------------------------------------
// The engine
// ---------------------------------------------------------------------------------------------

/** Which factor a row of "Why you're here" is about. */
enum class MapFactorId(val rawValue: String) {
    HOURS("hours"), AGE("age"), YEARS("years"), SETTING("setting"), DIRECT_CARE("directCare"),
    SEX("sex"), STAFFING("staffing"), SHIFT("shift"), BREAKS("breaks"),
}

/** One factor against a typical nurse: an odds multiplier exp([term]). */
data class MapFactor(val id: MapFactorId, val term: Double) {
    val multiplier: Double get() = exp(term)

    /** The UI lists a factor only when it moves the odds by more than 5% either way. */
    val isShown: Boolean get() = multiplier < 0.95 || multiplier > 1.05
}

data class MapLikelihood(val linearPredictor: Double, val likelihood: Double, val factors: List<MapFactor>) {
    /** Factors to list under "Why you're here": at most five; empty means "Close to typical". */
    val shownFactors: List<MapFactor> get() = factors.filter { it.isShown }.take(5)
}

enum class MapLevel(val number: Int) {
    STEADY(1), WATCH(2), STRAINED(3), HEAVY(4);

    val title: String get() = NurseMapText.levelName(this)
    val wording: String get() = NurseMapText.levelWording(this)

    companion object {
        fun of(number: Int): MapLevel = entries.first { it.number == number.coerceIn(1, 4) }
    }
}

/** The steps of the plan. Each level keeps the steps below it and puts its own first. */
enum class PlanStep(val id: String) {
    UNWIND("unwind"),
    BREATHING_1("breathing-1"),
    PACED_BREATHING("paced-breathing"),
    PROTECT_BREAKS("protect-breaks"),
    MUSCLE_RELAXATION("muscle-relaxation"),
    BODY_SCAN("body-scan"),
    PLAN_RECOVERY("plan-recovery"),
    TALK_TO_SOMEONE("talk-to-someone");

    val title: String get() = NurseMapText.stepTitle(this)
    val line: String get() = NurseMapText.stepLine(this)

    /** The guided session this step opens, if it is one. */
    val session: GuidedSession? get() = GuidedSessions.forStep(this)

    companion object {
        fun fromId(id: String): PlanStep? = entries.firstOrNull { it.id == id }
    }
}

/** Everything the map screen shows for one set of answers. */
data class NurseMapEvaluation(
    val linearPredictor: Double,
    val likelihood: Double,
    val percentile: Double,
    val cbiScore: Double,
    val level: MapLevel,
    val plan: List<PlanStep>,
    val factors: List<MapFactor>,
) {
    val shownFactors: List<MapFactor> get() = factors.filter { it.isShown }.take(5)
}

object NurseMap {
    private val FACTOR_ORDER = listOf(
        MapFactorId.HOURS, MapFactorId.AGE, MapFactorId.YEARS, MapFactorId.SETTING, MapFactorId.DIRECT_CARE,
        MapFactorId.SEX, MapFactorId.STAFFING, MapFactorId.SHIFT, MapFactorId.BREAKS,
    )

    private val PLAN_BY_LEVEL = mapOf(
        1 to listOf(PlanStep.UNWIND, PlanStep.BREATHING_1),
        2 to listOf(PlanStep.PACED_BREATHING, PlanStep.PROTECT_BREAKS),
        3 to listOf(PlanStep.MUSCLE_RELAXATION, PlanStep.BODY_SCAN, PlanStep.PLAN_RECOVERY),
        4 to listOf(PlanStep.TALK_TO_SOMEONE),
    )

    /** Days after the last result when Today gently suggests a retake. */
    const val RETAKE_AFTER_DAYS = 14

    /** Results kept on the phone. */
    const val KEEP_RESULTS = 24

    /** Earlier results drawn as the trail on the map. */
    const val TRAIL = 6

    /**
     * The map's across axis is the percentile among US nurses (0 to 100), the same number as
     * the work-load meter. The US median line sits at 50 and the shaded strip runs from 75.
     */
    const val MAP_MEDIAN_PERCENTILE = 50.0
    const val MAP_TOP_QUARTER_PERCENTILE = 75.0

    /** The score bands of the levels on the map, bottom to top. */
    val LEVEL_BANDS: List<Pair<Double, Double>> = listOf(0.0 to 35.0, 35.0 to 50.0, 50.0 to 75.0, 75.0 to 100.0)

    private fun clamp(x: Double, lo: Double, hi: Double) = min(max(x, lo), hi)

    /**
     * Mean of the answered item scores: 25·k, except item 4 scores 100 - 25·k. Items not
     * asked (null, the Quick check) are left out; at least 4 must be answered.
     */
    fun cbiScore(answers: List<Int?>): Double {
        val checked = CbiAnswers(answers).answers
        var total = 0.0
        var given = 0
        checked.forEachIndexed { i, a ->
            if (a != null) {
                total += if (i == 3) (100 - 25 * a).toDouble() else (25 * a).toDouble()
                given += 1
            }
        }
        return total / given
    }

    /** The Quick check's 4 items, as indices into the 7: items 1, 2, 5 and 7. */
    val QUICK_ITEMS: List<Int> = listOf(0, 1, 4, 6)

    /** Weighted median of age minus years in nursing (NSSRN 2022), for a Quick check without years. */
    const val QUICK_AGE_MINUS_YEARS = 27

    /** The Quick check's 4 answers placed into the 7-item list, null elsewhere. */
    fun quickAnswers(four: List<Int>): List<Int?> {
        require(four.size == 4) { "four answers required" }
        val out = MutableList<Int?>(7) { null }
        QUICK_ITEMS.forEachIndexed { k, i -> out[i] = four[k] }
        return out
    }

    /**
     * A full profile from the Quick check's work questions. Direct care is assumed unless the
     * setting is not patient-facing; shift, breaks and staffing stay unknown. Without [years],
     * years in nursing is age minus [QUICK_AGE_MINUS_YEARS], kept to 0..50.
     *
     * [previous] is the profile from an earlier Full check, if there was one: a Quick check never
     * throws its answers away, so its direct care, shift, breaks and (where the setting asks it)
     * patients per nurse are kept, and only what wasn't known comes from the Quick check's
     * assumptions. Without it the profile is exactly the reference's `quick_profile`.
     */
    fun quickProfile(
        sex: NurseSex,
        age: Int,
        hoursPerWeek: Int,
        setting: CareSetting,
        years: Int? = null,
        previous: NurseProfile? = null,
    ): NurseProfile = NurseProfile(
        sex = sex,
        age = age,
        yearsInNursing = years ?: (age - QUICK_AGE_MINUS_YEARS).coerceIn(0, 50),
        hoursPerWeek = hoursPerWeek,
        setting = setting,
        directCare = previous?.directCare ?: (setting != CareSetting.NOT_PATIENT_FACING),
        shiftLength = previous?.shiftLength,
        breaks = previous?.breaks,
        patientsPerNurse = previous?.patientsPerNurse?.takeIf { setting.asksPatientsPerNurse },
    )

    /** LP, p = 1 / (1 + exp(-LP)) and the factors against a typical nurse. */
    fun likelihood(profile: NurseProfile, model: NurseMapModel = NurseMapModel.bundled): MapLikelihood {
        val b = model::beta
        val c = model.centering
        val share = model.femaleShare
        val xFemale = when (profile.sex) {
            NurseSex.FEMALE -> 1.0
            NurseSex.MALE -> 0.0
            NurseSex.OTHER -> share
        }
        val a = (clamp(profile.age.toDouble(), 20.0, 79.0) - 45) / 10
        val y10 = (clamp(profile.yearsInNursing.toDouble(), 0.0, 45.0) - 15) / 10
        val h = clamp(profile.hoursPerWeek.toDouble(), 0.0, 80.0)
        val to40 = (min(h, 40.0) - 36) / 10
        val over40 = max(h - 40, 0.0) / 10
        val xHospital = if (profile.setting == CareSetting.HOSPITAL) 1.0 else 0.0
        val xInpatient = if (profile.setting == CareSetting.OTHER_INPATIENT) 1.0 else 0.0
        val xOutpatient = if (profile.setting == CareSetting.OUTPATIENT) 1.0 else 0.0
        val care = if (profile.directCare) 1.0 else 0.0

        // Same order of additions as the Python reference, so the doubles match exactly.
        var lp = b("const") + b("female") * xFemale + b("age10") * a + b("age10_sq") * a * a +
            b("years10") * y10 + b("hours_to40_10") * to40 + b("hours_over40_10") * over40 +
            b("hospital") * xHospital + b("inpatient_other") * xInpatient +
            b("outpatient") * xOutpatient + b("patient_care") * care

        val terms = linkedMapOf(
            MapFactorId.HOURS to b("hours_to40_10") * ((min(h, 40.0) - 40) / 10) + b("hours_over40_10") * over40,
            MapFactorId.AGE to b("age10") * a + b("age10_sq") * a * a,
            MapFactorId.YEARS to b("years10") * y10,
            MapFactorId.SETTING to b("hospital") * xHospital + b("inpatient_other") * xInpatient +
                b("outpatient") * xOutpatient - b("hospital"),
            MapFactorId.DIRECT_CARE to b("patient_care") * (care - 1),
            MapFactorId.SEX to b("female") * (xFemale - share),
        )

        profile.patientsPerNurse?.let { n ->
            val off = model.logOR("staffing") * (clamp(n.toDouble(), 1.0, 12.0) - c.staffingPatients)
            lp += off
            terms[MapFactorId.STAFFING] = off
        }
        profile.shiftLength?.let { shift ->
            val off = model.logOR("shift12") * ((if (shift == ShiftLength.TWELVE_PLUS) 1.0 else 0.0) - c.shift12Share) +
                model.logOR("shift10") * ((if (shift == ShiftLength.ABOUT_10) 1.0 else 0.0) - c.shift10Share)
            lp += off
            terms[MapFactorId.SHIFT] = off
        }
        profile.breaks?.let { br ->
            val off = model.logOR("breaksRarely") * ((if (br == BreakAccess.RARELY_NEVER) 1.0 else 0.0) - c.breaksRarelyShare) +
                model.logOR("breaksSometimes") * ((if (br == BreakAccess.SOMETIMES) 1.0 else 0.0) - c.breaksSometimesShare)
            lp += off
            terms[MapFactorId.BREAKS] = off
        }

        val p = 1 / (1 + exp(-lp))
        // sortedByDescending is stable: ties keep FACTOR_ORDER.
        val factors = FACTOR_ORDER.filter { it in terms }.map { MapFactor(it, terms.getValue(it)) }
            .sortedByDescending { abs(it.term) }
        return MapLikelihood(lp, p, factors)
    }

    /** Where [p] falls among US nurses' survey-model estimates, 0 to 100. */
    fun percentile(p: Double, q: List<Double> = NurseMapModel.bundled.quantiles): Double {
        require(q.size == 101) { "101 quantiles required" }
        if (p <= q[0]) return 0.0
        if (p >= q[100]) return 100.0
        var i = 0
        for (j in 0 until 100) if (q[j] <= p) i = j
        return i + (p - q[i]) / (q[i + 1] - q[i])
    }

    fun level(score: Double, percentile: Double): MapLevel {
        var level = when {
            score < 35 -> 1
            score < 50 -> 2
            score < 75 -> 3
            else -> 4
        }
        if (percentile >= 75 && level <= 2) level += 1
        return MapLevel.of(level)
    }

    /** `level_note` in tools/nurse_map_engine.py (SB-02): the level, the level from the score alone, and the rounded percentile. */
    fun levelNote(score: Double, percentile: Double): LevelNote {
        val level = level(score, percentile)
        val alone = level(score, 0.0)
        return LevelNote(level, alone, level != alone, rounded(percentile))
    }

    fun plan(level: MapLevel): List<PlanStep> = (level.number downTo 1).flatMap { PLAN_BY_LEVEL.getValue(it) }

    fun evaluate(profile: NurseProfile, answers: List<Int?>, model: NurseMapModel = NurseMapModel.bundled): NurseMapEvaluation {
        val like = likelihood(profile, model)
        val pct = percentile(like.likelihood, model.quantiles)
        val score = cbiScore(answers)
        val level = level(score, pct)
        return NurseMapEvaluation(like.linearPredictor, like.likelihood, pct, score, level, plan(level), like.factors)
    }

    /** Chart 4's curve, OR(n) = exp(L(staffing)·(n - 4)) for n = 4..10, with the 95% band from the pooled CI. */
    fun staffingBand(model: NurseMapModel = NurseMapModel.bundled): List<StaffingPoint> {
        val f = model.meta("staffing")
        val lnLo = kotlin.math.ln(f.lo)
        val lnHi = kotlin.math.ln(f.hi)
        return (4..10).map { n -> StaffingPoint(n, exp(f.logOR * (n - 4)), exp(lnLo * (n - 4)), exp(lnHi * (n - 4))) }
    }

    /** A whole number for display, halves away from zero (as Swift rounds). */
    fun rounded(value: Double): Int = roundHalfAwayFromZero(value).toInt()

    /** "1.4", "0.7": two significant figures, no trailing zeros. */
    fun multiplierText(multiplier: Double): String =
        BigDecimal(multiplier).round(MathContext(2, RoundingMode.HALF_UP)).stripTrailingZeros().toPlainString()
}

data class StaffingPoint(val patients: Int, val or: Double, val low: Double, val high: Double)

/**
 * "Nurses like you" (docs/NURSE-MAP.md §13): the national survey's share of nurses of the
 * user's sex and age band who felt burned out a few times a week or more in 2021.
 * [otherShare] is the other sex's share (null for "other", which uses all nurses).
 */
data class NursesLikeYou(
    val band: String,
    val share: Double,
    val lo: Double,
    val hi: Double,
    val otherShare: Double?,
    val text: String,
) {
    companion object {
        /** Port of `nurses_like_you` in tools/nurse_map_engine.py; null when the model has no matching row. */
        fun of(sex: NurseSex, age: Int, model: NurseMapModel = NurseMapModel.bundled): NursesLikeYou? {
            val row = model.bySexAge.firstOrNull { age >= it.minAge && (it.maxAge == null || age <= it.maxAge) } ?: return null
            val band = row.label.take(1).lowercase() + row.label.drop(1)
            fun pct(x: Double) = (100 * x + 0.5).toInt()
            val (me, other, who, otherWho) = when (sex) {
                NurseSex.FEMALE -> Quad(row.women, row.men, "women nurses", "men")
                NurseSex.MALE -> Quad(row.men, row.women, "men nurses", "women")
                NurseSex.OTHER -> Quad(row.all, null, "nurses", null)
            }
            val ages = if (band.startsWith("under")) band else "aged $band"
            var text = "Among US $who $ages, ${pct(me.high)}% felt burned out a few times a week or more in 2021"
            text += if (other != null) " ($otherWho the same age: ${pct(other.high)}%)." else "."
            return NursesLikeYou(row.label, me.high, me.lo, me.hi, other?.high, text)
        }

        private data class Quad(val me: SurveyShare, val other: SurveyShare?, val who: String, val otherWho: String?)
    }
}

// ---------------------------------------------------------------------------------------------
// What is kept on the phone
// ---------------------------------------------------------------------------------------------

/**
 * One result on the map. [comparison] is the answer (0..4) to the national survey's question,
 * when given; [check] is which check the answers came from (Full for results saved before
 * the Quick check existed).
 */
data class NurseMapResult(
    val date: DayKey,
    val cbiScore: Double,
    val likelihood: Double,
    val percentile: Double,
    val level: MapLevel,
    val comparison: Int? = null,
    val check: MapCheck = MapCheck.FULL,
)

/**
 * The profile, the last [NurseMap.KEEP_RESULTS] results (oldest first) and the choices for
 * "Your plan" on "Where you could be" ([plan] is null until the nurse changes one).
 */
data class NurseMapRecord(
    val profile: NurseProfile? = null,
    val results: List<NurseMapResult> = emptyList(),
    val plan: NurseMapPlan? = null,
) {
    val isEmpty: Boolean get() = profile == null && results.isEmpty() && plan == null
    val latest: NurseMapResult? get() = results.lastOrNull()

    /** Up to [NurseMap.TRAIL] results before the latest, oldest first. */
    val trail: List<NurseMapResult> get() = results.dropLast(1).takeLast(NurseMap.TRAIL)

    /** Adds [result], replacing one from the same day, keeping the newest [NurseMap.KEEP_RESULTS]. */
    fun adding(profile: NurseProfile, result: NurseMapResult): NurseMapRecord = NurseMapRecord(
        profile = profile,
        results = (results.filter { it.date != result.date } + result).sortedBy { it.date }.takeLast(NurseMap.KEEP_RESULTS),
        plan = plan,
    )

    /**
     * True when there is a profile but no Full check among the results: direct care, shift,
     * breaks and staffing were assumed by the Quick check, never answered.
     */
    val onlyQuickAnswered: Boolean get() = profile != null && results.isNotEmpty() && results.none { it.check == MapCheck.FULL }

    /** The plan's choices as saved, or the standard plan (3 days a week, no work changes; SB-02). */
    val planOrDefault: NurseMapPlan get() = NurseMapProjections.activePlan(plan)

    /** True when the last result is [NurseMap.RETAKE_AFTER_DAYS] days old or more. */
    fun retakeDue(today: DayKey): Boolean = latest?.let { today.daysSince(it.date) >= NurseMap.RETAKE_AFTER_DAYS } ?: false

    /** Plain values for the JSON export and for storage (keys sorted by the writer). */
    fun toValue(): Map<String, Any> = buildMap {
        profile?.let { put("profile", profileValue(it)) }
        put("results", results.map(::resultValue))
        plan?.let { put("plan", it.toValue()) }
    }

    private fun profileValue(p: NurseProfile): Map<String, Any> = buildMap {
        put("sex", p.sex.rawValue)
        put("age", p.age)
        put("yearsInNursing", p.yearsInNursing)
        put("hoursPerWeek", p.hoursPerWeek)
        put("setting", p.setting.rawValue)
        put("directCare", p.directCare)
        put("shiftLength", p.shiftLength?.rawValue ?: UNKNOWN)
        put("breaks", p.breaks?.rawValue ?: UNKNOWN)
        // Unknown patients per nurse is left out (the JSON writer has no null).
        p.patientsPerNurse?.let { put("patientsPerNurse", it) }
    }

    private fun resultValue(r: NurseMapResult): Map<String, Any> = buildMap {
        put("date", r.date.toString())
        put("cbiScore", r.cbiScore)
        put("likelihood", r.likelihood)
        put("percentile", r.percentile)
        put("level", r.level.number)
        r.comparison?.let { put("comparison", it) }
        put("check", r.check.rawValue)
    }

    fun encode(): String = Json.pretty(toValue())

    companion object {
        const val UNKNOWN = "unknown"

        /** Reads what [encode] wrote. Anything unreadable gives an empty record (never a crash). */
        @Suppress("UNCHECKED_CAST")
        fun decode(text: String?): NurseMapRecord {
            if (text.isNullOrBlank()) return NurseMapRecord()
            return try {
                val root = JsonReader.parse(text) as Map<String, Any?>
                val profile = (root["profile"] as Map<String, Any?>?)?.let { p ->
                    try {
                        NurseProfile(
                            sex = NurseSex.fromRawValue(p["sex"] as String?) ?: return@let null,
                            age = (p["age"] as Double).toInt(),
                            yearsInNursing = (p["yearsInNursing"] as Double).toInt(),
                            hoursPerWeek = (p["hoursPerWeek"] as Double).toInt(),
                            setting = CareSetting.fromRawValue(p["setting"] as String?) ?: return@let null,
                            directCare = p["directCare"] as Boolean,
                            shiftLength = ShiftLength.fromRawValue(p["shiftLength"] as String?),
                            breaks = BreakAccess.fromRawValue(p["breaks"] as String?),
                            patientsPerNurse = (p["patientsPerNurse"] as Double?)?.toInt(),
                        )
                    } catch (_: Exception) {
                        null
                    }
                }
                val results = ((root["results"] as List<Any?>?) ?: emptyList()).mapNotNull { any ->
                    try {
                        val r = any as Map<String, Any?>
                        NurseMapResult(
                            date = DayKey.parse(r["date"] as String) ?: return@mapNotNull null,
                            cbiScore = r["cbiScore"] as Double,
                            likelihood = r["likelihood"] as Double,
                            percentile = r["percentile"] as Double,
                            level = MapLevel.of((r["level"] as Double).toInt()),
                            comparison = (r["comparison"] as Double?)?.toInt()?.takeIf { it in 0..4 },
                            check = MapCheck.fromRawValue(r["check"] as String?),
                        )
                    } catch (_: Exception) {
                        null
                    }
                }
                // Saved before projections existed: no plan, which reads as the defaults.
                val plan = (root["plan"] as Map<String, Any?>?)?.let { NurseMapPlan.fromValue(it) }
                NurseMapRecord(profile, results.sortedBy { it.date }.takeLast(NurseMap.KEEP_RESULTS), plan)
            } catch (_: Exception) {
                NurseMapRecord()
            }
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Guided sessions (docs/NURSE-MAP.md §4)
// ---------------------------------------------------------------------------------------------

/** How the breathing circle moves during a step. */
enum class BreathMotion { NONE, IN, HOLD, OUT }

data class GuidedStep(val text: String, val seconds: Int, val detail: String? = null, val motion: BreathMotion = BreathMotion.NONE)

/** A timed list of steps. Data, so it can later move into the content pack. */
data class GuidedSession(
    val id: String,
    val title: String,
    val steps: List<GuidedStep>,
    /** Shown on the first screen before starting, when there is something to say. */
    val note: String? = null,
) {
    val totalSeconds: Int get() = steps.sumOf { it.seconds }

    /** Seconds from the start at which step [index] begins. */
    fun startOf(index: Int): Int = steps.take(index).sumOf { it.seconds }

    /** The step running [elapsed] seconds in, or null once the session is over. */
    fun stepIndexAt(elapsed: Double): Int? {
        if (elapsed < 0) return 0
        var end = 0
        steps.forEachIndexed { i, s ->
            end += s.seconds
            if (elapsed < end) return i
        }
        return null
    }
}

object GuidedSessions {
    val pacedBreathing: GuidedSession = GuidedSession(
        id = PlanStep.PACED_BREATHING.id,
        title = "Four minutes of paced breathing",
        steps = List(17) {
            listOf(
                GuidedStep("Breathe in", 4, motion = BreathMotion.IN),
                GuidedStep("Hold", 4, motion = BreathMotion.HOLD),
                GuidedStep("Breathe out", 6, motion = BreathMotion.OUT),
            )
        }.flatten() + GuidedStep("Done", 2),
    )

    /** The seven muscle groups, in order. */
    val muscleGroups = listOf("hands and forearms", "upper arms", "shoulders", "face", "chest and stomach", "legs", "feet")

    val muscleRelaxation: GuidedSession = GuidedSession(
        id = PlanStep.MUSCLE_RELAXATION.id,
        title = "Muscle relaxation, 8 minutes",
        note = "Skip any area that hurts.",
        steps = buildList {
            add(GuidedStep("Get comfortable, sitting or lying down.", 20))
            muscleGroups.forEach { group ->
                add(GuidedStep("Tense your $group... hold.", 7))
                add(GuidedStep("Let go. Notice the difference.", 23, detail = group.capitalized()))
            }
            add(GuidedStep("Now go round again, more gently.", 10))
            muscleGroups.forEach { group ->
                add(GuidedStep("Tense lightly", 5, detail = group.capitalized()))
                add(GuidedStep("Release", 25, detail = group.capitalized()))
            }
            add(GuidedStep("Breathe normally and rest.", 30))
        },
    )

    /** The eight body-scan areas, head to feet. */
    val bodyAreas = listOf(
        "top of your head", "face and jaw", "neck and shoulders", "arms and hands",
        "chest and breathing", "stomach and back", "hips and legs", "feet",
    )

    val bodyScan: GuidedSession = GuidedSession(
        id = PlanStep.BODY_SCAN.id,
        title = "A guided body scan, 6 minutes",
        steps = buildList {
            add(GuidedStep("Settle in and close your eyes if you like.", 20))
            bodyAreas.forEach { area ->
                add(GuidedStep(area.capitalized(), 40, detail = "Notice the area. If it feels tight, let it soften."))
            }
            add(GuidedStep("Notice your whole body, then open your eyes.", 20))
        },
    )

    val all: List<GuidedSession> = listOf(pacedBreathing, muscleRelaxation, bodyScan)

    fun byId(id: String): GuidedSession? = all.firstOrNull { it.id == id }

    fun forStep(step: PlanStep): GuidedSession? = byId(step.id)

    private fun String.capitalized(): String = replaceFirstChar { it.uppercaseChar() }
}

// ---------------------------------------------------------------------------------------------
// Wording that must match the spec exactly (docs/NURSE-MAP.md §1, §3, §8)
// ---------------------------------------------------------------------------------------------

object NurseMapText {
    /** The Copenhagen Burnout Inventory's work-related burnout items, as published. */
    val cbiQuestions = listOf(
        "Do you feel worn out at the end of the working day?",
        "Are you exhausted in the morning at the thought of another day at work?",
        "Do you feel that every working hour is tiring for you?",
        "Do you have enough energy for family and friends during leisure time?",
        "Is your work emotionally exhausting?",
        "Does your work frustrate you?",
        "Do you feel burnt out because of your work?",
    )

    /** A helper line under a question, for nurses who work shifts (question 2 only). */
    fun cbiHelper(index: Int): String? = if (index == 1) "Or before your next shift." else null

    val frequencyAnswers = listOf("Never or almost never", "Seldom", "Sometimes", "Often", "Always")
    val degreeAnswers = listOf("To a very low degree", "To a low degree", "Somewhat", "To a high degree", "To a very high degree")

    /** Items 1 to 4 are answered by frequency, 5 to 7 by degree. */
    fun cbiAnswers(index: Int): List<String> = if (index < 4) frequencyAnswers else degreeAnswers

    const val comparisonQuestion = "Over the past month, how often have you felt burned out from your work?"
    val comparisonAnswers = listOf("Never", "A few times a year", "A few times a month", "A few times a week", "Every day")

    fun levelName(level: MapLevel): String = when (level) {
        MapLevel.STEADY -> "Steady"
        MapLevel.WATCH -> "Watch"
        MapLevel.STRAINED -> "Strained"
        MapLevel.HEAVY -> "Heavy"
    }

    fun levelWording(level: MapLevel): String = when (level) {
        MapLevel.STEADY -> "Your answers sit in the steady zone. Keep the small habits that help."
        MapLevel.WATCH -> "Some signs of strain. A few minutes of recovery each day can help you stay ahead of it."
        MapLevel.STRAINED -> "Your answers are in the range studies call moderate. It's worth making room for stronger recovery and looking at what's driving it."
        MapLevel.HEAVY -> "Your answers are in the range studies call high. You don't have to handle this alone: talking with someone is a strong next step."
    }

    const val crisis = "If you are in crisis or thinking about harming yourself, call or text 988 in the US, or your local emergency number."

    fun stepTitle(step: PlanStep): String = when (step) {
        PlanStep.UNWIND -> "Unwind for a minute"
        PlanStep.BREATHING_1 -> "One-minute breathing"
        PlanStep.PACED_BREATHING -> "Four minutes of paced breathing"
        PlanStep.PROTECT_BREAKS -> "Protect your next break"
        PlanStep.MUSCLE_RELAXATION -> "Muscle relaxation, 8 minutes"
        PlanStep.BODY_SCAN -> "A guided body scan, 6 minutes"
        PlanStep.PLAN_RECOVERY -> "Plan some recovery"
        PlanStep.TALK_TO_SOMEONE -> "Talk with someone you trust"
    }

    fun stepLine(step: PlanStep): String = when (step) {
        PlanStep.UNWIND -> "Three light games for a short break."
        PlanStep.BREATHING_1 -> "A slow breath in, a longer breath out."
        PlanStep.PACED_BREATHING -> "Breathe in for 4, hold for 4, out for 6. The app keeps time."
        PlanStep.PROTECT_BREAKS -> "Set a reminder to step away for a few minutes on your next shift."
        PlanStep.MUSCLE_RELAXATION -> "Tense and release one muscle group at a time."
        PlanStep.BODY_SCAN -> "Move your attention slowly from head to feet."
        PlanStep.PLAN_RECOVERY -> "Ideas for time off, your schedule and asking for support."
        PlanStep.TALK_TO_SOMEONE -> "A counselor, your employee assistance program, or your doctor can help you think this through."
    }

    /**
     * "Studies using this questionnaire call scores of 50 to 74 moderate." The band is
     * only ever described this way, never as something the user has.
     */
    fun scoreBandSentence(score: Double): String = when {
        score < 50 -> "Studies using this questionnaire call scores under 50 low."
        score < 75 -> "Studies using this questionnaire call scores of 50 to 74 moderate."
        score < 100 -> "Studies using this questionnaire call scores of 75 to 99 high."
        else -> "Studies using this questionnaire call a score of 100 severe."
    }

    /** The map's accessible summary (docs/NURSE-MAP.md §5.3). */
    fun summary(score: Double, likelihood: Double, percentile: Double, level: MapLevel): String =
        "Your score is ${NurseMap.rounded(score)} of 100 and your work-pattern likelihood is " +
            "${NurseMap.rounded(likelihood * 100)}%, higher than about ${NurseMap.rounded(percentile)}% of US nurses. " +
            "Level ${level.number}: ${level.title}."

    /** "about 1.4 times the odds". */
    fun multiplier(m: Double): String = "about ${NurseMap.multiplierText(m)} times the odds"

    // The plan-recovery page.
    const val recoveryTimeOffTitle = "Time off"
    const val recoveryTimeOff = "Look at your next four weeks and choose one stretch of days off to protect."
    const val recoveryScheduleTitle = "Your schedule"
    const val recoverySchedule = "Nurses with more say over their shift length reported less exhaustion. If you can, ask about self-scheduling or a different shift pattern."
    const val recoveryStaffingTitle = "Staffing and breaks"
    const val recoveryStaffing = "Research links heavy patient loads and missed breaks with burnout. Raising it with your manager, a unit council or your union is not complaining; it is part of the picture."

    // The talk-to-someone page.
    const val talkEap = "Many employers offer a free, confidential employee assistance program (EAP). Your HR page or badge card usually lists the number."
    val talkOptions = listOf("A licensed counselor or therapist", "Your primary care doctor", "A peer support group for nurses")
}
