import Foundation

// The free burnout snapshot and the personal paywall (docs/NURSE-HOOK.md, parts 1 and 2).
// Shiftbloom only. Built from the burnout map (NurseMap.swift) and its
// projections (NurseMapProjection.swift). Estimates, not predictions.

public enum NurseSnapshot {
    /// The snapshot's plan: 5 practice days a week and no work changes.
    public static let plan = NurseMapPlanChoice(daysPerWeek: 5, changes: [])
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
    public static let credentialsBenefit = "Licence and certification reminders"

    /// "Your work load is heavier than 62 of 100 US nurses." or, below 50,
    /// "Your work load is lighter than 70 of 100 US nurses." (docs/SHIFTBLOOM-FIRST-WEEK.md D.15)
    public static func percentileSentence(_ percentile: Double) -> String {
        let pct: Int = NurseMap.whole(percentile)
        if pct < 50 {
            return "Your work load is lighter than \(100 - pct) of 100 US nurses."
        }
        return "Your work load is heavier than \(pct) of 100 US nurses."
    }

    /// The snapshot's projection: 5 practice days a week and no work changes.
    public static func projection(profile: NurseProfile, score: Double,
                                  model: NurseMapModel = .bundled) -> NurseMapProjection {
        NurseMap.project(profile: profile, score: score, plan: plan, model: model)
    }

    /// The paywall's plan: the saved plan if there is one, otherwise the snapshot's.
    public static func paywallPlan(saved: NurseMapPlanChoice?) -> NurseMapPlanChoice {
        saved ?? plan
    }

    /// Today plus 12 weeks.
    public static func endDate(from now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: horizonDays, to: now) ?? now.addingTimeInterval(Double(horizonDays) * 86_400)
    }

    /// "If nothing changes: about 52. Practicing 5 days a week: about 39 by Feb 27."
    public static func projectionLine(_ p: NurseMapProjection, date: String) -> String {
        let s0: Int = NurseMap.whole(p.startScore)
        let plan12: Int = NurseMap.whole(p.scenario(.plan)?.endScore ?? p.startScore)
        return "If nothing changes: about \(s0). Practicing 5 days a week: about \(plan12) by \(date)."
    }

    /// "Level 3 now. With your plan, about Level 2 by Feb 27." or, when the level stays, a sentence that
    /// names the practice days (docs/SHIFTBLOOM-FIRST-WEEK.md D.14):
    /// "Level 3 now. Practicing 5 days a week: about 55 of 100 by Feb 27, down from 62."
    /// A plan with work changes keeps "With your plan, about 55 of 100 by Feb 27, down from 62."
    public static func paywallSummary(_ p: NurseMapProjection, date: String, plan: NurseMapPlanChoice = NurseSnapshot.plan) -> String {
        let start: Int = p.startLevel.rawValue
        let planLine: NurseMapScenario? = p.scenario(.plan)
        let end: Int = planLine?.endLevel.rawValue ?? start
        if end == start {
            let s0: Int = NurseMap.whole(p.startScore)
            let plan12: Int = NurseMap.whole(planLine?.endScore ?? p.startScore)
            if plan12 >= s0 {
                return "Level \(start) now. Add practice days to your plan to see where it could take you."
            }
            return "Level \(start) now. \(practiceLead(plan)) about \(plan12) of 100 by \(date), down from \(s0)."
        }
        return "Level \(start) now. With your plan, about Level \(end) by \(date)."
    }

    /// "Practicing 5 days a week:" ("1 day a week" for one), or "With your plan," when the plan has work changes.
    static func practiceLead(_ plan: NurseMapPlanChoice) -> String {
        guard plan.changes.isEmpty else { return "With your plan," }
        let days: String = plan.daysPerWeek == 1 ? "1 day" : "\(plan.daysPerWeek) days"
        return "Practicing \(days) a week:"
    }

    /// The plan to save when someone subscribes from the snapshot or the personal paywall without a saved
    /// plan: the snapshot's, so the plan does not look worse after paying. Nil when one is saved already.
    public static func planToSave(hasSavedPlan: Bool, hasMapResult: Bool) -> NurseMapPlanChoice? {
        hasSavedPlan || !hasMapResult ? nil : plan
    }

    /// The first three steps of the plan for a level.
    public static func firstSteps(_ level: NurseMapLevel) -> [NurseMapPlanStep] {
        Array(NurseMap.plan(level).prefix(3))
    }
}
