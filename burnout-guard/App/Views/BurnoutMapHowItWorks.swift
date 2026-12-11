import SwiftUI

/// The equation, data sources, honest limits and the research charts (docs/NURSE-MAP.md §5.4, §6, §7).
struct BurnoutMapHowItWorks: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HowAxesCard()
                EquationCard()
                LevelsCard()
                ProjectionsCard()
                LimitsCard()
                SourcesCard()
                Text("What the research shows")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 8)
                NurseResearchCharts()
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("How this works")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct HowAxesCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Two directions")
                .font(.headline)
            Text("Up: how burned out you feel. Your seven answers make a score from 0 to 100 (each answer counts 0, 25, 50, 75 or 100; the question about energy for family and friends counts the other way round). The score is the average.")
            Text("Across: your work load compared with US nurses, that is, out of 100 US nurses, how many have a lighter work load than yours. Behind it is the estimated chance that a US registered nurse with your work pattern felt burned out a few times a week or more, from a national survey plus published studies.")
        }
        .card()
    }
}

private struct EquationRow: Identifiable {
    let id: String
    let label: String
    let value: String
}

private struct EquationCard: View {
    private var rows: [EquationRow] {
        let s: NurseMapModel.Survey = NurseMapModel.bundled.survey
        let items: [(String, String)] = [
            ("const", "Starting value"),
            ("female", "Female (1), male (0), other (the female share)"),
            ("age10", "(Age - 45) / 10"),
            ("age10_sq", "Same, squared"),
            ("years10", "(Years in nursing - 15) / 10"),
            ("hours_to40_10", "(Hours up to 40, minus 36) / 10"),
            ("hours_over40_10", "Hours over 40, divided by 10"),
            ("hospital", "Works in a hospital"),
            ("inpatient_other", "Works in other inpatient care"),
            ("outpatient", "Works in outpatient care"),
            ("patient_care", "Mostly direct patient care")
        ]
        return items.map { (item: (String, String)) -> EquationRow in
            EquationRow(id: item.0, label: item.1, value: String(format: "%+.3f", s.beta(item.0)))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("The equation")
                .font(.headline)
            Text("Likelihood = 1 / (1 + e^(-LP))")
                .font(.body.monospaced())
            Text("LP adds up each number below times your answer:")
                .font(.subheadline)
            ForEach(rows) { row in
                HStack(alignment: .firstTextBaseline) {
                    Text(row.label)
                        .font(.subheadline)
                    Spacer()
                    Text(row.value)
                        .font(.subheadline.monospaced())
                }
            }
            Text("Then, when you answered them, patients per nurse, shift length and breaks add the pooled log odds ratios from our meta-analysis, measured from a typical nurse, so a typical answer or \"Not sure\" adds nothing.")
                .font(.subheadline)
            Text("Your percentile is where your likelihood falls among the survey nurses' own estimates.")
                .font(.subheadline)
        }
        .card()
    }
}

private struct LevelsCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Levels")
                .font(.headline)
            Text("Scores under 35 are Steady, 35 to 49 Watch, 50 to 74 Strained, and 75 or more Heavy. If your work pattern is higher than 75% of US nurses', a Steady or Watch level moves up one.")
            Text("Studies using this questionnaire call scores of 50 to 74 moderate, 75 to 99 high and 100 severe. The line at 35 is this app's own early-warning line, not a published cut-off.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
        }
        .card()
    }
}

/// "Where you could be": the three lines in plain words, sources and assumptions (§9).
private struct ProjectionsCard: View {
    private var pr: NurseMapModel.Projection { NurseMapModel.bundled.projection }

    private var programLine: String {
        let g: String = String(format: "%.2f", pr.programG)
        let lo: String = String(format: "%.2f", pr.programGLo)
        let hi: String = String(format: "%.2f", pr.programGHi)
        let sd: String = String(format: "%.2f", pr.scoreSD)
        return "With a typical program: today's score plus the average change in trials of nurse burnout programs (mindfulness, yoga, relaxation, support groups) against groups who carried on as usual. That change is g = \(g) (95% range \(lo) to \(hi)) times the spread of scores among nurses, \(sd) points. The band shows the 95% range."
    }

    private var planLine: String {
        let days: Int = Int(pr.referenceDaysPerWeek)
        let factor: String = String(format: "%.2f", pr.oddsToEffectSize)
        return "Your plan: the same program change, scaled by your practice days (\(days) or more a week counts in full), plus the work changes you picked. Each change moves the map's log odds; that move times \(factor) (the square root of 3 divided by pi) times the same spread turns it into score points. On the small map, your dot moves across to your work pattern after the changes."
    }

    private var sources: [String] {
        var list: [String] = []
        if let program = NurseMapModel.bundled.intervention(pr.programSource) {
            list.append("Program change: \(program.citation)")
        }
        list.append("Spread of scores: \(pr.scoreSDCitation) \(pr.scoreSDSource)")
        list.append("Turning odds into points: \(pr.oddsToEffectSizeCitation)")
        return list
    }

    private var assumptions: [String] {
        let weeks: Int = Int(pr.rampWeeks)
        let days: Int = Int(pr.referenceDaysPerWeek)
        return [
            "The change builds evenly over \(weeks) weeks, then holds.",
            "Practice above \(days) days a week adds nothing.",
            "Work changes are links from the survey and studies, not proven causes.",
            "Every value stays between 0 and 100. Burnout Guard itself has not been tested in a trial."
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Projections")
                .font(.headline)
            Text("\"Where you could be\" shows three lines over the next 12 weeks, in score points.")
            Text("If nothing changes: your score stays where it is today.")
                .font(.subheadline)
            Text(programLine)
                .font(.subheadline)
            Text(planLine)
                .font(.subheadline)
            ProjectionBullets(title: "Assumptions", items: assumptions)
            ProjectionBullets(title: "Sources", items: sources)
        }
        .card()
    }
}

private struct ProjectionBullets: View {
    let title: String
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").accessibilityHidden(true)
                    Text(item)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }
}

private struct LimitsCard: View {
    private let limits: [String] = [
        "The work-pattern model separates nurses only modestly (AUC about 0.65, checked by five-fold cross-validation, and well calibrated). How you feel matters more than any work fact, which is why it is the up axis.",
        "The survey asked about 2021, a pandemic year; the national rate was 27% in 2019.",
        "Studies show links, not cause. Effects from other studies are added as if they apply on top of the US survey; that is an assumption.",
        "The map is a reflection tool, not a diagnosis."
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Honest limits")
                .font(.headline)
            ForEach(limits, id: \.self) { limit in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").accessibilityHidden(true)
                    Text(limit)
                }
            }
        }
        .card()
    }
}

private struct SourcesCard: View {
    private var model: NurseMapModel { NurseMapModel.bundled }

    private var surveyLine: String {
        let s: NurseMapModel.Survey = model.survey
        return "\(s.name), \(s.publisher). \(s.respondents.formatted()) nurses answered; \(s.modelled.formatted()) had every answer the model needs."
    }

    private var studyCitations: [String] {
        var seen: Set<String> = []
        var out: [String] = []
        for factor in model.meta {
            for study in factor.studies where !seen.contains(study.citation) {
                seen.insert(study.citation)
                out.append(study.citation)
            }
        }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Data sources")
                .font(.headline)
            Text(surveyLine)
                .font(.subheadline)
            if let url = URL(string: model.survey.url) {
                Link("Open the survey data", destination: url)
                    .font(.subheadline)
            }
            Text("The seven questions: the Copenhagen Burnout Inventory, work-related burnout scale (Kristensen et al., 2005).")
                .font(.subheadline)
            Text("Studies in our meta-analysis (DerSimonian-Laird random effects):")
                .font(.subheadline)
            ForEach(studyCitations, id: \.self) { citation in
                Text(citation)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
            Text("Last checked \(model.checkedOn).")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .card()
    }
}
