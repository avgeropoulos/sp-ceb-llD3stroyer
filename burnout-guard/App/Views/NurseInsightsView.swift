import SwiftUI

// Nurse Burnout Guard's Insights (docs/NURSE-NAV.md §5): Trends and Outlook behind one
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
        .pickerStyle(.segmented)
    }
}

private struct InsightsPageContent: View {
    let page: InsightsPage

    var body: some View {
        switch page {
        case .trends: TrendsContent()
        case .outlook: OutlookContent()
        }
    }
}
