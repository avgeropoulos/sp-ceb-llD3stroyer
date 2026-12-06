import Foundation

// The free burnout snapshot and the personal paywall (docs/NURSE-HOOK.md, parts 1 and 2).
// Nurse Burnout Guard only. Built from the burnout map (NurseMap.swift) and its
// projections (NurseMapProjection.swift). Estimates, not predictions.

public enum NurseSnapshot {
    /// The snapshot's plan: 5 practice days a week and no work changes.
    public static let plan = NurseMapPlanChoice(daysPerWeek: 5, changes: [])
    /// 12 weeks.
    public static let horizonDays = 84

    public static let introTitle = "See where you stand"
    public static let introBody = "Two minutes: a few questions about your work and how you've been feeling. You'll see where your answers sit compared with nurses across the US, and where you could be in 12 weeks. Free, and it stays on your phone."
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

    /// "Your work pattern is heavier than about 62% of US nurses'." or, below 50,
    /// "Your work pattern is lighter than about 70% of US nurses'."
    public static func percentileSentence(_ percentile: Double) -> String {
        let pct: Int = NurseMap.whole(percentile)
        if pct < 50 {
            return "Your work pattern is lighter than about \(100 - pct)% of US nurses'."
        }
        return "Your work pattern is heavier than about \(pct)% of US nurses'."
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

    /// "Level 3 now. With your plan, about Level 2 by Feb 27." or, when the level stays,
    /// "Level 3 now. With your plan, about 55 of 100 by Feb 27, down from 62."
    public static func paywallSummary(_ p: NurseMapProjection, date: String) -> String {
        let start: Int = p.startLevel.rawValue
        let planLine: NurseMapScenario? = p.scenario(.plan)
        let end: Int = planLine?.endLevel.rawValue ?? start
        if end == start {
            let s0: Int = NurseMap.whole(p.startScore)
            let plan12: Int = NurseMap.whole(planLine?.endScore ?? p.startScore)
            if plan12 >= s0 {
                return "Level \(start) now. Add practice days to your plan to see where it could take you."
            }
            return "Level \(start) now. With your plan, about \(plan12) of 100 by \(date), down from \(s0)."
        }
        return "Level \(start) now. With your plan, about Level \(end) by \(date)."
    }

    /// The first three steps of the plan for a level.
    public static func firstSteps(_ level: NurseMapLevel) -> [NurseMapPlanStep] {
        Array(NurseMap.plan(level).prefix(3))
    }
}
