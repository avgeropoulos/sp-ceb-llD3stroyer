import SwiftUI

// Nurse Burnout Guard's Learn (docs/NURSE-NAV.md §5): Good news and Hard truths tiles,
// a Research charts tile, then the Library's content unchanged. The page is a List, like
// the Library, so the header band is inset with every corner rounded.

struct NurseLearnView: View {
    @State private var openTone: FindingTone?
    @State private var showingCharts = false
    /// A credential opened from "My licence and certifications" (docs/NURSE-TOOLS.md part 2).
    @State private var credential: CredentialRoute?

    var body: some View {
        NavigationStack {
            List {
                LearnTopSection(openTone: $openTone, showingCharts: $showingCharts, credential: $credential)
                LibrarySections()
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .toolbar(.hidden, for: .navigationBar)
            .libraryDestinations()
            .navigationDestination(item: $openTone) { tone in
                FindingsToneView(tone: tone)
            }
            .navigationDestination(isPresented: $showingCharts) {
                NurseResearchView()
            }
            .navigationDestination(item: $credential) { route in
                CredentialDetailView(id: route.id)
            }
        }
    }
}

private struct LearnTopSection: View {
    @Binding var openTone: FindingTone?
    @Binding var showingCharts: Bool
    @Binding var credential: CredentialRoute?

    var body: some View {
        Section {
            NurseSectionHeader(section: .learn, title: "Learn", subtitle: "What the research shows",
                               illustration: .team, inList: true)
                .learnRow()
            CredentialsCard(open: $credential)
                .learnRow()
            FindingTiles(openTone: $openTone)
                .learnRow()
            Button { showingCharts = true } label: {
                LearnTileLabel(title: "Research charts", line: nil, symbol: "chart.bar.xaxis", section: .learn)
            }
            .buttonStyle(.plain)
            .learnRow()
        }
    }
}

private struct LearnRow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

private extension View {
    func learnRow() -> some View {
        modifier(LearnRow())
    }
}

/// "Good news" and "Hard truths" side by side (stacked at accessibility sizes).
private struct FindingTiles: View {
    @Binding var openTone: FindingTone?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 12) {
                FindingToneTile(tone: .good, openTone: $openTone)
                FindingToneTile(tone: .hard, openTone: $openTone)
            }
        } else {
            HStack(spacing: 12) {
                FindingToneTile(tone: .good, openTone: $openTone)
                FindingToneTile(tone: .hard, openTone: $openTone)
            }
        }
    }
}

private struct FindingToneTile: View {
    let tone: FindingTone
    @Binding var openTone: FindingTone?

    private var section: NurseSection { tone == .good ? .insights : .today }

    var body: some View {
        Button { openTone = tone } label: {
            LearnTileLabel(title: tone.title, line: "\(tone.items.count) findings",
                           symbol: tone.symbol, section: section)
        }
        .buttonStyle(.plain)
    }
}

/// Icon, title and one line in the section's ink, on its tint.
private struct LearnTileLabel: View {
    let title: String
    let line: String?
    let symbol: String
    let section: NurseSection

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol)
                .font(.title2)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
            if let line {
                Text(line)
                    .font(.subheadline)
            }
        }
        .foregroundStyle(Theme.ink(section))
        .multilineTextAlignment(.leading)
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(Theme.tint(section), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// One half of the findings: every Good news or every Hard truths card.
struct FindingsToneView: View {
    let tone: FindingTone

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(tone.items) { item in
                    FindingCard(item: item, tone: tone)
                }
                Text(NurseFindings.bundled.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(tone.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
