import Foundation

// The Outlook and What-if engines. The exact rules are in docs/ENGINES.md and the
// Python reference in tools/reference_engines.py. Tests compare this file with the
// reference's output (evidence/golden/engine_cases.json) to within 1e-9.
//
// Everything here describes the user's own check-ins. Nothing is a diagnosis.

enum EngineMath {
    static let phi = 0.9
    static let z80 = 1.2815515655446004
    static let tol = 1e-9

    static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(max(x, lo), hi) }

    static func sum(_ xs: [Double]) -> Double {
        var s = 0.0
        for x in xs { s += x }
        return s
    }

    static func mean(_ xs: [Double]) -> Double { sum(xs) / Double(xs.count) }

    static func variance(_ xs: [Double]) -> Double {
        guard xs.count >= 2 else { return 0 }
        let m = mean(xs)
        return sum(xs.map { ($0 - m) * ($0 - m) }) / Double(xs.count - 1)
    }

    static func sd(_ xs: [Double]) -> Double { variance(xs).squareRoot() }

    static func erf(_ x: Double) -> Double {
        let t = 1.0 / (1.0 + 0.3275911 * abs(x))
        let poly = ((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592
        let y = 1.0 - poly * t * Foundation.exp(-x * x)
        return x >= 0 ? y : -y
    }

    static func normalCDF(_ x: Double) -> Double { 0.5 * (1.0 + erf(x / 2.0.squareRoot())) }

    static func phiSum(_ j: Int) -> Double {
        var p = 1.0
        var s = 0.0
        for _ in 0..<max(j, 0) {
            p *= phi
            s += p
        }
        return s
    }
}

public extension CheckIn {
    /// The score without the downtime item (0 to 85).
    var coreScore: Double {
        let sleepPart: Int = 625 * (5 - sleep)
        return Double(sleepPart + restHundredths) / 100.0
    }

    /// The score without the sleep and downtime items (0 to 60).
    var restScore: Double {
        Double(restHundredths) / 100.0
    }

    /// Energy, mood and body signals in hundredths of a point (exact integers).
    private var restHundredths: Int {
        let energyPart: Int = 500 * (5 - energy)
        let moodPart: Int = 625 * (5 - mood)
        let signalPart: Int = 500 * min(bodySignals.count, 3)
        return energyPart + moodPart + signalPart
    }
}

/// Check-ins on or before `today`, one per day (the latest recorded wins), oldest first.
func prepareCheckIns(_ checkIns: [CheckIn], today: DayKey) -> [CheckIn] {
    var best: [DayKey: CheckIn] = [:]
    for c in checkIns where c.day <= today {
        if let current = best[c.day], c.recordedAt < current.recordedAt { continue }
        best[c.day] = c
    }
    return best.values.sorted { $0.day < $1.day }
}

/// The day windows every engine shares, anchored at the last check-in.
struct EngineWindows {
    let last: DayKey
    let w: [CheckIn]
    let b: [CheckIn]
    let threshold: Double

    init(_ obs: [CheckIn]) {
        let last = obs[obs.count - 1].day
        self.last = last
        w = obs.filter { (0...89).contains(last.days(since: $0.day)) }
        b = obs.filter { (0...29).contains(last.days(since: $0.day)) }
        let v = w.map(\.strain).sorted()
        let m = v.count
        if m < 2 {
            threshold = 40
        } else {
            let r = 0.75 * Double(m - 1)
            let f = Int(r.rounded(.down))
            let c = min(f + 1, m - 1)
            threshold = max(v[f] + (r - Double(f)) * (v[c] - v[f]), 40)
        }
    }
}

// MARK: - Outlook

public enum OutlookModel: Sendable { case dampedTrend, recentAverage }
public enum DayTag: Sendable { case none, possiblyHeavier, likelyHeavier }
public enum WeekLevel: Sendable { case steady, building, heavyStretch }
public enum WeekDirection: Sendable { case rising, flat, easing }

public struct OutlookDay: Equatable, Sendable, Identifiable {
    public let day: DayKey
    public let horizon: Int
    public let expected: Double
    public let low: Double
    public let high: Double
    public let pHeavier: Double
    public let tag: DayTag
    public var id: DayKey { day }
}

public struct OutlookAccuracy: Equatable, Sendable {
    public let evaluated: Int
    public let typicalError: Double
    public let within10: Double
    public let baselineError: Double
}

public struct OutlookForecast: Equatable, Sendable {
    public let model: OutlookModel
    public let alpha: Double
    public let beta: Double
    public let sigma: Double
    public let threshold: Double
    public let origin: DayKey
    public let days: [OutlookDay]
    public let expectedHeavierDays: Double
    public let usualHeavierDays: Double
    public let weekLevel: WeekLevel
    public let recentAverage: Double
    public let direction: WeekDirection
    public let accuracy: OutlookAccuracy?
}

public enum OutlookStatus: Equatable, Sendable {
    case needMoreData(have: Int, need: Int)
    case stale(lastDay: DayKey)
    case needRecentData(have: Int, need: Int)
    case ready(OutlookForecast)
}

public struct Outlook: Equatable, Sendable {
    public let status: OutlookStatus
    /// Check-ins still needed before an outlook can be shown (0 once it can).
    public let remaining: Int
}

public enum OutlookEngine {
    private struct Fit { let alpha, beta, level, trend: Double }
    private struct Point { let day: DayKey; let x: Double }

    public static func outlook(checkIns: [CheckIn], today: DayKey) -> Outlook {
        let obs = prepareCheckIns(checkIns, today: today)
        guard !obs.isEmpty else { return Outlook(status: .needMoreData(have: 0, need: 14), remaining: 14) }
        let win = EngineWindows(obs)
        let last = win.last
        let m = win.w.count
        let recent = obs.filter { (0...13).contains(last.days(since: $0.day)) }.count
        let remaining = max(14 - m, 7 - recent, 0)
        if m < 14 { return Outlook(status: .needMoreData(have: m, need: 14), remaining: remaining) }
        if today.days(since: last) > 3 { return Outlook(status: .stale(lastDay: last), remaining: remaining) }
        if recent < 7 { return Outlook(status: .needRecentData(have: recent, need: 7), remaining: remaining) }

        let series = win.w.map { Point(day: $0.day, x: $0.strain) }
        var candidates: [(Int, Int)] = []
        for k in 7..<m {
            let gap = series[k].day.days(since: series[k - 1].day)
            if gap <= 3 { candidates.append((k, gap)) }
        }
        candidates = Array(candidates.suffix(30))
        var e1: [Double] = []
        var e0: [Double] = []
        for (k, gap) in candidates {
            let prefix = Array(series[0..<k])
            let fit = fitDampedTrend(prefix)
            e1.append(series[k].x - EngineMath.clamp(forecast(fit.level, fit.trend, gap), 0, 100))
            e0.append(series[k].x - recentAverage(prefix))
        }
        let evaluated = candidates.count
        let model: OutlookModel
        let sigma: Double
        var accuracy: OutlookAccuracy?
        if evaluated < 6 {
            model = .recentAverage
            sigma = max(4, EngineMath.sd(win.b.map(\.strain)))
        } else {
            let mae1 = EngineMath.mean(e1.map { abs($0) })
            let mae0 = EngineMath.mean(e0.map { abs($0) })
            model = (evaluated >= 12 && mae1 < 0.90 * mae0 - EngineMath.tol) ? .dampedTrend : .recentAverage
            let errors = model == .dampedTrend ? e1 : e0
            sigma = max(4, EngineMath.mean(errors.map { $0 * $0 }).squareRoot())
            accuracy = OutlookAccuracy(
                evaluated: evaluated,
                typicalError: EngineMath.mean(errors.map { abs($0) }),
                within10: Double(errors.filter { abs($0) <= 10 }.count) / Double(evaluated),
                baselineError: mae0
            )
        }

        let threshold = win.threshold
        let fit = model == .dampedTrend ? fitDampedTrend(series) : nil
        let average = recentAverage(series)
        let alpha = fit?.alpha ?? 0
        let beta = fit?.beta ?? 0
        let first = max(last.adding(days: 1), today)
        let days: [OutlookDay] = (0..<7).map { i in
            let target = first.adding(days: i)
            let h = target.days(since: last)
            let raw: Double
            let sigmaH: Double
            if let fit {
                raw = forecast(fit.level, fit.trend, h)
                var acc = 1.0
                if h > 1 {
                    for j in 1..<h {
                        let g = alpha + beta * EngineMath.phiSum(j)
                        acc += g * g
                    }
                }
                sigmaH = sigma * acc.squareRoot()
            } else {
                raw = average
                sigmaH = sigma * (1.0 + Double(h - 1) * 0.0625).squareRoot()
            }
            let p = 1.0 - EngineMath.normalCDF((threshold - raw) / sigma)
            let tag: DayTag = p >= 0.6 ? .likelyHeavier : (p >= 0.4 ? .possiblyHeavier : .none)
            return OutlookDay(
                day: target, horizon: h,
                expected: EngineMath.clamp(raw, 0, 100),
                low: EngineMath.clamp(raw - EngineMath.z80 * sigmaH, 0, 100),
                high: EngineMath.clamp(raw + EngineMath.z80 * sigmaH, 0, 100),
                pHeavier: p, tag: tag
            )
        }
        let expectedHeavier = EngineMath.sum(days.map(\.pHeavier))
        let usual = 7.0 * Double(win.w.filter { $0.strain >= threshold }.count) / Double(m)
        let excess = expectedHeavier - usual
        let weekLevel: WeekLevel = excess < 1.5 ? .steady : (excess < 3.0 ? .building : .heavyStretch)
        let change = days[days.count - 1].expected - average
        let direction: WeekDirection = change >= 5 ? .rising : (change <= -5 ? .easing : .flat)
        let result = OutlookForecast(
            model: model, alpha: alpha, beta: beta, sigma: sigma, threshold: threshold, origin: last,
            days: days, expectedHeavierDays: expectedHeavier, usualHeavierDays: usual,
            weekLevel: weekLevel, recentAverage: average, direction: direction, accuracy: accuracy
        )
        return Outlook(status: .ready(result), remaining: remaining)
    }

    private static func forecast(_ level: Double, _ trend: Double, _ h: Int) -> Double {
        level + EngineMath.phiSum(h) * trend
    }

    private static func recentAverage(_ series: [Point]) -> Double {
        let lastDay = series[series.count - 1].day
        return EngineMath.mean(series.filter { (0...6).contains(lastDay.days(since: $0.day)) }.map(\.x))
    }

    private static func fitDampedTrend(_ series: [Point]) -> Fit {
        var best: Fit?
        var bestSse = 0.0
        for alpha in [0.2, 0.35, 0.5, 0.7] {
            for beta in [0.0, 0.05, 0.1] {
                let (level, trend, sse) = fitState(series, alpha, beta)
                if best == nil || sse < bestSse - EngineMath.tol {
                    best = Fit(alpha: alpha, beta: beta, level: level, trend: trend)
                    bestSse = sse
                }
            }
        }
        return best!
    }

    private static func fitState(_ series: [Point], _ alpha: Double, _ beta: Double) -> (Double, Double, Double) {
        let burn = min(5, series.count)
        var level = EngineMath.mean(series.prefix(burn).map(\.x))
        var trend = 0.0
        var sse = 0.0
        var seen = 0
        var values: [DayKey: Double] = [:]
        for p in series { values[p.day] = p.x }
        var c = series[0].day
        let lastDay = series[series.count - 1].day
        while c <= lastDay {
            let pred = level + EngineMath.phi * trend
            if let v = values[c] {
                let e = v - pred
                seen += 1
                if seen > burn { sse += e * e }
                level = pred + alpha * e
                trend = EngineMath.phi * trend + beta * e
            } else {
                level = pred
                trend = EngineMath.phi * trend
            }
            c = c.adding(days: 1)
        }
        return (level, trend, sse)
    }
}

// MARK: - What if

public enum WhatIfKind: String, CaseIterable, Sendable { case lunch, downtime, sleep, breathing }
public enum WhatIfSource: Sendable { case research, researchPlusYours, yours }

public struct WhatIfEstimate: Equatable, Sendable {
    public let source: WhatIfSource
    public let n1: Int
    public let n0: Int
    public let shift: Double
    public let shiftLow: Double
    public let shiftHigh: Double
    public let averageNow: Double
    public let averageAfter: Double
    public let averageAfterLow: Double
    public let averageAfterHigh: Double
    public let heavierNow: Double
    public let heavierAfter: Double
    /// Habit and downtime scenarios only.
    public let currentDays: Int?
    public let targetDays: Int?
    public let defaultCurrentDays: Int?
    /// Downtime and sleep: the part that comes straight from how the score is built.
    public let directShare: Double?
    /// Sleep: how many points better on the 1 to 5 scale (up to 1).
    public let sleepStep: Double?
}

public enum WhatIf: Equatable, Sendable {
    case needMoreData(have: Int, need: Int)
    case stale(lastDay: DayKey)
    case needMoreOfEach(haveWith: Int, haveWithout: Int, need: Int)
    case needMoreHistory(have: Int, need: Int)
    case needMoreVariety(have: Int, need: Int)
    case alreadyEveryDay
    case alreadyAtTop
    case noClearPattern(source: WhatIfSource, n1: Int, n0: Int)
    case ready(WhatIfEstimate)
}

public enum WhatIfEngine {
    /// Research starting points; generated from evidence/evidence.json.
    public static var lunchEffect: Double { EvidenceLibrary.entry("microbreaks-fatigue")!.effect! }
    public static var breathingEffect: Double { EvidenceLibrary.entry("breathwork-stress")!.effect! }

    private struct Base {
        let win: EngineWindows
        let mu: Double
        let s: Double
        let heavierNow: Double
        func h(_ y: Double) -> Double { 1.0 - EngineMath.normalCDF((win.threshold - y) / s) }
    }

    private static func baseline(_ checkIns: [CheckIn], _ today: DayKey) -> Result<Base, WhatIfBlocked> {
        let obs = prepareCheckIns(checkIns, today: today)
        guard !obs.isEmpty else { return .failure(WhatIfBlocked(.needMoreData(have: 0, need: 10))) }
        let win = EngineWindows(obs)
        let nB = win.b.count
        if nB < 10 { return .failure(WhatIfBlocked(.needMoreData(have: nB, need: 10))) }
        if today.days(since: win.last) > 3 { return .failure(WhatIfBlocked(.stale(lastDay: win.last))) }
        let xs = win.b.map(\.strain)
        return .success(Base(
            win: win,
            mu: EngineMath.mean(xs),
            s: max(6, EngineMath.sd(xs)),
            heavierNow: 30.0 * Double(xs.filter { $0 >= win.threshold }.count) / Double(nB)
        ))
    }

    private struct WhatIfBlocked: Error { let status: WhatIf; init(_ s: WhatIf) { status = s } }

    private static func defaultDays(_ flags: [Bool], fallback: Int) -> Int {
        let n = flags.count
        let k = flags.filter { $0 }.count
        return n >= 7 ? (14 * k + n) / (2 * n) : fallback
    }

    private static func project(_ base: Base, source: WhatIfSource, n1: Int, n0: Int,
                                shift: Double, low: Double, high: Double,
                                current: Int, requestedTarget: Int, defaultCurrent: Int,
                                directShare: Bool) -> WhatIfEstimate {
        let target = max(requestedTarget, current)
        let c = Double(current) / 7.0
        let g = Double(target) / 7.0
        func after(_ q: Double) -> Double { EngineMath.clamp(base.mu - q * (g - c), 0, 100) }
        let muWithout = base.mu + c * shift
        let muWith = muWithout - shift
        let before = c * base.h(muWith) + (1.0 - c) * base.h(muWithout)
        let afterH = g * base.h(muWith) + (1.0 - g) * base.h(muWithout)
        let heavierAfter = before == 0 ? base.heavierNow : EngineMath.clamp(base.heavierNow * afterH / before, 0, 30)
        return WhatIfEstimate(
            source: source, n1: n1, n0: n0, shift: shift, shiftLow: low, shiftHigh: high,
            averageNow: base.mu, averageAfter: after(shift),
            averageAfterLow: after(high), averageAfterHigh: after(low),
            heavierNow: base.heavierNow, heavierAfter: heavierAfter,
            currentDays: current, targetDays: target, defaultCurrentDays: defaultCurrent,
            directShare: directShare ? 15.0 * (g - c) : nil, sleepStep: nil
        )
    }

    /// Lunch break or breathing. Days are per week (0 to 7); nil for the defaults.
    public static func habit(_ kind: WhatIfKind, checkIns: [CheckIn], today: DayKey,
                             breathingDays: [DayKey] = [], currentDays: Int? = nil, targetDays: Int? = nil) -> WhatIf {
        precondition(kind == .lunch || kind == .breathing)
        let base: Base
        switch baseline(checkIns, today) {
        case .failure(let blocked): return blocked.status
        case .success(let b): base = b
        }
        let win = base.win
        let d = kind == .lunch ? lunchEffect : breathingEffect
        let priorMean = 0.5 * d * base.s
        let priorSd = priorMean / EngineMath.z80

        var pairs: [(CheckIn, Bool)] = []
        let fallback: Int
        if kind == .lunch {
            for c in win.w { if let done = c.tookLunchBreak { pairs.append((c, done)) } }
            fallback = 2
        } else {
            let log = Set(breathingDays.filter { $0 <= today })
            if let first = log.min(), first <= win.last {
                for c in win.w {
                    let prev = c.day.adding(days: -1)
                    if prev >= first { pairs.append((c, log.contains(prev))) }
                }
            }
            fallback = 0
        }
        let recentFlags = pairs.filter { (0...13).contains(win.last.days(since: $0.0.day)) }.map(\.1)
        let defaultCurrent = defaultDays(recentFlags, fallback: fallback)
        let current = min(max(currentDays ?? defaultCurrent, 0), 7)
        if current == 7 { return .alreadyEveryDay }
        let target = min(max(targetDays ?? min(7, current + 2), 0), 7)

        let g1 = pairs.filter { $0.1 }.map { $0.0.strain }
        let g0 = pairs.filter { !$0.1 }.map { $0.0.strain }
        let shift: Double
        let shiftSd: Double
        let source: WhatIfSource
        if g1.count >= 5 && g0.count >= 5 {
            let observed = EngineMath.mean(g0) - EngineMath.mean(g1)
            let se = max(1, (EngineMath.variance(g1) / Double(g1.count) + EngineMath.variance(g0) / Double(g0.count)).squareRoot())
            let w0 = 1.0 / (priorSd * priorSd)
            let w1 = min(1.0 / (se * se), w0)
            shift = (w0 * priorMean + w1 * observed) / (w0 + w1)
            shiftSd = (1.0 / (w0 + w1)).squareRoot()
            source = .researchPlusYours
        } else {
            shift = priorMean
            shiftSd = priorSd
            source = .research
        }
        if shift <= 0 { return .noClearPattern(source: source, n1: g1.count, n0: g0.count) }
        let low = max(0, shift - EngineMath.z80 * shiftSd)
        let high = shift + EngineMath.z80 * shiftSd
        return .ready(project(base, source: source, n1: g1.count, n0: g0.count, shift: shift, low: low, high: high,
                              current: current, requestedTarget: target, defaultCurrent: defaultCurrent, directShare: false))
    }

    public static func downtime(checkIns: [CheckIn], today: DayKey, currentDays: Int? = nil, targetDays: Int? = nil) -> WhatIf {
        let base: Base
        switch baseline(checkIns, today) {
        case .failure(let blocked): return blocked.status
        case .success(let b): base = b
        }
        let win = base.win
        let g1 = win.w.filter(\.hadDowntime).map(\.coreScore)
        let g0 = win.w.filter { !$0.hadDowntime }.map(\.coreScore)
        if g1.count < 5 || g0.count < 5 { return .needMoreOfEach(haveWith: g1.count, haveWithout: g0.count, need: 5) }
        let flags = win.b.filter { (0...13).contains(win.last.days(since: $0.day)) }.map(\.hadDowntime)
        let defaultCurrent = defaultDays(flags, fallback: 2)
        let current = min(max(currentDays ?? defaultCurrent, 0), 7)
        if current == 7 { return .alreadyEveryDay }
        let target = min(max(targetDays ?? min(7, current + 2), 0), 7)
        let feel = EngineMath.mean(g0) - EngineMath.mean(g1)
        let se = max(1, (EngineMath.variance(g1) / Double(g1.count) + EngineMath.variance(g0) / Double(g0.count)).squareRoot())
        let shift = 15.0 + feel
        if shift <= 0 { return .noClearPattern(source: .yours, n1: g1.count, n0: g0.count) }
        let low = max(0, shift - EngineMath.z80 * se)
        let high = shift + EngineMath.z80 * se
        return .ready(project(base, source: .yours, n1: g1.count, n0: g0.count, shift: shift, low: low, high: high,
                              current: current, requestedTarget: target, defaultCurrent: defaultCurrent, directShare: true))
    }

    public static func sleep(checkIns: [CheckIn], today: DayKey) -> WhatIf {
        let base: Base
        switch baseline(checkIns, today) {
        case .failure(let blocked): return blocked.status
        case .success(let b): base = b
        }
        let w = base.win.w
        let m = w.count
        if m < 14 { return .needMoreHistory(have: m, need: 14) }
        let distinct = Set(w.map(\.sleep)).count
        if distinct < 3 { return .needMoreVariety(have: distinct, need: 3) }
        let k = EngineMath.clamp(5.0 - EngineMath.mean(base.win.b.map { Double($0.sleep) }), 0, 1)
        if k == 0 { return .alreadyAtTop }
        let xs = w.map { Double($0.sleep) }
        let ys = w.map(\.restScore)
        let ms = EngineMath.mean(xs)
        let mr = EngineMath.mean(ys)
        let sxx = EngineMath.sum(xs.map { ($0 - ms) * ($0 - ms) })
        let slope = EngineMath.sum(xs.indices.map { (xs[$0] - ms) * (ys[$0] - mr) }) / sxx
        let intercept = mr - slope * ms
        let rv = EngineMath.sum(xs.indices.map { i -> Double in
            let r = ys[i] - intercept - slope * xs[i]
            return r * r
        }) / Double(m - 2)
        let se = max(0.25, (rv / sxx).squareRoot())
        let shift = 6.25 - slope
        if shift <= 0 { return .noClearPattern(source: .yours, n1: m, n0: 0) }
        let low = max(0, shift - EngineMath.z80 * se)
        let high = shift + EngineMath.z80 * se
        let mu = base.mu
        let hNow = base.h(mu)
        let heavierAfter = hNow == 0 ? base.heavierNow : EngineMath.clamp(base.heavierNow * base.h(mu - shift * k) / hNow, 0, 30)
        return .ready(WhatIfEstimate(
            source: .yours, n1: m, n0: 0, shift: shift, shiftLow: low, shiftHigh: high,
            averageNow: mu,
            averageAfter: EngineMath.clamp(mu - shift * k, 0, 100),
            averageAfterLow: EngineMath.clamp(mu - high * k, 0, 100),
            averageAfterHigh: EngineMath.clamp(mu - low * k, 0, 100),
            heavierNow: base.heavierNow, heavierAfter: heavierAfter,
            currentDays: nil, targetDays: nil, defaultCurrentDays: nil,
            directShare: 6.25 * k, sleepStep: k
        ))
    }
}
