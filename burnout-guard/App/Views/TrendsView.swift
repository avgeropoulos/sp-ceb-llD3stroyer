import Charts
import SwiftUI

struct TrendsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                TrendsContent()
                    .padding(20)
            }
            .screenBackground()
            .navigationTitle("Trends")
        }
    }
}

/// Trends without its screen: shown in TrendsView and, in the nurse app, in Insights.
struct TrendsContent: View {
    @Environment(AppModel.self) private var model
    @State private var windowDays = 7
    @State private var metric = Metric.strain

    enum Metric: String, CaseIterable, Identifiable {
        case strain = "Strain"
        case sleep = "Sleep"
        case energy = "Energy"
        case mood = "Mood"

        var id: String { rawValue }

        /// Shiftbloom calls the check-in's 0 to 100 score "Day score" (docs/SHIFTBLOOM-FIRST-WEEK.md C.8).
        var title: String { self == .strain && AppInfo.isNurse ? FirstWeek.dayScore : rawValue }

        func value(_ checkIn: CheckIn) -> Double {
            switch self {
            case .strain: return checkIn.strain
            case .sleep: return Double(checkIn.sleep)
            case .energy: return Double(checkIn.energy)
            case .mood: return Double(checkIn.mood)
            }
        }

        var domain: ClosedRange<Double> { self == .strain ? 0...100 : 1...5 }
    }

    private var summary: WindowSummary {
        windowDays == 7 ? model.report.week : model.report.month
    }

    private var entries: [CheckIn] {
        model.checkIns.filter { (0..<windowDays).contains(model.today.days(since: $0.day)) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            WeekReviewCard(review: WeekReview.make(checkIns: model.checkIns,
                                                   breathingDays: model.breathingDays,
                                                   today: model.today))

            Picker("Window", selection: $windowDays) {
                Text("7 days").tag(7)
                Text("30 days").tag(30)
            }
            .pickerStyle(.segmented)

            if entries.isEmpty {
                ContentUnavailableView("No check-ins yet", systemImage: "chart.xyaxis.line",
                                       description: Text("Your trends appear here after your first few mornings."))
                    .padding(.top, 40)
            } else {
                chart
                averages
                noticed
            }
            WellnessDisclaimer()
        }
    }

    private var chart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Measure", selection: $metric) {
                ForEach(Metric.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            Chart(entries) { checkIn in
                LineMark(x: .value("Day", checkIn.day.date(), unit: .day),
                         y: .value(metric.title, metric.value(checkIn)))
                    .interpolationMethod(.monotone)
                PointMark(x: .value("Day", checkIn.day.date(), unit: .day),
                          y: .value(metric.title, metric.value(checkIn)))
            }
            .foregroundStyle(Theme.accent)
            .chartYScale(domain: metric.domain)
            .chartXScale(domain: model.today.adding(days: -(windowDays - 1)).date()...model.today.date())
            .frame(height: 200)

            if metric == .strain {
                Text(AppInfo.isNurse ? FirstWeek.dayScoreExplanation
                     : "Strain is a 0–100 summary of your own five answers (higher means a tougher morning). It is not a clinical measure.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }

    private var averages: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Last \(windowDays) days")
                .font(.headline)
            row("Check-ins", "\(summary.checkIns) of \(windowDays)")
            row("Average sleep", format(summary.averageSleep, suffix: " / 5"))
            row("Average energy", format(summary.averageEnergy, suffix: " / 5"))
            row("Average mood", format(summary.averageMood, suffix: " / 5"))
            row("Days with downtime", "\(summary.downtimeDays) of \(summary.checkIns)")
        }
        .card()
    }

    private var noticed: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What your check-ins show")
                .font(.headline)
            ForEach(Array(model.report.patterns.enumerated()), id: \.offset) { _, pattern in
                Label(describe(pattern), systemImage: "circle.fill")
                    .labelStyle(BulletLabelStyle())
            }
        }
        .card()
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
        .font(.subheadline)
    }

    private func format(_ value: Double?, suffix: String) -> String {
        guard let value else { return "–" }
        return value.formatted(.number.precision(.fractionLength(1))) + suffix
    }

    private func describe(_ pattern: TrendPattern) -> String {
        switch pattern {
        case .poorSleepStreak(let nights): return "\(nights) rough nights of sleep in a row."
        case .lowMoodWeek(let days): return "Mood on the low side for \(days) of the last 7 days."
        case .risingStrain: return "Mornings have been getting tougher across the week."
        case .decliningRecovery(let downtime, let total): return "Real downtime on \(downtime) of your last \(total) check-ins."
        case .strainAboveBaseline: return "This week has been heavier than your past month."
        case .lowEnergyStreak(let days): return "Low energy for \(days) days in a row."
        case .improving: return "Mornings have been getting lighter this week."
        case .nightShiftRun(let nights): return "\(nights) night shifts in a row."
        case .missedBreaks(let missed, let shifts): return "Meal break missed on \(missed) of your last \(shifts) shifts."
        case .longShiftRun(let shifts): return "\(shifts) shifts of 12 hours or more this week."
        case .steady: return "Nothing stands out. Things look steady."
        }
    }
}

private struct BulletLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            configuration.icon
                .font(.system(size: 6))
                .foregroundStyle(Theme.accent)
            configuration.title
                .font(.subheadline)
        }
    }
}
