import Charts
import SwiftUI

// "What the research shows": six charts from nurse-map-model.json (docs/NURSE-MAP.md §6),
// written plainly (§11). Shown on How this works and in the Library (nurse app). Each has
// its finding as the title, a bold "What this means for you:" line, plain axis titles, its
// source, an accessibility summary, and the technical detail in a collapsed "See the numbers".
// Chart data is precomputed into small structs so the chart builders stay simple.

/// The Library page.
struct NurseResearchView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("From a national survey of US registered nurses and our own pooled analysis of published studies. These show links, not cause.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                NurseFindingsSection()
                Text("The charts")
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 8)
                NurseResearchCharts()
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("What the research shows")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct NurseResearchCharts: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PrevalenceChartCard()
            AgeAndYearsChartCard()
            HoursChartCard()
            StaffingCurveCard()
            RaisesBurnoutCard()
            SettingChartCard()
        }
    }
}

// MARK: - Plain-language pieces shared by every nurse chart

/// The bold "What this means for you:" line and its sentence.
struct MeaningLine: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("What this means for you:")
                .font(.subheadline.weight(.bold))
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.text)
        .accessibilityElement(children: .combine)
    }
}

/// Technical detail, collapsed under a chart.
struct SeeTheNumbers<Content: View>: View {
    @ViewBuilder var content: Content
    @State private var isOpen = false

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        } label: {
            Text("See the numbers")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
        }
        .tint(Theme.accent)
    }
}

private enum ResearchText {
    static var surveySource: String {
        let s: NurseMapModel.Survey = NurseMapModel.bundled.survey
        return "Source: HRSA, \(s.name) (\(s.respondents.formatted()) nurses)."
    }

    static func percent(_ share: Double) -> Int { NurseMap.whole(share * 100) }

    /// "Felt burned out often" means a few times a week or more in the survey.
    static let oftenNote = "\"Burned out often\" means a few times a week or more, as the survey asked it."
}

struct ShareBar: Identifiable {
    let id: String
    let label: String
    let percent: Double
    /// Nurses who answered in this group.
    var n: Int = 0
}

private extension ShareBar {
    static func from(_ groups: [NurseMapModel.Group]) -> [ShareBar] {
        groups.map { ShareBar(id: $0.label, label: $0.label, percent: $0.high * 100, n: $0.n) }
    }

    static func summary(_ bars: [ShareBar]) -> String {
        bars.map { "\($0.label): \(NurseMap.whole($0.percent)) out of 100" }.joined(separator: ", ")
    }

    var numbersLine: String {
        "\(label): \(String(format: "%.1f", percent))% of \(n.formatted()) nurses"
    }
}

/// A card with the finding as title, the meaning line, the chart, a takeaway, the source and the numbers.
private struct ResearchCard<Inner: View, Numbers: View>: View {
    let title: String
    let meaning: String
    let takeaway: String
    let source: String
    @ViewBuilder var chart: Inner
    @ViewBuilder var numbers: Numbers

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.text)
            MeaningLine(text: meaning)
            chart
            Text(takeaway)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
            Text(source)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            SeeTheNumbers {
                numbers
            }
        }
        .card()
    }
}

/// The numbers behind a bar chart: percent and group size.
private struct ShareNumbers: View {
    let bars: [ShareBar]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(bars) { bar in
                Text(bar.numbersLine)
            }
            Text(ResearchText.oftenNote)
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

/// Horizontal bars: nurses out of 100 who felt burned out a few times a week or more.
private struct ShareBarChart: View {
    let title: String
    let bars: [ShareBar]

    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 30

    private var height: CGFloat { rowHeight * CGFloat(bars.count) + 36 }

    var body: some View {
        Chart(bars) { bar in
            BarMark(x: .value("Nurses out of 100", bar.percent), y: .value("Group", bar.label))
                .foregroundStyle(Theme.accent)
                .annotation(position: .trailing) {
                    Text("\(NurseMap.whole(bar.percent))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.text)
                }
        }
        .chartXScale(domain: 0...100)
        .chartXAxisLabel("Nurses out of 100 who felt burned out often")
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(ShareBar.summary(bars))
    }
}

// MARK: - 1. 2019 to 2021

private struct PrevalenceChartCard: View {
    private var rows: [NurseMapModel.Prevalence] { NurseMapModel.bundled.survey.prevalence }

    private var bars: [ShareBar] {
        rows.map { ShareBar(id: String($0.year), label: String($0.year), percent: $0.high * 100, n: $0.n) }
    }

    private var takeaway: String {
        guard let first = rows.first, let last = rows.last else { return "" }
        return "Nurses burned out often went from \(ResearchText.percent(first.high)) out of 100 in \(first.year) to \(ResearchText.percent(last.high)) out of 100 in \(last.year)."
    }

    private var meaning: String {
        guard let last = rows.last else { return "" }
        return "If you feel burned out, you are far from alone: about \(ResearchText.percent(last.high)) out of 100 US nurses said the same in \(last.year)."
    }

    var body: some View {
        ResearchCard(title: "Burnout among US nurses jumped in 2020", meaning: meaning, takeaway: takeaway,
                     source: ResearchText.surveySource) {
            ShareBarChart(title: "Burnout among US nurses by year", bars: bars)
        } numbers: {
            ShareNumbers(bars: bars)
        }
    }
}

// MARK: - 2. Age and years in nursing

private struct AgeAndYearsChartCard: View {
    private var ageBars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.byAgeGroup) }
    private var yearBars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.byYearsInNursing) }

    private var takeaway: String {
        guard let young = yearBars.first, let long = yearBars.last else { return "" }
        return "\(NurseMap.whole(young.percent)) out of 100 nurses in their first 5 years felt burned out often, compared with \(NurseMap.whole(long.percent)) out of 100 with 31 years or more."
    }

    private let meaning = "If you are newer to nursing, feeling this more is common, not a sign you chose wrong. Extra support in the early years is worth asking for."

    var body: some View {
        ResearchCard(title: "Younger and newer nurses report more burnout", meaning: meaning, takeaway: takeaway,
                     source: ResearchText.surveySource) {
            VStack(alignment: .leading, spacing: 8) {
                Text("By age")
                    .font(.subheadline.weight(.semibold))
                ShareBarChart(title: "Burnout by age group", bars: ageBars)
                Text("By years in nursing")
                    .font(.subheadline.weight(.semibold))
                ShareBarChart(title: "Burnout by years in nursing", bars: yearBars)
            }
        } numbers: {
            ShareNumbers(bars: ageBars + yearBars)
        }
    }
}

// MARK: - 3. Weekly hours

private struct HoursChartCard: View {
    private var bars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.byWeeklyHours) }

    private var takeaway: String {
        guard let short = bars.first, let long = bars.last else { return "" }
        return "\(NurseMap.whole(long.percent)) out of 100 nurses working 60 hours or more a week felt burned out often, compared with \(NurseMap.whole(short.percent)) out of 100 working under 20."
    }

    private let meaning = "Long weeks add up. Keeping your week near 40 hours, when you can, is one of the changes linked with less burnout."

    var body: some View {
        ResearchCard(title: "Long weeks go with more burnout", meaning: meaning, takeaway: takeaway,
                     source: ResearchText.surveySource) {
            ShareBarChart(title: "Burnout by weekly hours", bars: bars)
        } numbers: {
            ShareNumbers(bars: bars)
        }
    }
}

// MARK: - 4. Patients per nurse

private struct StaffingCurveCard: View {
    private var points: [NurseMapHundredPoint] { NurseMapModel.bundled.staffingCurvePerHundred() }
    private var factor: NurseMapModel.MetaFactor? { NurseMapModel.bundled.metaFactor("staffing") }

    private var takeaway: String {
        guard let first = points.first, let last = points.last else { return "" }
        return "With \(first.patients) patients per nurse, about \(NurseMap.whole(first.nurses)) out of 100 nurses had high burnout. With \(last.patients), about \(NurseMap.whole(last.nurses)) out of 100. This shows a link, not cause."
    }

    private let meaning = "Safer staffing goes with less burnout. Raising patient loads with your manager, a unit council or your union is part of the picture, not complaining."

    private var source: String {
        guard let f = factor else { return "" }
        return "Source: our pooled analysis of \(f.k) studies (\(f.studies.map(\.label).joined(separator: "; "))). Shaded: the likely range."
    }

    private var summary: String {
        points.map { "\($0.patients) patients: \(NurseMap.whole($0.nurses)) out of 100" }.joined(separator: ", ")
    }

    var body: some View {
        ResearchCard(title: "Every extra patient adds up", meaning: meaning, takeaway: takeaway, source: source) {
            StaffingChart(points: points)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Nurses out of 100 with high burnout, by patients per nurse")
                .accessibilityValue(summary)
        } numbers: {
            StaffingNumbers(factor: factor)
        }
    }
}

private struct StaffingChart: View {
    let points: [NurseMapHundredPoint]

    var body: some View {
        Chart(points) { p in
            AreaMark(x: .value("Patients per nurse", p.patients),
                     yStart: .value("Low", p.low),
                     yEnd: .value("High", p.high))
                .foregroundStyle(Theme.accent.opacity(0.2))
            LineMark(x: .value("Patients per nurse", p.patients), y: .value("Nurses out of 100", p.nurses))
                .foregroundStyle(Theme.accent)
                .lineStyle(StrokeStyle(lineWidth: 3))
            PointMark(x: .value("Patients per nurse", p.patients), y: .value("Nurses out of 100", p.nurses))
                .foregroundStyle(Theme.accent)
        }
        .chartXScale(domain: 4...10)
        .chartYScale(domain: 0...100)
        .chartXAxisLabel("Patients per nurse")
        .chartYAxisLabel("Nurses out of 100 with high burnout")
        .frame(minHeight: 220)
    }
}

private struct StaffingNumbers: View {
    let factor: NurseMapModel.MetaFactor?

    private var curve: [NurseMapCurvePoint] { NurseMapModel.bundled.staffingCurve() }

    private var pooledLine: String {
        guard let f = factor else { return "" }
        let or: String = String(format: "%.2f", f.or)
        let lo: String = String(format: "%.2f", f.lo)
        let hi: String = String(format: "%.2f", f.hi)
        let i2: Int = NurseMap.whole(f.i2 * 100)
        return "Pooled odds ratio per extra patient: \(or) (95% CI \(lo) to \(hi)); k = \(f.k) studies, I\u{00B2} = \(i2)%."
    }

    private var base: String {
        let typical: Int = NurseMap.whole(NurseMap.perHundred(1))
        return "4 patients is set to the 2021 national rate, about \(typical) out of 100. Each count applies the odds ratio to that rate."
    }

    private func line(_ p: NurseMapCurvePoint) -> String {
        let mid: String = String(format: "%.2f", p.odds)
        let lo: String = String(format: "%.2f", p.low)
        let hi: String = String(format: "%.2f", p.high)
        return "\(p.patients) patients: \(mid) times the odds of 4 patients (\(lo) to \(hi))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(pooledLine)
            ForEach(curve) { p in
                Text(line(p))
            }
            Text(base)
            Text("Shaded: the 95% confidence band.")
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

// MARK: - 5. What raises burnout, out of 100 nurses (the forest plot is under See the numbers)

private struct RaisesBurnoutCard: View {
    private var rows: [NurseRaiseRow] { NurseMapModel.bundled.raiseRows() }

    private var takeaway: String {
        let typical: Int = NurseMap.whole(NurseMap.perHundred(1))
        return "Out of 100 typical US nurses, about \(typical) had high burnout in 2021. Each row shows how many would with that part of the job."
    }

    private let meaning = "Missed breaks, long shifts and heavy patient loads each go with more burnout. These are the work changes worth asking for; What helps shows which matter most for you."

    var body: some View {
        ResearchCard(title: "What raises burnout, out of 100 nurses", meaning: meaning, takeaway: takeaway,
                     source: "Source: published studies of nurses, pooled by this app; full citations under Data sources. These show links, not cause.") {
            RaiseChart(rows: rows)
        } numbers: {
            ForestNumbers()
        }
    }
}

private struct RaiseChart: View {
    let rows: [NurseRaiseRow]

    /// A shared scale in tens around every dot, so rows compare directly.
    private var domain: ClosedRange<Double> {
        let values: [Double] = rows.flatMap { [$0.typical, $0.withFactor] }
        let lo: Double = max(((values.min() ?? 40) - 5) / 10, 0).rounded(.down) * 10
        let hi: Double = min(((values.max() ?? 80) + 5) / 10, 10).rounded(.up) * 10
        return lo...max(hi, lo + 10)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(rows) { row in
                RaiseRowView(row: row, domain: domain)
            }
            RaiseScale(domain: domain)
            RaiseKey()
        }
    }
}

private struct RaiseRowView: View {
    let row: NurseRaiseRow
    let domain: ClosedRange<Double>

    private var detail: String {
        "\(NurseMap.whole(row.withFactor)) out of 100 instead of \(NurseMap.whole(row.typical))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(row.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Spacer(minLength: 8)
                Text(row.extraLine)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.warm)
            }
            Dumbbell(from: row.typical, to: row.withFactor, domain: domain)
                .frame(height: 22)
            Text(detail)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spoken)
    }
}

/// A grey dot (typical) and a warm dot (with the factor), joined by a line.
private struct Dumbbell: View {
    let from: Double
    let to: Double
    let domain: ClosedRange<Double>

    var body: some View {
        Canvas { context, size in
            let span: Double = max(domain.upperBound - domain.lowerBound, 1)
            let inset: CGFloat = 9
            let width: CGFloat = max(size.width - 2 * inset, 1)
            let mid: CGFloat = size.height / 2
            let lo: Double = domain.lowerBound
            let hi: Double = domain.upperBound
            func x(_ v: Double) -> CGFloat {
                let clamped: Double = min(max(v, lo), hi)
                return inset + width * CGFloat((clamped - lo) / span)
            }
            var track = Path()
            track.move(to: CGPoint(x: inset, y: mid))
            track.addLine(to: CGPoint(x: inset + width, y: mid))
            context.stroke(track, with: .color(Theme.secondaryText.opacity(0.25)), lineWidth: 2)
            var link = Path()
            link.move(to: CGPoint(x: x(from), y: mid))
            link.addLine(to: CGPoint(x: x(to), y: mid))
            context.stroke(link, with: .color(Theme.warm.opacity(0.7)), lineWidth: 5)
            let a = CGRect(x: x(from) - 8, y: mid - 8, width: 16, height: 16)
            let b = CGRect(x: x(to) - 8, y: mid - 8, width: 16, height: 16)
            context.fill(Path(ellipseIn: a), with: .color(Theme.secondaryText))
            context.fill(Path(ellipseIn: b), with: .color(Theme.warm))
        }
        .accessibilityHidden(true)
    }
}

private struct RaiseScale: View {
    let domain: ClosedRange<Double>

    var body: some View {
        HStack {
            Text("\(Int(domain.lowerBound))")
            Spacer()
            Text("Nurses out of 100 with high burnout")
            Spacer()
            Text("\(Int(domain.upperBound))")
        }
        .font(.caption2)
        .foregroundStyle(Theme.secondaryText)
        .accessibilityHidden(true)
    }
}

private struct RaiseKey: View {
    var body: some View {
        HStack(spacing: 14) {
            KeyDot(color: Theme.secondaryText, text: "Typical nurse")
            KeyDot(color: Theme.warm, text: "With this")
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
        .accessibilityHidden(true)
    }
}

private struct KeyDot: View {
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(text)
        }
    }
}

// MARK: - The forest plot (inside See the numbers)

struct ForestRow: Identifiable {
    let id: String
    let label: String
    let or: Double
    let lo: Double
    let hi: Double
    let size: CGFloat
    let pooled: Bool
}

private extension ForestRow {
    static func rows(_ f: NurseMapModel.MetaFactor) -> [ForestRow] {
        var rows: [ForestRow] = f.studies.map { s in
            ForestRow(id: s.id, label: s.label, or: s.or, lo: s.lo, hi: s.hi, size: CGFloat(30 + 150 * s.weight), pooled: false)
        }
        rows.append(ForestRow(id: "pooled", label: "Pooled", or: f.or, lo: f.lo, hi: f.hi, size: 170, pooled: true))
        return rows
    }

    var summary: String {
        let mid: String = String(format: "%.2f", or)
        let low: String = String(format: "%.2f", lo)
        let high: String = String(format: "%.2f", hi)
        return "\(label): \(mid) (\(low) to \(high))"
    }
}

private struct ForestNumbers: View {
    private var factors: [NurseMapModel.MetaFactor] { NurseMapModel.bundled.meta }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Our meta-analysis. Squares are single studies (bigger means more weight), lines are 95% confidence intervals and the diamond is the pooled result. Right of the dashed line at 1 means higher odds of burnout. Out of 100 uses the 2021 national rate with each pooled odds ratio applied. DerSimonian-Laird random effects.")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            ForEach(factors) { f in
                ForestFactorView(factor: f)
            }
        }
    }
}

private struct ForestFactorView: View {
    let factor: NurseMapModel.MetaFactor

    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 30

    private var rows: [ForestRow] { ForestRow.rows(factor) }
    private var height: CGFloat { rowHeight * CGFloat(rows.count) + 40 }

    private var heading: String {
        let i2: Int = NurseMap.whole(factor.i2 * 100)
        return "\(factor.label): k = \(factor.k), I\u{00B2} = \(i2)%"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(heading)
                .font(.subheadline.weight(.semibold))
            ForestChart(rows: rows)
                .frame(height: height)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(factor.label)
                .accessibilityValue(rows.map(\.summary).joined(separator: "; "))
        }
    }
}

private struct ForestChart: View {
    let rows: [ForestRow]

    var body: some View {
        Chart {
            ForEach(rows) { row in
                RuleMark(xStart: .value("Low", row.lo), xEnd: .value("High", row.hi), y: .value("Study", row.label))
                    .foregroundStyle(Theme.accent)
                PointMark(x: .value("Odds ratio", row.or), y: .value("Study", row.label))
                    .symbol(row.pooled ? BasicChartSymbolShape.diamond : BasicChartSymbolShape.square)
                    .symbolSize(row.size)
                    .foregroundStyle(row.pooled ? Theme.warm : Theme.accent)
            }
            RuleMark(x: .value("No difference", 1.0))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(Color.secondary)
        }
        .chartXScale(domain: 0.5...3.0, type: .log)
        .chartXAxis {
            AxisMarks(values: [0.5, 1.0, 2.0, 3.0])
        }
        .chartXAxisLabel("Odds ratio")
    }
}

// MARK: - 6. Setting

private struct SettingChartCard: View {
    private var bars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.bySetting) }

    private var takeaway: String {
        guard let hospital = bars.first, let office = bars.last else { return "" }
        return "\(NurseMap.whole(hospital.percent)) out of 100 hospital nurses felt burned out often, the most of any setting, compared with \(NurseMap.whole(office.percent)) out of 100 nurses who are not patient-facing."
    }

    private let meaning = "If you work in a hospital, the strain you feel is common, not a personal failing."

    var body: some View {
        ResearchCard(title: "Where hospital nurses stand", meaning: meaning, takeaway: takeaway,
                     source: ResearchText.surveySource) {
            ShareBarChart(title: "Burnout by work setting", bars: bars)
        } numbers: {
            ShareNumbers(bars: bars)
        }
    }
}
