import SwiftUI

// "Where you could be" on the map screen (docs/NURSE-MAP.md §9). The numbers come from
// NurseMap.project in BurnoutGuardCore/NurseMapProjection.swift. Estimates, not predictions.
// Bodies are kept small with typed helpers so the type checker stays fast.

// MARK: - Line styles

/// How each projection line is drawn, in the chart, the swatches and the end-point map.
struct ProjectionStyle {
    let color: Color
    let stroke: StrokeStyle
    /// Opacity of the band fill; 0 for no band.
    let bandOpacity: Double

    static func of(_ kind: NurseMapScenario.Kind) -> ProjectionStyle {
        switch kind {
        case .nothingChanges:
            return ProjectionStyle(color: Theme.secondaryText,
                                   stroke: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [6, 5]),
                                   bandOpacity: 0)
        case .program:
            return ProjectionStyle(color: Theme.warm,
                                   stroke: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round),
                                   bandOpacity: 0.14)
        case .plan:
            return ProjectionStyle(color: Theme.accent,
                                   stroke: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round),
                                   bandOpacity: 0.18)
        }
    }
}

// MARK: - The card

/// Shown below the level card when there is a result and a saved profile.
/// `showsScore` adds the dated score lines (SB-02a) where no level card sits above the card.
struct MapProjectionCard: View {
    var showsScore: Bool = false
    @Environment(AppModel.self) private var model

    var body: some View {
        if let projection = model.mapProjection {
            MapProjectionContent(projection: projection, plan: model.nurseMapPlan,
                                 available: model.mapWorkChangesAvailable,
                                 scoreResults: showsScore ? model.nurseMapResults : []) { plan in
                model.setMapPlan(plan)
            }
        }
    }
}

private struct MapProjectionContent: View {
    let projection: NurseMapProjection
    let plan: NurseMapPlanChoice
    let available: [NurseWorkChange]
    /// The map results for the dated score lines, or empty to leave them out.
    let scoreResults: [NurseMapResult]
    let update: (NurseMapPlanChoice) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(NurseMapProjection.title)
                .font(.headline)
                .foregroundStyle(Theme.text)
            if !scoreResults.isEmpty {
                MapScoreLines(results: scoreResults)
            }
            // One honest range, not a one-number headline (docs/SHIFTBLOOM-TRUST.md SB-02b).
            MeaningLine(text: NurseMap.headline)
            ProjectionChart(projection: projection)
            Text(NurseMap.planRangeCaption(NurseMap.projectionSummary(projection)))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            ProjectionRows(projection: projection)
            ProjectionPlanControls(plan: plan, available: available, update: update)
            ProjectionEndMap(projection: projection)
            Text(NurseMapProjection.disclaimer)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            SeeTheNumbers {
                ProjectionNumbers(projection: projection)
            }
        }
        .card()
    }
}

/// Plain sentences for the projection card.
private enum ProjectionText {
    static func line(_ p: NurseMapProjection, _ s: NurseMapScenario) -> String {
        guard let last = s.points.last else { return s.kind.name }
        let mid: String = String(format: "%.1f", last.score)
        let lo: String = String(format: "%.1f", last.low)
        let hi: String = String(format: "%.1f", last.high)
        return "\(s.kind.name): \(mid) at week \(last.week) (95% range \(lo) to \(hi)), percentile \(NurseMap.whole(s.percentile))."
    }
}

private struct ProjectionNumbers: View {
    let projection: NurseMapProjection

    private var startLine: String {
        "Today: \(String(format: "%.1f", projection.startScore)), percentile \(NurseMap.whole(projection.startPercentile))."
    }

    private var planLine: String {
        let dose: Int = NurseMap.whole(projection.dose * 100)
        let work: String = String(format: "%.1f", projection.workPoints)
        return "Your plan counts \(dose)% of the trial effect for your practice days, plus \(work) points from work changes."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(startLine)
            ForEach(projection.scenarios) { s in
                Text(ProjectionText.line(projection, s))
            }
            Text(planLine)
            Text("The formulas and sources are on How this works.")
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

// MARK: - Chart

struct ProjectionChart: View {
    let projection: NurseMapProjection

    private var scenarios: [NurseMapScenario] { projection.scenarios }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("How burned out you feel (0 to 100)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            ProjectionCanvas(scenarios: scenarios)
                .frame(height: 230)
                .frame(maxWidth: .infinity)
            Text("Weeks from now")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(projection.accessibilitySummary)
        .accessibilityAddTraits(.isImage)
    }
}

/// Drawing only; see ProjectionPainter.
private struct ProjectionCanvas: View {
    let scenarios: [NurseMapScenario]

    private var weeks: Int { scenarios.first?.points.last?.week ?? 12 }

    var body: some View {
        Canvas { context, size in
            let painter = ProjectionPainter(size: size, weeks: weeks)
            painter.drawZones(in: &context)
            painter.drawAxes(in: &context)
            for scenario in scenarios {
                painter.drawBand(in: &context, scenario: scenario)
            }
            for scenario in scenarios {
                painter.drawLine(in: &context, scenario: scenario)
            }
            painter.drawEndLabels(in: &context, scenarios: scenarios)
        }
    }
}

/// The personal paywall's small chart (docs/NURSE-HOOK.md part 2): "If nothing changes"
/// and "Your plan" only. With `bands`, the plan line has its band (docs/SHIFTBLOOM-TRUST.md SB-02b).
struct ProjectionMiniChart: View {
    let projection: NurseMapProjection
    var bands: Bool = false

    private var lines: [NurseMapScenario] {
        projection.scenarios.filter { $0.kind != .program }
    }

    private var summary: String {
        let none: Int = NurseMap.whole(projection.scenario(.nothingChanges)?.endScore ?? projection.startScore)
        guard !bands else {
            return "If nothing changes, about \(none). " + NurseMap.planRangeCaption(NurseMap.projectionSummary(projection))
        }
        let plan: Int = NurseMap.whole(projection.scenario(.plan)?.endScore ?? projection.startScore)
        return "If nothing changes, about \(none). With your plan, about \(plan) by week 12."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            MiniProjectionCanvas(scenarios: lines, bands: bands)
                .frame(height: 120)
                .frame(maxWidth: .infinity)
            MiniProjectionLegend(kinds: lines.map(\.kind))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary)
        .accessibilityAddTraits(.isImage)
    }
}

private struct MiniProjectionCanvas: View {
    let scenarios: [NurseMapScenario]
    var bands: Bool = false

    private var weeks: Int { scenarios.first?.points.last?.week ?? 12 }

    var body: some View {
        Canvas { context, size in
            let painter = ProjectionPainter(size: size, weeks: weeks)
            painter.drawAxes(in: &context)
            if bands {
                for scenario in scenarios where scenario.kind == .plan {
                    painter.drawBand(in: &context, scenario: scenario)
                }
            }
            for scenario in scenarios {
                painter.drawLine(in: &context, scenario: scenario)
            }
            painter.drawEndLabels(in: &context, scenarios: scenarios)
        }
    }
}

private struct MiniProjectionLegend: View {
    let kinds: [NurseMapScenario.Kind]

    var body: some View {
        HStack(spacing: 14) {
            ForEach(kinds, id: \.self) { kind in
                HStack(spacing: 6) {
                    ProjectionSwatch(style: ProjectionStyle.of(kind))
                    Text(kind.name)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }
}

private struct EndLabel {
    let text: String
    let color: Color
    var y: CGFloat
}

/// Maps weeks and scores to the canvas and draws each layer. Leaves room for labels.
private struct ProjectionPainter {
    let size: CGSize
    let weeks: Int
    let left: CGFloat = 28
    let right: CGFloat = 34
    let top: CGFloat = 8
    let bottom: CGFloat = 20
    /// Level zone rules: the score where each level starts.
    let rules: [NurseMapLevel] = [.watch, .strained, .heavy]

    private var plotWidth: CGFloat { max(size.width - left - right, 1) }
    private var plotHeight: CGFloat { max(size.height - top - bottom, 1) }

    func xPos(_ week: Int) -> CGFloat {
        let share: Double = weeks > 0 ? Double(week) / Double(weeks) : 0
        return left + plotWidth * CGFloat(share)
    }

    func yPos(_ score: Double) -> CGFloat {
        let clamped: Double = min(max(score, 0), 100)
        return top + plotHeight * CGFloat(1 - clamped / 100)
    }

    /// Thin rules at 35, 50 and 75, each with its level name just above, subtly.
    func drawZones(in context: inout GraphicsContext) {
        let ruleColor: Color = Theme.secondaryText.opacity(0.35)
        for level in rules {
            let score: Double = level.scoreBand.lowerBound
            let y: CGFloat = yPos(score)
            var path = Path()
            path.move(to: CGPoint(x: left, y: y))
            path.addLine(to: CGPoint(x: left + plotWidth, y: y))
            context.stroke(path, with: .color(ruleColor), lineWidth: 0.75)
            let name = Text(level.name).font(.caption2).foregroundStyle(Theme.secondaryText)
            context.draw(name, at: CGPoint(x: left + 4, y: y - 2), anchor: .bottomLeading)
            let value = Text("\(Int(score))").font(.caption2).foregroundStyle(Theme.secondaryText)
            context.draw(value, at: CGPoint(x: left - 4, y: y), anchor: .trailing)
        }
        let steady = Text(NurseMapLevel.steady.name).font(.caption2).foregroundStyle(Theme.secondaryText)
        context.draw(steady, at: CGPoint(x: left + 4, y: yPos(0) - 2), anchor: .bottomLeading)
    }

    func drawAxes(in context: inout GraphicsContext) {
        let axisColor: Color = Theme.secondaryText.opacity(0.5)
        var path = Path()
        path.move(to: CGPoint(x: left, y: top))
        path.addLine(to: CGPoint(x: left, y: top + plotHeight))
        path.addLine(to: CGPoint(x: left + plotWidth, y: top + plotHeight))
        context.stroke(path, with: .color(axisColor), lineWidth: 1)
        for score in [0.0, 100.0] {
            let label = Text("\(Int(score))").font(.caption2).foregroundStyle(Theme.secondaryText)
            context.draw(label, at: CGPoint(x: left - 4, y: yPos(score)), anchor: .trailing)
        }
        for week in stride(from: 0, through: weeks, by: 4) {
            let text: String = week == 0 ? "Now" : "\(week)"
            let label = Text(text).font(.caption2).foregroundStyle(Theme.secondaryText)
            context.draw(label, at: CGPoint(x: xPos(week), y: top + plotHeight + 3), anchor: .top)
        }
    }

    /// The light band between the low and high estimates.
    func drawBand(in context: inout GraphicsContext, scenario: NurseMapScenario) {
        let style: ProjectionStyle = ProjectionStyle.of(scenario.kind)
        guard style.bandOpacity > 0, let first = scenario.points.first else { return }
        var path = Path()
        path.move(to: CGPoint(x: xPos(first.week), y: yPos(first.low)))
        for p in scenario.points.dropFirst() {
            path.addLine(to: CGPoint(x: xPos(p.week), y: yPos(p.low)))
        }
        for p in scenario.points.reversed() {
            path.addLine(to: CGPoint(x: xPos(p.week), y: yPos(p.high)))
        }
        path.closeSubpath()
        context.fill(path, with: .color(style.color.opacity(style.bandOpacity)))
    }

    func drawLine(in context: inout GraphicsContext, scenario: NurseMapScenario) {
        let style: ProjectionStyle = ProjectionStyle.of(scenario.kind)
        guard let first = scenario.points.first else { return }
        var path = Path()
        path.move(to: CGPoint(x: xPos(first.week), y: yPos(first.score)))
        for p in scenario.points.dropFirst() {
            path.addLine(to: CGPoint(x: xPos(p.week), y: yPos(p.score)))
        }
        context.stroke(path, with: .color(style.color), style: style.stroke)
    }

    /// Each line's week-12 score at its end, nudged apart so they never overlap.
    func drawEndLabels(in context: inout GraphicsContext, scenarios: [NurseMapScenario]) {
        var labels: [EndLabel] = scenarios.map { s in
            EndLabel(text: "\(NurseMap.whole(s.endScore))", color: ProjectionStyle.of(s.kind).color,
                     y: yPos(s.endScore))
        }
        labels.sort { $0.y < $1.y }
        let gap: CGFloat = 13
        for i in labels.indices.dropFirst() where labels[i].y - labels[i - 1].y < gap {
            labels[i].y = labels[i - 1].y + gap
        }
        let overflow: CGFloat = (labels.last?.y ?? 0) - (top + plotHeight)
        if overflow > 0 {
            for i in labels.indices { labels[i].y -= overflow }
        }
        let x: CGFloat = left + plotWidth + 5
        for label in labels {
            let text = Text(label.text).font(.caption.weight(.semibold)).foregroundStyle(label.color)
            context.draw(text, at: CGPoint(x: x, y: label.y), anchor: .leading)
        }
    }
}

// MARK: - Rows under the chart

struct ProjectionRows: View {
    let projection: NurseMapProjection

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(projection.scenarios) { scenario in
                ProjectionRow(projection: projection, scenario: scenario)
            }
        }
    }
}

private struct ProjectionRow: View {
    let projection: NurseMapProjection
    let scenario: NurseMapScenario

    private var spoken: String {
        "\(scenario.kind.name), \(projection.endLine(scenario)). \(projection.levelLineSpoken(scenario))"
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            ProjectionSwatch(style: ProjectionStyle.of(scenario.kind))
            VStack(alignment: .leading, spacing: 2) {
                Text(scenario.kind.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Text(projection.endLine(scenario))
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                Text(projection.levelLine(scenario))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }
}

/// A short sample of a line's stroke, for the legend rows.
private struct ProjectionSwatch: View {
    let style: ProjectionStyle

    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 2, y: size.height / 2))
            path.addLine(to: CGPoint(x: size.width - 2, y: size.height / 2))
            context.stroke(path, with: .color(style.color), style: style.stroke)
        }
        .frame(width: 26, height: 10)
        .accessibilityHidden(true)
    }
}

// MARK: - Your plan controls

private struct ProjectionPlanControls: View {
    let plan: NurseMapPlanChoice
    let available: [NurseWorkChange]
    let update: (NurseMapPlanChoice) -> Void

    private var daysLabel: String {
        plan.daysPerWeek == 1 ? "Practice 1 day a week" : "Practice \(plan.daysPerWeek) days a week"
    }

    private var days: Binding<Int> {
        Binding<Int>(
            get: { plan.daysPerWeek },
            set: { update(NurseMapPlanChoice(daysPerWeek: $0, changes: plan.changes)) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your plan")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            Stepper(value: days, in: NurseMapPlanChoice.daysRange) {
                Text(daysLabel)
                    .foregroundStyle(Theme.text)
            }
            Text("Guided sessions, breathing or the Unwind games all count.")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            if !available.isEmpty {
                ProjectionWorkToggles(plan: plan, available: available, update: update)
            }
        }
        .padding(14)
        .background(Theme.accent.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct ProjectionWorkToggles: View {
    let plan: NurseMapPlanChoice
    let available: [NurseWorkChange]
    let update: (NurseMapPlanChoice) -> Void

    private func isOn(_ change: NurseWorkChange) -> Binding<Bool> {
        Binding<Bool>(
            get: { plan.changes.contains(change) },
            set: { update(plan.setting(change, on: $0)) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Work changes you could ask for")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            ForEach(available) { change in
                Toggle(change.label, isOn: isOn(change))
                    .foregroundStyle(Theme.text)
                    .tint(Theme.accent)
            }
        }
    }
}

// MARK: - Small end-point map

/// The map's axes with today's dot and where each line ends at week 12:
/// hollow for nothing changes, outline for a typical program, filled for your plan.
private struct ProjectionEndMap: View {
    let projection: NurseMapProjection

    private var today: MapPoint {
        MapPoint(x: projection.startPercentile, y: projection.startScore)
    }

    private var ends: [EndPoint] {
        projection.scenarios.map { (s: NurseMapScenario) -> EndPoint in
            EndPoint(kind: s.kind, point: MapPoint(x: s.percentile, y: s.endScore))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("On your map at week 12")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            HStack(alignment: .center, spacing: 14) {
                EndMapCanvas(today: today, ends: ends, todayColor: projection.startLevel.color)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 190)
                EndMapLegend()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(projection.accessibilitySummary)
    }
}

private struct EndMapLegend: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Big dot: today")
            Text("Hollow: if nothing changes")
            Text("Outline: with a typical program")
            Text("Filled: your plan")
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

/// Where one line ends at week 12, on the map's axes.
private struct EndPoint {
    let kind: NurseMapScenario.Kind
    let point: MapPoint
}

private struct EndMapCanvas: View {
    let today: MapPoint
    let ends: [EndPoint]
    let todayColor: Color

    var body: some View {
        Canvas { context, size in
            let painter = MapPainter(size: size)
            painter.drawBands(in: &context)
            painter.drawTicks(in: &context)
            painter.drawDot(in: &context, point: today, color: todayColor)
            for end in ends {
                EndMarker(kind: end.kind).draw(in: &context, at: painter.center(of: end.point))
            }
        }
    }
}

private extension MapPainter {
    func center(of point: MapPoint) -> CGPoint {
        CGPoint(x: xPos(point.x), y: yPos(point.y))
    }
}

/// One end-point marker.
private struct EndMarker {
    let kind: NurseMapScenario.Kind

    func draw(in context: inout GraphicsContext, at center: CGPoint) {
        let color: Color = ProjectionStyle.of(kind).color
        switch kind {
        case .nothingChanges:
            let ring = CGRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26)
            context.stroke(Path(ellipseIn: ring), with: .color(color),
                           style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
        case .program:
            let ring = CGRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14)
            context.fill(Path(ellipseIn: ring), with: .color(Theme.card))
            context.stroke(Path(ellipseIn: ring), with: .color(color), lineWidth: 2.5)
        case .plan:
            let dot = CGRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14)
            context.fill(Path(ellipseIn: dot), with: .color(color))
            context.stroke(Path(ellipseIn: dot), with: .color(Theme.card), lineWidth: 1.5)
        }
    }
}
