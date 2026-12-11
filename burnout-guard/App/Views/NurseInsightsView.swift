import SwiftUI

// Shiftbloom's Insights (docs/NURSE-NAV.md §5): Trends and Outlook behind one
// switch, which is remembered while the app runs. Each page is the existing screen's
// content without its own big title.

struct NurseInsightsView: View {
    @Environment(NurseNavigation.self) private var navigation

    private var header: NurseSectionHeader {
        NurseSectionHeader(section: .insights, title: "Insights",
                           subtitle: "Patterns from your own check-ins", illustration: nil)
    }

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack {
            NurseTabPage(header: header) {
                MonthRecapCard()
                YourProgressLinkRow()
                MilestonesCard()
                HoursPayCard()
                InsightsPicker(page: $navigation.insightsPage)
                InsightsPageContent(page: navigation.insightsPage)
            }
            .navigationDestination(for: WhatIfKind.self) { WhatIfDetailView(kind: $0) }
            .navigationDestination(for: EvidenceLink.self) { SourceDetailView(entryID: $0.id) }
        }
    }
}

private struct InsightsPicker: View {
    @Binding var page: InsightsPage

    var body: some View {
        Picker("Insights", selection: $page) {
            Text("Trends").tag(InsightsPage.trends)
            Text("Outlook").tag(InsightsPage.outlook)
        }
        .adaptivePickerStyle()
    }
}

private struct InsightsPageContent: View {
    let page: InsightsPage

    var body: some View {
        switch page {
        case .trends: TrendsContent(showsMapRow: true)
        case .outlook: OutlookContent()
        }
    }
}

// MARK: - Your month (docs/NURSE-MONTH.md part 1)

/// The month so far, above the Trends | Outlook switch, on the Insights tint.
private struct MonthRecapCard: View {
    @Environment(AppModel.self) private var model

    private var currentRecap: MonthRecap {
        MonthRecap.make(today: model.today, checkIns: model.checkIns, goodThings: model.goodThings,
                        sessions: model.breathingDays, mapResults: model.nurseMapResults,
                        hardShifts: model.hardShifts.map(\.date))
    }

    /// The dated score lines under the map row (docs/SHIFTBLOOM-TRUST.md SB-02a), or none without that row.
    private func scoreLines(_ recap: MonthRecap) -> [String] {
        guard recap.rows.contains(where: { $0.label == MonthRecap.mapLabel }) else { return [] }
        return NurseMap.scoreLines(model.nurseMapResults)
    }

    var body: some View {
        let recap = currentRecap
        let lines = scoreLines(recap)
        VStack(alignment: .leading, spacing: 12) {
            MonthRecapTitle(monthName: recap.monthName)
            if !recap.isEarly {
                Text(recap.headline)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
            }
            MonthRecapRows(rows: recap.rows)
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if recap.isEarly {
                Text(recap.headline)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tint(.insights), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(([recap.accessibilitySummary] + lines).joined(separator: " "))
    }
}

private struct MonthRecapTitle: View {
    let monthName: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(MonthRecap.title)
                .font(.caption.weight(.semibold))
            Spacer(minLength: 8)
            Text(monthName)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(Theme.ink(.insights))
    }
}

/// Label on the left in secondary text, value on the right in primary text.
private struct MonthRecapRows: View {
    let rows: [MonthRecap.Row]

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 8) {
            ForEach(rows, id: \.label) { row in
                GridRow {
                    Text(row.label)
                        .foregroundStyle(Theme.secondaryText)
                    Text(row.value)
                        .foregroundStyle(Theme.text)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
                }
                .font(.subheadline)
            }
        }
    }
}
