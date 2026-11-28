package com.burnoutguard.core

import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/*
 * The Outlook and What-if engines. The exact rules are in docs/ENGINES.md and the
 * Python reference in tools/reference_engines.py. Tests compare this file with the
 * reference's output (evidence/golden/engine_cases.json) to within 1e-9.
 *
 * Everything here describes the user's own check-ins. Nothing is a diagnosis.
 */

internal object EngineMath {
    const val PHI = 0.9
    const val Z80 = 1.2815515655446004
    const val TOL = 1e-9

    fun clamp(x: Double, lo: Double, hi: Double): Double = min(max(x, lo), hi)

    fun sum(xs: List<Double>): Double {
        var s = 0.0
        for (x in xs) s += x
        return s
    }

    fun mean(xs: List<Double>): Double = sum(xs) / xs.size

    fun variance(xs: List<Double>): Double {
        if (xs.size < 2) return 0.0
        val m = mean(xs)
        return sum(xs.map { (it - m) * (it - m) }) / (xs.size - 1)
    }

    fun sd(xs: List<Double>): Double = sqrt(variance(xs))

    fun erf(x: Double): Double {
        val t = 1.0 / (1.0 + 0.3275911 * abs(x))
        val y = 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-x * x)
        return if (x >= 0) y else -y
    }

    fun phi(x: Double): Double = 0.5 * (1.0 + erf(x / sqrt(2.0)))

    fun phiSum(j: Int): Double {
        var p = 1.0
        var s = 0.0
        repeat(j) {
            p *= PHI
            s += p
        }
        return s
    }
}

/** The score without the downtime item (0 to 85). */
val CheckIn.coreScore: Double
    get() = (625 * (5 - sleep) + 500 * (5 - energy) + 625 * (5 - mood) + 500 * minOf(bodySignals.size, 3)) / 100.0

/** The score without the sleep and downtime items (0 to 60). */
val CheckIn.restScore: Double
    get() = (500 * (5 - energy) + 625 * (5 - mood) + 500 * minOf(bodySignals.size, 3)) / 100.0

/** Check-ins on or before [today], one per day (the latest recorded wins), oldest first. */
internal fun prepareCheckIns(checkIns: List<CheckIn>, today: DayKey): List<CheckIn> {
    val best = LinkedHashMap<DayKey, CheckIn>()
    for (c in checkIns) {
        if (c.day > today) continue
        val current = best[c.day]
        if (current == null || c.recordedAt >= current.recordedAt) best[c.day] = c
    }
    return best.values.sortedBy { it.day }
}

/** The day windows every engine shares, anchored at the last check-in. */
internal class Windows(val obs: List<CheckIn>) {
    val last: DayKey = obs.last().day
    val w: List<CheckIn> = obs.filter { last.daysSince(it.day) in 0..89 }
    val b: List<CheckIn> = obs.filter { last.daysSince(it.day) in 0..29 }

    /** Days at or above this count as heavier than usual. */
    val threshold: Double = run {
        val v = w.map { it.strain }.sorted()
        val m = v.size
        if (m < 2) {
            40.0
        } else {
            val r = 0.75 * (m - 1)
            val f = floor(r).toInt()
            val c = min(f + 1, m - 1)
            max(v[f] + (r - f) * (v[c] - v[f]), 40.0)
        }
    }
}

// ------------------------------------------------------------------ Outlook

enum class OutlookModel { DAMPED_TREND, RECENT_AVERAGE }
enum class DayTag { NONE, POSSIBLY_HEAVIER, LIKELY_HEAVIER }
enum class WeekLevel { STEADY, BUILDING, HEAVY_STRETCH }
enum class WeekDirection { RISING, FLAT, EASING }

data class OutlookDay(
    val day: DayKey,
    val horizon: Int,
    val expected: Double,
    val low: Double,
    val high: Double,
    val pHeavier: Double,
    val tag: DayTag,
)

data class OutlookAccuracy(
    val evaluated: Int,
    val typicalError: Double,
    val within10: Double,
    val baselineError: Double,
)

sealed interface Outlook {
    /** Check-ins still needed before an outlook can be shown (0 once it can). */
    val remaining: Int

    data class NeedMoreData(val have: Int, val need: Int, override val remaining: Int) : Outlook
    data class Stale(val lastDay: DayKey, override val remaining: Int) : Outlook
    data class NeedRecentData(val have: Int, val need: Int, override val remaining: Int) : Outlook
    data class Ready(
        override val remaining: Int,
        val model: OutlookModel,
        val alpha: Double,
        val beta: Double,
        val sigma: Double,
        val threshold: Double,
        val origin: DayKey,
        val days: List<OutlookDay>,
        val expectedHeavierDays: Double,
        val usualHeavierDays: Double,
        val weekLevel: WeekLevel,
        val recentAverage: Double,
        val direction: WeekDirection,
        val accuracy: OutlookAccuracy?,
    ) : Outlook
}

object OutlookEngine {
    private data class Fit(val alpha: Double, val beta: Double, val level: Double, val trend: Double)

    private class Point(val day: DayKey, val x: Double)

    fun outlook(checkIns: List<CheckIn>, today: DayKey): Outlook {
        val obs = prepareCheckIns(checkIns, today)
        if (obs.isEmpty()) return Outlook.NeedMoreData(0, 14, 14)
        val win = Windows(obs)
        val last = win.last
        val m = win.w.size
        val recent = obs.count { last.daysSince(it.day) in 0..13 }
        val remaining = max(max(14 - m, 7 - recent), 0)
        if (m < 14) return Outlook.NeedMoreData(m, 14, remaining)
        if (today.daysSince(last) > 3) return Outlook.Stale(last, remaining)
        if (recent < 7) return Outlook.NeedRecentData(recent, 7, remaining)

        val series = win.w.map { Point(it.day, it.strain) }
        val candidates = (7 until m).mapNotNull { k ->
            val gap = series[k].day.daysSince(series[k - 1].day)
            if (gap <= 3) k to gap else null
        }.takeLast(30)
        val e1 = ArrayList<Double>()
        val e0 = ArrayList<Double>()
        for ((k, gap) in candidates) {
            val prefix = series.subList(0, k)
            val fit = fitDampedTrend(prefix)
            e1 += series[k].x - EngineMath.clamp(forecast(fit.level, fit.trend, gap), 0.0, 100.0)
            e0 += series[k].x - recentAverage(prefix)
        }
        val evaluated = candidates.size
        val model: OutlookModel
        val sigma: Double
        var accuracy: OutlookAccuracy? = null
        if (evaluated < 6) {
            model = OutlookModel.RECENT_AVERAGE
            sigma = max(4.0, EngineMath.sd(win.b.map { it.strain }))
        } else {
            val mae1 = EngineMath.mean(e1.map { abs(it) })
            val mae0 = EngineMath.mean(e0.map { abs(it) })
            model = if (evaluated >= 12 && mae1 < 0.90 * mae0 - EngineMath.TOL) OutlookModel.DAMPED_TREND else OutlookModel.RECENT_AVERAGE
            val errors = if (model == OutlookModel.DAMPED_TREND) e1 else e0
            sigma = max(4.0, sqrt(EngineMath.mean(errors.map { it * it })))
            accuracy = OutlookAccuracy(
                evaluated = evaluated,
                typicalError = EngineMath.mean(errors.map { abs(it) }),
                within10 = errors.count { abs(it) <= 10 }.toDouble() / evaluated,
                baselineError = mae0,
            )
        }

        val threshold = win.threshold
        val fit = if (model == OutlookModel.DAMPED_TREND) fitDampedTrend(series) else null
        val average = recentAverage(series)
        val alpha = fit?.alpha ?: 0.0
        val beta = fit?.beta ?: 0.0
        val first = maxOf(last.adding(1), today)
        val days = (0 until 7).map { i ->
            val target = first.adding(i)
            val h = target.daysSince(last)
            val raw: Double
            val sigmaH: Double
            if (fit != null) {
                raw = forecast(fit.level, fit.trend, h)
                var acc = 1.0
                for (j in 1 until h) {
                    val g = alpha + beta * EngineMath.phiSum(j)
                    acc += g * g
                }
                sigmaH = sigma * sqrt(acc)
            } else {
                raw = average
                sigmaH = sigma * sqrt(1.0 + (h - 1) * 0.0625)
            }
            val p = 1.0 - EngineMath.phi((threshold - raw) / sigma)
            val tag = when {
                p >= 0.5 -> DayTag.LIKELY_HEAVIER
                p >= 0.3 -> DayTag.POSSIBLY_HEAVIER
                else -> DayTag.NONE
            }
            OutlookDay(
                day = target, horizon = h,
                expected = EngineMath.clamp(raw, 0.0, 100.0),
                low = EngineMath.clamp(raw - EngineMath.Z80 * sigmaH, 0.0, 100.0),
                high = EngineMath.clamp(raw + EngineMath.Z80 * sigmaH, 0.0, 100.0),
                pHeavier = p, tag = tag,
            )
        }
        val expectedHeavier = EngineMath.sum(days.map { it.pHeavier })
        val usual = 7.0 * win.w.count { it.strain >= threshold } / m
        val excess = expectedHeavier - usual
        val weekLevel = when {
            excess < 1.5 -> WeekLevel.STEADY
            excess < 3.0 -> WeekLevel.BUILDING
            else -> WeekLevel.HEAVY_STRETCH
        }
        val change = days.last().expected - average
        val direction = when {
            change >= 5 -> WeekDirection.RISING
            change <= -5 -> WeekDirection.EASING
            else -> WeekDirection.FLAT
        }
        return Outlook.Ready(
            remaining = remaining, model = model, alpha = alpha, beta = beta, sigma = sigma,
            threshold = threshold, origin = last, days = days,
            expectedHeavierDays = expectedHeavier, usualHeavierDays = usual, weekLevel = weekLevel,
            recentAverage = average, direction = direction, accuracy = accuracy,
        )
    }

    private fun forecast(level: Double, trend: Double, h: Int): Double = level + EngineMath.phiSum(h) * trend

    private fun recentAverage(series: List<Point>): Double {
        val lastDay = series.last().day
        return EngineMath.mean(series.filter { lastDay.daysSince(it.day) in 0..6 }.map { it.x })
    }

    private fun fitDampedTrend(series: List<Point>): Fit {
        var best: Fit? = null
        var bestSse = 0.0
        for (alpha in doubleArrayOf(0.2, 0.35, 0.5, 0.7)) {
            for (beta in doubleArrayOf(0.0, 0.05, 0.1)) {
                val (level, trend, sse) = fitState(series, alpha, beta)
                if (best == null || sse < bestSse - EngineMath.TOL) {
                    best = Fit(alpha, beta, level, trend)
                    bestSse = sse
                }
            }
        }
        return best!!
    }

    private fun fitState(series: List<Point>, alpha: Double, beta: Double): Triple<Double, Double, Double> {
        val burn = min(5, series.size)
        var level = EngineMath.mean(series.take(burn).map { it.x })
        var trend = 0.0
        var sse = 0.0
        var seen = 0
        val values = series.associate { it.day to it.x }
        var c = series.first().day
        val lastDay = series.last().day
        while (c <= lastDay) {
            val pred = level + EngineMath.PHI * trend
            val v = values[c]
            if (v != null) {
                val e = v - pred
                seen += 1
                if (seen > burn) sse += e * e
                level = pred + alpha * e
                trend = EngineMath.PHI * trend + beta * e
            } else {
                level = pred
                trend = EngineMath.PHI * trend
            }
            c = c.adding(1)
        }
        return Triple(level, trend, sse)
    }
}

// ------------------------------------------------------------------ What if

enum class WhatIfKind { LUNCH, BREATHING, DOWNTIME, SLEEP }
enum class WhatIfSource { RESEARCH, RESEARCH_PLUS_YOURS, YOURS }

sealed interface WhatIf {
    data class NeedMoreData(val have: Int, val need: Int) : WhatIf
    data class Stale(val lastDay: DayKey) : WhatIf
    data class NeedMoreOfEach(val haveWith: Int, val haveWithout: Int, val need: Int) : WhatIf
    data class NeedMoreHistory(val have: Int, val need: Int) : WhatIf
    data class NeedMoreVariety(val have: Int, val need: Int) : WhatIf
    data object AlreadyEveryDay : WhatIf
    data object AlreadyAtTop : WhatIf
    data class NoClearPattern(val source: WhatIfSource, val n1: Int, val n0: Int) : WhatIf
    data class Ready(
        val source: WhatIfSource,
        val n1: Int,
        val n0: Int,
        val shift: Double,
        val shiftLow: Double,
        val shiftHigh: Double,
        val averageNow: Double,
        val averageAfter: Double,
        val averageAfterLow: Double,
        val averageAfterHigh: Double,
        val heavierNow: Double,
        val heavierAfter: Double,
        /** Habit and downtime scenarios only. */
        val currentDays: Int? = null,
        val targetDays: Int? = null,
        val defaultCurrentDays: Int? = null,
        /** Downtime and sleep: the part that comes straight from how the score is built. */
        val directShare: Double? = null,
        /** Sleep: how many points better on the 1 to 5 scale (up to 1). */
        val sleepStep: Double? = null,
    ) : WhatIf
}

object WhatIfEngine {
    /** Research starting points; generated from evidence/evidence.json. */
    val lunchEffect: Double get() = EvidenceLibrary.entry("microbreaks-fatigue")!!.effect!!
    val breathingEffect: Double get() = EvidenceLibrary.entry("breathwork-stress")!!.effect!!

    private class Base(val win: Windows, val mu: Double, val s: Double, val heavierNow: Double) {
        fun h(y: Double): Double = 1.0 - EngineMath.phi((win.threshold - y) / s)
    }

    private sealed interface Prep {
        class Ok(val base: Base) : Prep
        class Blocked(val status: WhatIf) : Prep
    }

    private fun baseline(checkIns: List<CheckIn>, today: DayKey): Prep {
        val obs = prepareCheckIns(checkIns, today)
        if (obs.isEmpty()) return Prep.Blocked(WhatIf.NeedMoreData(0, 10))
        val win = Windows(obs)
        val nB = win.b.size
        if (nB < 10) return Prep.Blocked(WhatIf.NeedMoreData(nB, 10))
        if (today.daysSince(win.last) > 3) return Prep.Blocked(WhatIf.Stale(win.last))
        val xs = win.b.map { it.strain }
        return Prep.Ok(
            Base(
                win = win,
                mu = EngineMath.mean(xs),
                s = max(6.0, EngineMath.sd(xs)),
                heavierNow = 30.0 * xs.count { it >= win.threshold } / nB,
            )
        )
    }

    private fun defaultDays(flags: List<Boolean>, fallback: Int): Int {
        val n = flags.size
        val k = flags.count { it }
        return if (n >= 7) (14 * k + n) / (2 * n) else fallback
    }

    private fun project(
        base: Base, source: WhatIfSource, n1: Int, n0: Int,
        shift: Double, low: Double, high: Double,
        current: Int, requestedTarget: Int, defaultCurrent: Int, directShare: Boolean,
    ): WhatIf.Ready {
        val target = max(requestedTarget, current)
        val c = current / 7.0
        val g = target / 7.0
        fun after(q: Double) = EngineMath.clamp(base.mu - q * (g - c), 0.0, 100.0)
        val muWithout = base.mu + c * shift
        val muWith = muWithout - shift
        val before = c * base.h(muWith) + (1.0 - c) * base.h(muWithout)
        val afterH = g * base.h(muWith) + (1.0 - g) * base.h(muWithout)
        val heavierAfter = if (before == 0.0) base.heavierNow else EngineMath.clamp(base.heavierNow * afterH / before, 0.0, 30.0)
        return WhatIf.Ready(
            source = source, n1 = n1, n0 = n0, shift = shift, shiftLow = low, shiftHigh = high,
            averageNow = base.mu, averageAfter = after(shift),
            averageAfterLow = after(high), averageAfterHigh = after(low),
            heavierNow = base.heavierNow, heavierAfter = heavierAfter,
            currentDays = current, targetDays = target, defaultCurrentDays = defaultCurrent,
            directShare = if (directShare) 15.0 * (g - c) else null,
        )
    }

    /** Lunch break or breathing. [currentDays] and [targetDays] are days a week (0 to 7); null for the defaults. */
    fun habit(
        kind: WhatIfKind,
        checkIns: List<CheckIn>,
        today: DayKey,
        breathingDays: Collection<DayKey> = emptyList(),
        currentDays: Int? = null,
        targetDays: Int? = null,
    ): WhatIf {
        require(kind == WhatIfKind.LUNCH || kind == WhatIfKind.BREATHING)
        val base = when (val p = baseline(checkIns, today)) {
            is Prep.Blocked -> return p.status
            is Prep.Ok -> p.base
        }
        val win = base.win
        val d = if (kind == WhatIfKind.LUNCH) lunchEffect else breathingEffect
        val priorMean = 0.5 * d * base.s
        val priorSd = priorMean / EngineMath.Z80

        val pairs = ArrayList<Pair<CheckIn, Boolean>>()
        val fallback: Int
        if (kind == WhatIfKind.LUNCH) {
            for (c in win.w) c.tookLunchBreak?.let { pairs += c to it }
            fallback = 2
        } else {
            val log = breathingDays.filter { it <= today }.toSortedSet()
            if (log.isNotEmpty() && log.first() <= win.last) {
                val first = log.first()
                for (c in win.w) {
                    val prev = c.day.adding(-1)
                    if (prev >= first) pairs += c to (prev in log)
                }
            }
            fallback = 0
        }
        val recentFlags = pairs.filter { win.last.daysSince(it.first.day) in 0..13 }.map { it.second }
        val defaultCurrent = defaultDays(recentFlags, fallback)
        val current = (currentDays ?: defaultCurrent).coerceIn(0, 7)
        if (current == 7) return WhatIf.AlreadyEveryDay
        val target = (targetDays ?: min(7, current + 2)).coerceIn(0, 7)

        val g1 = pairs.filter { it.second }.map { it.first.strain }
        val g0 = pairs.filter { !it.second }.map { it.first.strain }
        val shift: Double
        val shiftSd: Double
        val source: WhatIfSource
        if (g1.size >= 5 && g0.size >= 5) {
            val observed = EngineMath.mean(g0) - EngineMath.mean(g1)
            val se = max(1.0, sqrt(EngineMath.variance(g1) / g1.size + EngineMath.variance(g0) / g0.size))
            val w0 = 1.0 / (priorSd * priorSd)
            val w1 = min(1.0 / (se * se), w0)
            shift = (w0 * priorMean + w1 * observed) / (w0 + w1)
            shiftSd = sqrt(1.0 / (w0 + w1))
            source = WhatIfSource.RESEARCH_PLUS_YOURS
        } else {
            shift = priorMean
            shiftSd = priorSd
            source = WhatIfSource.RESEARCH
        }
        if (shift <= 0) return WhatIf.NoClearPattern(source, g1.size, g0.size)
        val low = max(0.0, shift - EngineMath.Z80 * shiftSd)
        val high = shift + EngineMath.Z80 * shiftSd
        return project(base, source, g1.size, g0.size, shift, low, high, current, target, defaultCurrent, directShare = false)
    }

    fun downtime(checkIns: List<CheckIn>, today: DayKey, currentDays: Int? = null, targetDays: Int? = null): WhatIf {
        val base = when (val p = baseline(checkIns, today)) {
            is Prep.Blocked -> return p.status
            is Prep.Ok -> p.base
        }
        val win = base.win
        val g1 = win.w.filter { it.hadDowntime }.map { it.coreScore }
        val g0 = win.w.filter { !it.hadDowntime }.map { it.coreScore }
        if (g1.size < 5 || g0.size < 5) return WhatIf.NeedMoreOfEach(g1.size, g0.size, 5)
        val flags = win.b.filter { win.last.daysSince(it.day) in 0..13 }.map { it.hadDowntime }
        val defaultCurrent = defaultDays(flags, 2)
        val current = (currentDays ?: defaultCurrent).coerceIn(0, 7)
        if (current == 7) return WhatIf.AlreadyEveryDay
        val target = (targetDays ?: min(7, current + 2)).coerceIn(0, 7)
        val feel = EngineMath.mean(g0) - EngineMath.mean(g1)
        val se = max(1.0, sqrt(EngineMath.variance(g1) / g1.size + EngineMath.variance(g0) / g0.size))
        val shift = 15.0 + feel
        if (shift <= 0) return WhatIf.NoClearPattern(WhatIfSource.YOURS, g1.size, g0.size)
        val low = max(0.0, shift - EngineMath.Z80 * se)
        val high = shift + EngineMath.Z80 * se
        return project(base, WhatIfSource.YOURS, g1.size, g0.size, shift, low, high, current, target, defaultCurrent, directShare = true)
    }

    fun sleep(checkIns: List<CheckIn>, today: DayKey): WhatIf {
        val base = when (val p = baseline(checkIns, today)) {
            is Prep.Blocked -> return p.status
            is Prep.Ok -> p.base
        }
        val w = base.win.w
        val m = w.size
        if (m < 14) return WhatIf.NeedMoreHistory(m, 14)
        val distinct = w.map { it.sleep }.toSet().size
        if (distinct < 3) return WhatIf.NeedMoreVariety(distinct, 3)
        val k = EngineMath.clamp(5.0 - EngineMath.mean(base.win.b.map { it.sleep.toDouble() }), 0.0, 1.0)
        if (k == 0.0) return WhatIf.AlreadyAtTop
        val xs = w.map { it.sleep.toDouble() }
        val ys = w.map { it.restScore }
        val ms = EngineMath.mean(xs)
        val mr = EngineMath.mean(ys)
        val sxx = EngineMath.sum(xs.map { (it - ms) * (it - ms) })
        val slope = EngineMath.sum(xs.indices.map { (xs[it] - ms) * (ys[it] - mr) }) / sxx
        val intercept = mr - slope * ms
        val rv = EngineMath.sum(xs.indices.map {
            val r = ys[it] - intercept - slope * xs[it]
            r * r
        }) / (m - 2)
        val se = max(0.25, sqrt(rv / sxx))
        val shift = 6.25 - slope
        if (shift <= 0) return WhatIf.NoClearPattern(WhatIfSource.YOURS, m, 0)
        val low = max(0.0, shift - EngineMath.Z80 * se)
        val high = shift + EngineMath.Z80 * se
        val mu = base.mu
        val hNow = base.h(mu)
        val heavierAfter = if (hNow == 0.0) base.heavierNow else EngineMath.clamp(base.heavierNow * base.h(mu - shift * k) / hNow, 0.0, 30.0)
        return WhatIf.Ready(
            source = WhatIfSource.YOURS, n1 = m, n0 = 0, shift = shift, shiftLow = low, shiftHigh = high,
            averageNow = mu,
            averageAfter = EngineMath.clamp(mu - shift * k, 0.0, 100.0),
            averageAfterLow = EngineMath.clamp(mu - high * k, 0.0, 100.0),
            averageAfterHigh = EngineMath.clamp(mu - low * k, 0.0, 100.0),
            heavierNow = base.heavierNow, heavierAfter = heavierAfter,
            directShare = 6.25 * k, sleepStep = k,
        )
    }
}
