import SwiftUI

/// The square map: across is the percentile among US nurses (0 to 100, the same number as the
/// work-load meter), up is the score (0 to 100).
/// Level bands, a dashed US-median line at 50, a shaded strip from 75 to 100,
/// the user's dot and a faded trail of up to six earlier results.
struct BurnoutMapPlot: View {
    let evaluation: NurseMapEvaluation
    /// Earlier results, oldest first.
    let trail: [NurseMapResult]

    private var points: [MapPoint] {
        var list: [MapPoint] = trail.map { MapPoint(x: $0.percentile, y: $0.cbiScore) }
        list.append(MapPoint(x: evaluation.percentile, y: evaluation.cbiScore))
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
            MapPlotFigure(points: points, dotColor: evaluation.level.color, showsQuadrants: true)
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
        MapPoint(x: evaluation.percentile, y: evaluation.cbiScore)
    }

    var body: some View {
        MapPlotFigure(points: [point], dotColor: evaluation.level.color, showsQuadrants: false)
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

/// The axis titles and the square plot. Always square: as wide as the space allows, but
/// never wider than 420 points, and centred, so it never stretches in landscape
/// (docs/NURSE-NAV.md §6).
private struct MapPlotFigure: View {
    let points: [MapPoint]
    let dotColor: Color
    /// The four corner labels of the full map.
    let showsQuadrants: Bool

    private var maxSide: CGFloat { CGFloat(NurseLayout.mapMaxSide) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(NurseLayout.mapUpTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            MapCanvas(points: points,
                      median: NurseLayout.mapMedianX,
                      upperQuartile: NurseLayout.mapTopQuarterX,
                      dotColor: dotColor,
                      showsQuadrants: showsQuadrants)
                .aspectRatio(1, contentMode: .fit)
            MapAcrossTitle()
        }
        .frame(maxWidth: maxSide)
        .frame(maxWidth: .infinity)
    }
}

/// The across axis title and the line under it that says what the number means.
private struct MapAcrossTitle: View {
    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(NurseLayout.mapAcrossTitle)
                .font(.caption.weight(.semibold))
            Text(NurseLayout.mapAcrossSubtitle)
                .font(.caption2)
        }
        .foregroundStyle(Theme.secondaryText)
        .multilineTextAlignment(.trailing)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

/// The exact values and what each mark on the map is.
private struct MapNumbers: View {
    let evaluation: NurseMapEvaluation

    private var lines: [String] {
        [
            "Up: your score, \(NurseMap.whole(evaluation.cbiScore)) of 100, from the seven questions about how you feel.",
            "Across: your work load is heavier than about \(NurseLayout.workLoadPercent(evaluation.percentile)) of 100 US nurses. Behind it is the estimated chance that a US nurse with your work pattern felt burned out a few times a week or more, \(NurseMap.whole(evaluation.likelihood * 100))%.",
            "Dashed line: the US median (50). Shaded strip: the top 25% of US nurses' work loads (75 to 100).",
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
    let showsQuadrants: Bool

    var body: some View {
        Canvas { context, size in
            let painter = MapPainter(size: size)
            painter.drawBands(in: &context)
            painter.drawStrip(in: &context, from: upperQuartile)
            if showsQuadrants {
                painter.drawMedianLine(in: &context, at: median)
                painter.drawMedianLabelAlongLine(in: &context, at: median)
                painter.drawQuadrantLabels(in: &context, median: median)
            } else {
                painter.drawMedian(in: &context, at: median)
            }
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
        drawMedianLine(in: &context, at: x)
        let label = Text("US median").font(.caption2).foregroundStyle(Color.secondary)
        context.draw(label, at: CGPoint(x: xPos(x) - 4, y: top + plotHeight - 4), anchor: .bottomTrailing)
    }

    func drawMedianLine(in context: inout GraphicsContext, at x: Double) {
        var path = Path()
        path.move(to: CGPoint(x: xPos(x), y: top))
        path.addLine(to: CGPoint(x: xPos(x), y: top + plotHeight))
        let style = StrokeStyle(lineWidth: 1.5, dash: [5, 4])
        context.stroke(path, with: .color(Color.primary.opacity(0.6)), style: style)
    }

    /// "US median" written up along the line, halfway up, so the corners stay free.
    func drawMedianLabelAlongLine(in context: inout GraphicsContext, at x: Double) {
        var turned: GraphicsContext = context
        turned.translateBy(x: xPos(x) + 3, y: top + plotHeight / 2)
        turned.rotate(by: .degrees(-90))
        let label = Text("US median").font(.caption2).foregroundStyle(Color.secondary)
        turned.draw(label, at: .zero, anchor: .top)
    }

    /// The four corner labels, each kept on its own side of the US median line.
    /// The top two sit below the "Heavy" band name.
    func drawQuadrantLabels(in context: inout GraphicsContext, median: Double) {
        for quadrant in NurseLayout.Quadrant.allCases {
            drawQuadrantLabel(in: &context, quadrant: quadrant, split: xPos(median))
        }
    }

    private func drawQuadrantLabel(in context: inout GraphicsContext, quadrant: NurseLayout.Quadrant, split: CGFloat) {
        let inset: CGFloat = 6
        let minX: CGFloat = quadrant.isRight ? split + inset : left + inset
        let maxX: CGFloat = quadrant.isRight ? left + plotWidth - inset : split - inset
        let width: CGFloat = max(maxX - minX, 24)
        let text = Text(quadrant.label).font(.caption2.weight(.semibold)).foregroundStyle(Color.secondary)
        let resolved: GraphicsContext.ResolvedText = context.resolve(text)
        let size: CGSize = resolved.measure(in: CGSize(width: width, height: plotHeight / 2))
        let x: CGFloat = quadrant.isRight ? maxX - size.width : minX
        let y: CGFloat = quadrant.isTop ? top + 22 : top + plotHeight - 4 - size.height
        context.draw(resolved, in: CGRect(x: x, y: y, width: size.width, height: size.height))
    }

    func drawTicks(in context: inout GraphicsContext) {
        for value in [0.0, 50.0, 100.0] {
            let yLabel = Text("\(Int(value))").font(.caption2).foregroundStyle(Color.secondary)
            context.draw(yLabel, at: CGPoint(x: left - 4, y: yPos(value)), anchor: .trailing)
        }
        for value in NurseLayout.mapAcrossTicks {
            let xLabel = Text("\(Int(value))").font(.caption2).foregroundStyle(Color.secondary)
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
