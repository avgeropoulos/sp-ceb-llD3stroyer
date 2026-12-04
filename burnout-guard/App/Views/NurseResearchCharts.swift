import Charts
import SwiftUI

// "What the research shows": six charts from nurse-map-model.json (docs/NURSE-MAP.md §6).
// Shown on How this works and in the Library (nurse app). Each has a title, a one-sentence
// takeaway, its source and an accessibility summary. Chart data is precomputed into small
// structs so the chart builders stay simple.

/// The Library page.
struct NurseResearchView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("From a national survey of US registered nurses and our own pooled analysis of published studies. These show links, not cause.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                NurseFindingsSection()
                Text("The charts")
                    .font(.title2.weight(.bold))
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
            ForestPlotCard()
            SettingChartCard()
        }
    }
}

// MARK: - Shared pieces

private enum ResearchText {
    static var surveySource: String {
        let s: NurseMapModel.Survey = NurseMapModel.bundled.survey
        return "Source: HRSA, \(s.name) (\(s.respondents.formatted()) nurses)."
    }

    static func percent(_ share: Double) -> Int { NurseMap.whole(share * 100) }
}

struct ShareBar: Identifiable {
    let id: String
    let label: String
    let percent: Double
}

private extension ShareBar {
    static func from(_ groups: [NurseMapModel.Group]) -> [ShareBar] {
        groups.map { ShareBar(id: $0.label, label: $0.label, percent: $0.high * 100) }
    }

    static func summary(_ bars: [ShareBar]) -> String {
        bars.map { "\($0.label): \(NurseMap.whole($0.percent))%" }.joined(separator: ", ")
    }
}

/// A card with title, chart, takeaway and source.
private struct ResearchCard<Inner: View>: View {
    let title: String
    let takeaway: String
    let source: String
    @ViewBuilder var chart: Inner

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            chart
            Text(takeaway)
                .font(.subheadline)
            Text(source)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card()
    }
}

/// Horizontal bars: share who felt burned out a few times a week or more.
private struct ShareBarChart: View {
    let title: String
    let bars: [ShareBar]

    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 28

    private var height: CGFloat { rowHeight * CGFloat(bars.count) + 36 }

    var body: some View {
        Chart(bars) { bar in
            BarMark(x: .value("Percent", bar.percent), y: .value("Group", bar.label))
                .foregroundStyle(Theme.accent)
                .annotation(position: .trailing) {
                    Text("\(NurseMap.whole(bar.percent))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
        }
        .chartXScale(domain: 0...100)
        .chartXAxisLabel("% burned out a few times a week or more")
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(ShareBar.summary(bars))
    }
}

// MARK: - 1. 2019 to 2021

private struct PrevalenceChartCard: View {
    private var bars: [ShareBar] {
        NurseMapModel.bundled.survey.prevalence.map {
            ShareBar(id: String($0.year), label: String($0.year), percent: $0.high * 100)
        }
    }

    private var takeaway: String {
        let rows: [NurseMapModel.Prevalence] = NurseMapModel.bundled.survey.prevalence
        guard let first = rows.first, let last = rows.last else { return "" }
        return "The share feeling burned out a few times a week or more went from \(ResearchText.percent(first.high))% in \(first.year) to \(ResearchText.percent(last.high))% in \(last.year)."
    }

    var body: some View {
        ResearchCard(title: "Burnout among US nurses jumped in 2020", takeaway: takeaway,
                     source: ResearchText.surveySource) {
            ShareBarChart(title: "Burnout among US nurses by year", bars: bars)
        }
    }
}

// MARK: - 2. Age and years in nursing

private struct AgeAndYearsChartCard: View {
    private var ageBars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.byAgeGroup) }
    private var yearBars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.byYearsInNursing) }

    private var takeaway: String {
        guard let young = yearBars.first, let long = yearBars.last else { return "" }
        return "\(NurseMap.whole(young.percent))% of nurses in their first 5 years reported it, compared with \(NurseMap.whole(long.percent))% of those with 31 years or more."
    }

    var body: some View {
        ResearchCard(title: "Younger and newer nurses report more burnout", takeaway: takeaway,
                     source: ResearchText.surveySource) {
            VStack(alignment: .leading, spacing: 8) {
                Text("By age")
                    .font(.subheadline.weight(.semibold))
                ShareBarChart(title: "Burnout by age group", bars: ageBars)
                Text("By years in nursing")
                    .font(.subheadline.weight(.semibold))
                ShareBarChart(title: "Burnout by years in nursing", bars: yearBars)
            }
        }
    }
}

// MARK: - 3. Weekly hours

private struct HoursChartCard: View {
    private var bars: [ShareBar] { ShareBar.from(NurseMapModel.bundled.survey.byWeeklyHours) }

    private var takeaway: String {
        guard let short = bars.first, let long = bars.last else { return "" }
        return "\(NurseMap.whole(long.percent))% of nurses working 60 hours or more a week reported it, compared with \(NurseMap.whole(short.percent))% of those working under 20."
    }

    var body: some View {
        ResearchCard(title: "Long weeks go with more burnout", takeaway: takeaway,
                     source: ResearchText.surveySource) {
            ShareBarChart(title: "Burnout by weekly hours", bars: bars)
        }
    }
}

// MARK: - 4. Patients per nurse

private struct StaffingCurveCard: View {
    private var points: [NurseMapCurvePoint] { NurseMapModel.bundled.staffingCurve() }
    private var factor: NurseMapModel.MetaFactor? { NurseMapModel.bundled.metaFactor("staffing") }

    private var takeaway: String {
        guard let f = factor, let last = points.last else { return "" }
        let per: String = String(format: "%.2f", f.or)
        let ten: String = String(format: "%.1f", last.odds)
        return "Each extra patient per nurse went with about \(per) times the odds of high burnout, so 10 patients compares with 4 at about \(ten) times the odds. This shows a link, not cause."
    }

    private var source: String {
        guard let f = factor else { return "" }
        return "Source: our pooled analysis of \(f.k) studies (\(f.studies.map(\.label).joined(separator: "; "))). Shaded: 95% confidence band."
    }

    private var summary: String {
        points.map { "\($0.patients) patients: \(String(format: "%.2f", $0.odds)) times" }.joined(separator: ", ")
    }

    var body: some View {
        ResearchCard(title: "Every extra patient adds up", takeaway: takeaway, source: source) {
            StaffingChart(points: points)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Odds of high burnout compared with 4 patients per nurse")
                .accessibilityValue(summary)
        }
    }
}

private struct StaffingChart: View {
    let points: [NurseMapCurvePoint]

    var body: some View {
        Chart(points) { p in
            AreaMark(x: .value("Patients per nurse", p.patients),
                     yStart: .value("Low", p.low),
                     yEnd: .value("High", p.high))
                .foregroundStyle(Theme.accent.opacity(0.2))
            LineMark(x: .value("Patients per nurse", p.patients), y: .value("Odds", p.odds))
                .foregroundStyle(Theme.accent)
            PointMark(x: .value("Patients per nurse", p.patients), y: .value("Odds", p.odds))
                .foregroundStyle(Theme.accent)
        }
        .chartXScale(domain: 4...10)
        .chartXAxisLabel("Patients per nurse")
        .chartYAxisLabel("Odds compared with 4 patients")
        .frame(minHeight: 220)
    }
}

// MARK: - 5. Forest plot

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

private struct ForestPlotCard: View {
    private var factors: [NurseMapModel.MetaFactor] { NurseMapModel.bundled.meta }

    var body: some View {
        ResearchCard(title: "Our meta-analysis",
                     takeaway: "Squares are single studies (bigger means more weight), lines are 95% confidence intervals and the diamond is the pooled result. Right of the dashed line at 1 means higher odds of burnout. These show links, not cause.",
                     source: "Source: published studies pooled by this app (DerSimonian-Laird random effects); full citations under Data sources.") {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(factors) { f in
                    ForestFactorView(factor: f)
                }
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
        return "\(factor.label): k = \(factor.k), I² = \(i2)%"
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
        return "\(NurseMap.whole(hospital.percent))% of hospital nurses reported it, the most of any setting, compared with \(NurseMap.whole(office.percent))% of nurses who are not patient-facing."
    }

    var body: some View {
        ResearchCard(title: "Where hospital nurses stand", takeaway: takeaway,
                     source: ResearchText.surveySource) {
            ShareBarChart(title: "Burnout by work setting", bars: bars)
        }
    }
}
