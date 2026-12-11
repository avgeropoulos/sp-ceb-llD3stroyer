import Charts
import SwiftUI

/// Whole numbers for display, halves away from zero (same as Android).
func whole(_ value: Double) -> Int { Int(value.rounded()) }

struct OutlookView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                OutlookContent()
                    .padding(20)
            }
            .screenBackground()
            .navigationTitle("Outlook")
            .navigationDestination(for: WhatIfKind.self) { WhatIfDetailView(kind: $0) }
            .navigationDestination(for: EvidenceLink.self) { SourceDetailView(entryID: $0.id) }
        }
    }
}

/// Outlook without its screen: shown in OutlookView and, in the nurse app, in Insights.
/// The screen around it handles WhatIfKind and EvidenceLink navigation.
struct OutlookContent: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let headsUp = model.outlookHeadsUp {
                OutlookHeadsUpRow(text: headsUp)
            }
            Text("Your week ahead")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            WeekAheadSection(outlook: model.outlook)

            Text("What if")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 8)
            Text(AppInfo.isNurse ? FirstWeek.whatIfLine
                 : "Estimates of how one small change might shift your strain, from research and your own check-ins.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            ForEach(WhatIfKind.allCases, id: \.self) { kind in
                NavigationLink(value: kind) {
                    HStack {
                        Image(systemName: kind.symbol)
                            .foregroundStyle(Theme.accent)
                            .iconColumn()
                            .accessibilityHidden(true)
                        Text(kind.title)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .card()
                }
                .buttonStyle(.plain)
            }

            NavigationLink {
                CareersView()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Careers and burnout: what studies found")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("Published findings on cutting hours, leaving and retiring early.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityHidden(true)
                }
                .card()
            }
            .buttonStyle(.plain)
            .padding(.top, 8)

            WellnessDisclaimer()
        }
    }
}

/// Shiftbloom: one line when My shifts has a run of nights or a quick return in the next 7 days
/// (docs/SHIFTBLOOM-FIRST-WEEK.md E.18).
private struct OutlookHeadsUpRow: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(Theme.warm)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct WeekAheadSection: View {
    let outlook: Outlook

    var body: some View {
        switch outlook.status {
        case .needMoreData(let have, let need):
            VStack(alignment: .leading, spacing: 10) {
                Text("Your outlook is on its way")
                    .font(.headline)
                ProgressView(value: Double(min(have, need)), total: Double(need))
                Text("It appears once there are 14 check-ins from the last 90 days, so it is based on enough of your own mornings. \(outlook.remaining) to go.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
            .card()
        case .needRecentData(let have, let need):
            Text("Check in on \(need - have) more mornings to bring your outlook up to date.")
                .card()
        case .stale:
            Text("Check in today to bring your outlook up to date.")
                .card()
        case .ready(let forecast):
            ReadyOutlook(forecast: forecast)
        }
    }
}

private struct ReadyOutlook: View {
    let forecast: OutlookForecast

    private var headline: String {
        switch forecast.weekLevel {
        case .steady: return "A steady week ahead"
        case .building: return AppInfo.isNurse ? FirstWeek.outlookBuilding : "Strain may be building"
        case .heavyStretch: return "A heavier stretch may be ahead"
        }
    }

    private var direction: String {
        switch forecast.direction {
        case .rising: return "Trending up from your recent average."
        case .flat: return "Close to your recent average."
        case .easing: return "Trending down from your recent average."
        }
    }

    private var heavierLine: String {
        let n = whole(forecast.expectedHeavierDays)
        let u = whole(forecast.usualHeavierDays)
        let first: String
        switch n {
        case 0: first = "None of the next 7 days look heavier than usual."
        case 1: first = "About 1 of the next 7 days may be heavier than usual."
        default: first = "About \(n) of the next 7 days may be heavier than usual."
        }
        return first + " A typical week for you has about \(u)."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(headline)
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(direction)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }

            Chart {
                ForEach(forecast.days) { d in
                    AreaMark(x: .value("Day", d.day.date(), unit: .day),
                             yStart: .value("Low", d.low), yEnd: .value("High", d.high))
                        .foregroundStyle(Theme.accent.opacity(0.18))
                        .interpolationMethod(.monotone)
                }
                ForEach(forecast.days) { d in
                    LineMark(x: .value("Day", d.day.date(), unit: .day), y: .value("Expected", d.expected))
                        .foregroundStyle(Theme.accent)
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("Day", d.day.date(), unit: .day), y: .value("Expected", d.expected))
                        .foregroundStyle(d.tag == .none ? Theme.accent : Theme.warm)
                }
                RuleMark(y: .value("Heavier than usual", forecast.threshold))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Theme.warm)
                    .annotation(position: .top, alignment: .leading) {
                        Text("Heavier than usual")
                            .font(.caption2)
                            .foregroundStyle(Theme.secondaryText)
                    }
            }
            .chartYScale(domain: 0...100)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .frame(height: 200)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(forecast.days.map { d in
                d.spoken(weekday: d.day.date().formatted(.dateTime.weekday(.wide)))
            }.joined(separator: " "))

            VStack(spacing: 8) {
                ForEach(forecast.days) { d in
                    OutlookDayRow(day: d)
                }
            }

            Text(heavierLine)
                .font(.subheadline)

            if let acc = forecast.accuracy {
                Text("Tested on your last \(acc.evaluated) check-ins, this outlook was typically off by about \(whole(acc.typicalError)) points, and within 10 points \(whole(acc.within10 * 100))% of the time.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            } else {
                Text("There isn't enough history yet to test how accurate this is for you.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }

            Text("The outlook extends the trend in your own check-ins. It is a general wellness estimate, not a diagnosis or a prediction of any medical condition.")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            NavigationLink("How this works") { HowOutlookWorksView() }
                .font(.subheadline)
        }
        .card()
    }
}

/// One day of the outlook: the date, about how heavy, the range and a heavier tag.
/// In a row at standard sizes; stacked at accessibility sizes so nothing is squeezed.
private struct OutlookDayRow: View {
    let day: OutlookDay
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) {
                    dateText
                    HStack(spacing: 8) { valueTexts }
                    tagText
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack {
                    dateText
                        .frame(minWidth: 90, alignment: .leading)
                    valueTexts
                    Spacer()
                    tagText
                }
            }
        }
        .font(.subheadline)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.spoken(weekday: day.day.date().formatted(.dateTime.weekday(.wide))))
    }

    private var dateText: some View {
        Text(day.day.date().formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
    }

    @ViewBuilder
    private var valueTexts: some View {
        Text("about \(whole(day.expected))")
        Text("\(whole(min(day.low, day.high))) to \(whole(max(day.low, day.high)))")
            .foregroundStyle(Theme.secondaryText)
    }

    /// "Probably heavier" in Shiftbloom (no "likely" about the user's own numbers, SB-02b).
    @ViewBuilder
    private var tagText: some View {
        if let tag = OwnNumbersCopy.outlookTag(day.tag, nurse: AppInfo.isNurse) {
            Text(tag)
                .font(day.tag == .likelyHeavier ? Font.caption.weight(.semibold) : Font.caption)
                .foregroundStyle(Theme.warm)
        }
    }
}

struct HowOutlookWorksView: View {
    private let paragraphs: [(String, String)] = [
        ("What goes in", AppInfo.isNurse ? FirstWeek.outlookInput
            : "Only your own daily strain scores, the 0 to 100 summary of your morning answers."),
        ("How it projects", "It compares two simple methods on your own history, a gently fading trend and your average for the last week, and uses whichever has predicted your past days better."),
        ("How accuracy is measured", "It hides each recent day, predicts it from the days before, and compares. That is the accuracy figure you see."),
        ("What the range means", "About 8 in 10 days should land inside it. 'Heavier than usual' means your own top quarter of days, and never below 40."),
        ("What it can't know", "A schedule change, a bad night on call, or anything else that hasn't happened yet. It is a wellness estimate, not a forecast of your health."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(paragraphs, id: \.0) { title, text in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title).font(.headline)
                        Text(text)
                    }
                }
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("How this works")
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension WhatIfKind {
    var title: String {
        switch self {
        case .lunch: return AppInfo.isNurse ? "Take a real meal break" : "Take a real lunch break"
        case .downtime: return "Get real downtime more evenings"
        case .sleep: return "Sleep a little better"
        case .breathing: return "A minute of slow breathing"
        }
    }

    var symbol: String {
        switch self {
        case .lunch: return "fork.knife"
        case .downtime: return "leaf"
        case .sleep: return "moon"
        case .breathing: return "wind"
        }
    }

    var evidenceTag: String { "whatif:\(rawValue)" }
}
