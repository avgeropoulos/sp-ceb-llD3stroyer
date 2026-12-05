import SwiftUI

/// The square map: across is work-pattern likelihood (0 to 100%), up is the score (0 to 100).
/// Level bands, a dashed US-median line, a shaded strip right of the 75th percentile,
/// the user's dot and a faded trail of up to six earlier results.
struct BurnoutMapPlot: View {
    let evaluation: NurseMapEvaluation
    /// Earlier results, oldest first.
    let trail: [NurseMapResult]

    private var points: [MapPoint] {
        var list: [MapPoint] = trail.map { MapPoint(x: $0.likelihood * 100, y: $0.cbiScore) }
        list.append(MapPoint(x: evaluation.likelihood * 100, y: evaluation.cbiScore))
        return list
    }

    private var trailNote: String {
        trail.isEmpty ? "" : " The faded dots show your last \(trail.count) results, oldest first."
    }

    private var summary: String { NurseMap.accessibilitySummary(evaluation) + trailNote }

    private var meaning: String {
        "Your dot is in the \(evaluation.level.name) band. Lower on the map means less burned out, and What helps shows ways to move down."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Where you are on the map")
                .font(.headline)
                .foregroundStyle(Theme.text)
            MeaningLine(text: meaning)
            MapPlotFigure(points: points, dotColor: evaluation.level.color)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(summary)
                .accessibilityAddTraits(.isImage)
            Text("Up and to the right is harder. Your plan below shows how to move down.")
                .font(.subheadline)
                .foregroundStyle(Theme.text)
            SeeTheNumbers {
                MapNumbers(evaluation: evaluation)
            }
        }
    }
}

/// The compact map on the free burnout snapshot (docs/NURSE-HOOK.md part 1): the plot and
/// the user's dot only, without the trail or the explanations around it.
struct SnapshotMapPlot: View {
    let evaluation: NurseMapEvaluation

    private var point: MapPoint {
        MapPoint(x: evaluation.likelihood * 100, y: evaluation.cbiScore)
    }

    var body: some View {
        MapPlotFigure(points: [point], dotColor: evaluation.level.color)
            .frame(maxWidth: 300)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(NurseMap.accessibilitySummary(evaluation))
            .accessibilityAddTraits(.isImage)
    }
}

struct MapPoint: Equatable {
    let x: Double
    let y: Double
}

/// The axis titles and the square plot.
private struct MapPlotFigure: View {
    let points: [MapPoint]
    let dotColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("How burned out you feel")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            MapCanvas(points: points,
                      median: NurseMapModel.bundled.medianLikelihood * 100,
                      upperQuartile: NurseMapModel.bundled.upperQuartileLikelihood * 100,
                      dotColor: dotColor)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity)
            Text("How hard your work pattern is, compared with US nurses")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

/// The exact values and what each mark on the map is.
private struct MapNumbers: View {
    let evaluation: NurseMapEvaluation

    private var lines: [String] {
        [
            "Up: your score, \(NurseMap.whole(evaluation.cbiScore)) of 100, from the seven questions about how you feel.",
            "Across: the estimated chance that a US nurse with your work pattern felt burned out a few times a week or more, \(NurseMap.whole(evaluation.likelihood * 100))%. That is higher than about \(NurseMap.whole(evaluation.percentile))% of US nurses.",
            "Dashed line: the US median. Shaded strip: the highest quarter of US nurses' work patterns.",
            "Bands, bottom to top: Steady (under 35), Watch (35 to 49), Strained (50 to 74), Heavy (75 or more).",
            "Faded dots: up to six earlier results, joined by arrows, oldest first."
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(lines, id: \.self) { line in
                Text(line)
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

/// Drawing only; see MapPainter.
private struct MapCanvas: View {
    let points: [MapPoint]
    let median: Double
    let upperQuartile: Double
    let dotColor: Color

    var body: some View {
        Canvas { context, size in
            let painter = MapPainter(size: size)
            painter.drawBands(in: &context)
            painter.drawStrip(in: &context, from: upperQuartile)
            painter.drawMedian(in: &context, at: median)
            painter.drawTicks(in: &context)
            painter.drawTrail(in: &context, points: points)
            painter.drawDot(in: &context, point: points.last, color: dotColor)
            painter.drawYouLabel(in: &context, point: points.last)
        }
    }
}

/// Maps data to the canvas and draws each layer. Leaves room for tick labels.
/// Also used by the small end-point map in MapProjectionViews.swift.
struct MapPainter {
    let size: CGSize
    let left: CGFloat = 30
    let bottom: CGFloat = 22
    let top: CGFloat = 6
    let right: CGFloat = 8

    private var plotWidth: CGFloat { max(size.width - left - right, 1) }
    private var plotHeight: CGFloat { max(size.height - top - bottom, 1) }

    func xPos(_ x: Double) -> CGFloat {
        let clamped: Double = min(max(x, 0), 100)
        return left + plotWidth * CGFloat(clamped / 100)
    }

    func yPos(_ y: Double) -> CGFloat {
        let clamped: Double = min(max(y, 0), 100)
        return top + plotHeight * CGFloat(1 - clamped / 100)
    }

    func drawBands(in context: inout GraphicsContext) {
        for level in NurseMapLevel.allCases {
            let band: ClosedRange<Double> = level.scoreBand
            let yTop: CGFloat = yPos(band.upperBound)
            let yBottom: CGFloat = yPos(band.lowerBound)
            let rect = CGRect(x: left, y: yTop, width: plotWidth, height: yBottom - yTop)
            context.fill(Path(rect), with: .color(level.color.opacity(0.22)))
            let label = Text(level.name).font(.caption2).foregroundStyle(Color.secondary)
            context.draw(label, at: CGPoint(x: left + 6, y: yTop + 4), anchor: .topLeading)
        }
    }

    func drawStrip(in context: inout GraphicsContext, from x: Double) {
        let x0: CGFloat = xPos(x)
        let rect = CGRect(x: x0, y: top, width: left + plotWidth - x0, height: plotHeight)
        context.fill(Path(rect), with: .color(Color.primary.opacity(0.08)))
    }

    func drawMedian(in context: inout GraphicsContext, at x: Double) {
        var path = Path()
        path.move(to: CGPoint(x: xPos(x), y: top))
        path.addLine(to: CGPoint(x: xPos(x), y: top + plotHeight))
        let style = StrokeStyle(lineWidth: 1.5, dash: [5, 4])
        context.stroke(path, with: .color(Color.primary.opacity(0.6)), style: style)
        let label = Text("US median").font(.caption2).foregroundStyle(Color.secondary)
        context.draw(label, at: CGPoint(x: xPos(x) - 4, y: top + plotHeight - 4), anchor: .bottomTrailing)
    }

    func drawTicks(in context: inout GraphicsContext) {
        for value in [0.0, 50.0, 100.0] {
            let yLabel = Text("\(Int(value))").font(.caption2).foregroundStyle(Color.secondary)
            context.draw(yLabel, at: CGPoint(x: left - 4, y: yPos(value)), anchor: .trailing)
            let xLabel = Text("\(Int(value))%").font(.caption2).foregroundStyle(Color.secondary)
            context.draw(xLabel, at: CGPoint(x: xPos(value), y: top + plotHeight + 3), anchor: .top)
        }
        let frame = CGRect(x: left, y: top, width: plotWidth, height: plotHeight)
        context.stroke(Path(frame), with: .color(Color.primary.opacity(0.25)), lineWidth: 1)
    }

    /// Faded dots joined by arrows, oldest to newest.
    func drawTrail(in context: inout GraphicsContext, points: [MapPoint]) {
        guard points.count > 1 else { return }
        let count: Int = points.count
        for i in 0..<(count - 1) {
            let fade: Double = 0.2 + 0.5 * Double(i + 1) / Double(count)
            let from = CGPoint(x: xPos(points[i].x), y: yPos(points[i].y))
            let to = CGPoint(x: xPos(points[i + 1].x), y: yPos(points[i + 1].y))
            let shading = GraphicsContext.Shading.color(Color.primary.opacity(fade))
            let dot = CGRect(x: from.x - 4, y: from.y - 4, width: 8, height: 8)
            context.fill(Path(ellipseIn: dot), with: shading)
            context.stroke(arrow(from: from, to: to), with: shading, lineWidth: 1.5)
        }
    }

    /// A line that stops short of the target, with a small head.
    private func arrow(from: CGPoint, to: CGPoint) -> Path {
        let dx: CGFloat = to.x - from.x
        let dy: CGFloat = to.y - from.y
        let length: CGFloat = max(sqrt(dx * dx + dy * dy), 0.001)
        let ux: CGFloat = dx / length
        let uy: CGFloat = dy / length
        let gap: CGFloat = min(10, length / 2)
        let start = CGPoint(x: from.x + ux * 5, y: from.y + uy * 5)
        let end = CGPoint(x: to.x - ux * gap, y: to.y - uy * gap)
        let head: CGFloat = 6
        let wingA = CGPoint(x: end.x - ux * head - uy * head * 0.6, y: end.y - uy * head + ux * head * 0.6)
        let wingB = CGPoint(x: end.x - ux * head + uy * head * 0.6, y: end.y - uy * head - ux * head * 0.6)
        var path = Path()
        path.move(to: start)
        path.addLine(to: end)
        path.move(to: wingA)
        path.addLine(to: end)
        path.addLine(to: wingB)
        return path
    }

    /// "You" beside the dot, on whichever side has room.
    func drawYouLabel(in context: inout GraphicsContext, point: MapPoint?) {
        guard let point else { return }
        let center = CGPoint(x: xPos(point.x), y: yPos(point.y))
        let onLeft: Bool = point.x > 80
        let at = CGPoint(x: onLeft ? center.x - 14 : center.x + 14, y: center.y)
        let label = Text("You").font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
        context.draw(label, at: at, anchor: onLeft ? .trailing : .leading)
    }

    func drawDot(in context: inout GraphicsContext, point: MapPoint?, color: Color) {
        guard let point else { return }
        let center = CGPoint(x: xPos(point.x), y: yPos(point.y))
        let outer = CGRect(x: center.x - 10, y: center.y - 10, width: 20, height: 20)
        let inner = CGRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14)
        context.fill(Path(ellipseIn: outer), with: .color(Color.primary))
        context.fill(Path(ellipseIn: inner), with: .color(color))
    }
}
