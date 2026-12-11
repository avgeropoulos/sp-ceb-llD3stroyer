import SwiftUI

// Nurse app: "Good news" and "Hard truths" from nurse-findings.json, each a big number,
// a plain headline, the detail, an optional small comparison chart and its source.

enum FindingTone: String, CaseIterable, Identifiable {
    case good, hard
    var id: String { rawValue }
    var title: String { self == .good ? "Good news" : "Hard truths" }
    var color: Color { self == .good ? Theme.accent : Theme.warm }
    var symbol: String { self == .good ? "sun.max.fill" : "exclamationmark.triangle.fill" }
    var items: [NurseFinding] { self == .good ? NurseFindings.bundled.good : NurseFindings.bundled.hard }
}

/// Top of "What the research shows": a switch between the two lists.
struct NurseFindingsSection: View {
    @State private var tone: FindingTone = .good

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Findings", selection: $tone) {
                ForEach(FindingTone.allCases) { t in
                    Text(t.title).tag(t)
                }
            }
            .adaptivePickerStyle()
            ForEach(tone.items) { item in
                FindingCard(item: item, tone: tone)
            }
            Text(NurseFindings.bundled.note)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

struct FindingCard: View {
    let item: NurseFinding
    let tone: FindingTone

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(tone.title, systemImage: tone.symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tone.color)
            Text(item.figure)
                .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                .foregroundStyle(tone.color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(item.headline)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(item.detail)
                .font(.body)
                .foregroundStyle(Theme.text)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            if let bars = item.compare, !bars.isEmpty {
                FindingBars(bars: bars, label: item.compareLabel ?? "", color: tone.color)
            }
            if let url = URL(string: item.url) {
                Link(destination: url) {
                    Text(item.source)
                        .font(.footnote)
                        .multilineTextAlignment(.leading)
                }
            }
        }
        .card()
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 3)
                .fill(tone.color)
                .frame(width: 5)
                .padding(.vertical, 18)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Simple horizontal share bars: label, bar, percent.
private struct FindingBars: View {
    let bars: [NurseFinding.Bar]
    let label: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Share who felt burned out often, by \(label.lowercased())")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            ForEach(bars, id: \.self) { bar in
                FindingBarRow(bar: bar, color: color)
            }
        }
        .padding(.top, 4)
    }
}

private struct FindingBarRow: View {
    let bar: NurseFinding.Bar
    let color: Color
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Wide enough for "60 or older women" (gender-age) in two lines at most.
    @ScaledMetric(relativeTo: .footnote) private var labelWidth: CGFloat = 104
    @ScaledMetric(relativeTo: .footnote) private var percentWidth: CGFloat = 40

    var body: some View {
        Group {
            // At accessibility sizes the label goes above its bar, so the bar keeps its width.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    labelText
                    HStack(spacing: 8) {
                        barShape
                        percentText
                    }
                }
            } else {
                HStack(spacing: 8) {
                    labelText
                        .frame(width: labelWidth, alignment: .leading)
                    barShape
                    percentText
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(bar.label): \(percent)")
    }

    private var labelText: some View {
        Text(bar.label)
            .font(.footnote)
            .foregroundStyle(Theme.text)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var barShape: some View {
        GeometryReader { geo in
            Capsule()
                .fill(color.opacity(0.85))
                .frame(width: max(4, geo.size.width * bar.value))
        }
        .frame(height: 12)
    }

    private var percentText: some View {
        Text(percent)
            .font(.footnote.monospacedDigit().weight(.semibold))
            .foregroundStyle(Theme.text)
            .frame(minWidth: percentWidth, alignment: .trailing)
    }

    private var percent: String { "\(Int((bar.value * 100).rounded()))%" }
}

/// The big figure beside its headline; the headline under it at accessibility sizes.
private struct FindingOfTheDayFigure: View {
    let figure: String
    let headline: String
    let color: Color
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                figureText
                headlineText
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                figureText
                headlineText
            }
        }
    }

    private var figureText: some View {
        Text(figure)
            .font(.system(.title, design: .rounded).weight(.heavy))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var headlineText: some View {
        Text(headline)
            .font(.headline)
            .foregroundStyle(Theme.text)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Today: one finding a day, good news and hard truths taking turns.
struct FindingOfTheDayCard: View {
    var date: Date = .now

    var body: some View {
        NavigationLink {
            NurseResearchView()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Label(pick.tone == .good ? "Good news from the research" : "From the research",
                      systemImage: pick.tone.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(pick.tone.color)
                FindingOfTheDayFigure(figure: pick.item.figure, headline: pick.item.headline, color: pick.tone.color)
                Text("See all findings")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private var pick: (tone: FindingTone, item: NurseFinding) {
        let day: Int = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        let tone: FindingTone = day % 2 == 0 ? .good : .hard
        let items: [NurseFinding] = tone.items
        return (tone, items[(day / 2) % items.count])
    }
}
