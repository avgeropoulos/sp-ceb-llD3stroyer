import Foundation

// The free burnout snapshot and the personal paywall (docs/NURSE-HOOK.md, parts 1 and 2).
// Shiftbloom only. Built from the burnout map (NurseMap.swift) and its
// projections (NurseMapProjection.swift). Estimates, not predictions.

public enum NurseSnapshot {
    /// The snapshot's plan: the standard plan every screen uses (docs/SHIFTBLOOM-TRUST.md SB-02).
    public static let plan = NurseMapPlanChoice.standard
    /// 12 weeks.
    public static let horizonDays = 84

    public static let introTitle = "See where you stand"
    public static let introBody = "About a minute: a few questions about your work and how you've been feeling. You'll see where your answers sit compared with nurses across the US, and where you could be in 12 weeks. Free, and it stays on your phone."
    public static let title = "Your burnout snapshot"
    public static let projectionTitle = "Where you could be in 12 weeks"
    public static let whatHelpsTitle = "What helps most for you"
    public static let startPlan = "Start my 12-week plan"
    public static let notNow = "Not now"

    public static let paywallTitle = "Your 12-week plan is ready"
    public static let planBenefit = "Your 12-week plan, with guided sessions that get stronger as you need them"
    public static let sleepBenefit = "Shift sleep planner: when to sleep, nap and stop caffeine around every shift"
    /// After the shift sleep planner line (docs/NURSE-TOOLS.md part 4).
    public static let payBenefit = "Hours, overtime and pay estimates from your shifts"
    public static let credentialsBenefit = "License and certification reminders"

    /// "Your work load is heavier than 62 of 100 US nurses." or, below 50,
    /// "Your work load is lighter than 70 of 100 US nurses." (docs/SHIFTBLOOM-FIRST-WEEK.md D.15)
    public static func percentileSentence(_ percentile: Double) -> String {
        let pct: Int = NurseMap.whole(percentile)
        if pct < 50 {
            return "Your work load is lighter than \(100 - pct) of 100 US nurses."
        }
        return "Your work load is heavier than \(pct) of 100 US nurses."
    }

    /// The snapshot's projection: the saved plan, else the standard plan, as on every other screen.
    public static func projection(profile: NurseProfile, score: Double, saved: NurseMapPlanChoice? = nil,
                                  model: NurseMapModel = .bundled) -> NurseMapProjection {
        NurseMap.project(profile: profile, score: score, plan: NurseMap.activePlan(saved: saved), model: model)
    }

    /// The paywall's plan: the saved plan if there is one, otherwise the standard plan.
    public static func paywallPlan(saved: NurseMapPlanChoice?) -> NurseMapPlanChoice {
        NurseMap.activePlan(saved: saved)
    }

    /// Today plus 12 weeks.
    public static func endDate(from now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: horizonDays, to: now) ?? now.addingTimeInterval(Double(horizonDays) * 86_400)
    }

    /// The plan to save when someone subscribes from the snapshot or the personal paywall without a saved
    /// plan: the standard plan they were shown. Nil when one is saved already.
    public static func planToSave(hasSavedPlan: Bool, hasMapResult: Bool) -> NurseMapPlanChoice? {
        hasSavedPlan || !hasMapResult ? nil : .standard
    }

    /// The first three steps of the plan for a level.
    public static func firstSteps(_ level: NurseMapLevel) -> [NurseMapPlanStep] {
        Array(NurseMap.plan(level).prefix(3))
    }
}
