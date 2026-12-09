import SwiftUI

// Shiftbloom: the plant that grows with care points (docs/NURSE-PROGRESS.md §4),
// drawn in code in a 100 x 100 box. `growth` is the level as a number; between two levels the
// new parts fade and scale in, so the level-up sheet can animate the plant growing.
// The drawing is split into small functions so the type checker stays fast.

/// The plant at a level, with its accessibility label.
struct CarePlantView: View {
    let level: Int
    let name: String
    var size: CGFloat = 72

    var body: some View {
        CarePlant(growth: Double(level))
            .frame(width: size, height: size)
            .accessibilityElement()
            .accessibilityLabel(NurseProgress.plantLabel(name: name, level: level))
            .accessibilityAddTraits(.isImage)
    }
}

/// The drawing itself, animatable between levels. Decorative on its own.
struct CarePlant: View, Animatable {
    var growth: Double
    /// How much of the level 1 seed shows (0 to 1). The welcome hides it until its seed lands.
    var seed: Double = 1
    @Environment(\.colorScheme) private var colorScheme

    var animatableData: Double {
        get { growth }
        set { growth = newValue }
    }

    var body: some View {
        let painter = PlantPainter(growth: growth, dark: colorScheme == .dark, seed: seed)
        return Canvas { context, size in
            painter.paint(&context, size: size)
        }
        .accessibilityHidden(true)
    }
}

/// Draws the plant into a 100 x 100 box scaled to fit.
struct PlantPainter {
    let growth: Double
    let dark: Bool
    var seed: Double = 1

    private var stemColor: Color { dark ? Color(red: 0x8F / 255, green: 0xD3 / 255, blue: 0xC6 / 255) : PlantColors.green }
    private var ink: Color { Theme.ink(.today) }

    /// How far a part that arrives at `level` has grown in (0 to 1).
    private func part(_ level: Double) -> Double {
        min(1, max(0, growth - (level - 1)))
    }

    func paint(_ context: inout GraphicsContext, size: CGSize) {
        let scale: CGFloat = min(size.width, size.height) / 100
        context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
        context.scaleBy(x: scale, y: scale)
        drawCompanions(&context)
        drawPot(&context)
        drawSeed(&context)
        drawStem(&context)
        drawLeaves(&context)
        drawSideFlowers(&context)
        drawTop(&context)
        drawSparkles(&context)
    }

    // MARK: Pot and seed

    private func drawPot(_ context: inout GraphicsContext) {
        context.fill(PlantShapes.pot(), with: .color(ink))
        let rim = Path(roundedRect: CGRect(x: 26, y: 72, width: 48, height: 7), cornerRadius: 3)
        context.fill(rim, with: .color(ink))
        context.fill(rim, with: .color(.white.opacity(0.3)))
    }

    /// Level 1 only: a small brown seed in the soil and a single tiny sprout line.
    private func drawSeed(_ context: inout GraphicsContext) {
        let visible: Double = min(1, max(0, 2 - growth)) * seed
        guard visible > 0 else { return }
        var layer = context
        layer.opacity = visible
        layer.fill(Path(ellipseIn: CGRect(x: 46, y: 68, width: 8, height: 5)), with: .color(PlantColors.seed))
        var sprout = Path()
        sprout.move(to: CGPoint(x: 50, y: 69))
        sprout.addQuadCurve(to: CGPoint(x: 52, y: 61), control: CGPoint(x: 49, y: 64))
        layer.stroke(sprout, with: .color(stemColor), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
    }

    // MARK: Stem and leaves

    /// 8 + 6 x min(level, 10); grows from nothing between levels 1 and 2.
    private var stemHeight: Double {
        if growth < 2 { return 20 * max(0, growth - 1) }
        return 8 + 6 * min(growth, 10)
    }

    private var stem: PlantStem { PlantStem(baseY: 72, height: stemHeight) }

    private func drawStem(_ context: inout GraphicsContext) {
        guard stemHeight > 0.5 else { return }
        context.stroke(stem.path(), with: .color(stemColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
    }

    /// min(level - 1, 8) leaves, in pairs up the stem, alternating left and right.
    private func drawLeaves(_ context: inout GraphicsContext) {
        for i in 0..<8 {
            let grown: Double = part(Double(i + 2))
            guard grown > 0 else { continue }
            let t: Double = 0.3 + 0.17 * Double(i / 2)
            let left: Bool = i % 2 == 0
            let color: Color = i % 2 == 0 ? PlantColors.lightLeaf : PlantColors.green
            drawLeaf(&context, at: stem.point(t), left: left, scale: grown, color: color)
        }
    }

    private func drawLeaf(_ context: inout GraphicsContext, at point: CGPoint, left: Bool, scale: Double, color: Color) {
        var layer = context
        layer.translateBy(x: point.x, y: point.y)
        layer.rotate(by: .degrees(left ? 215 : -35))
        layer.scaleBy(x: scale, y: scale)
        layer.fill(PlantShapes.leaf(), with: .color(color))
    }

    // MARK: Bud, flowers, companions and sparkles

    /// From level 5 a bud on top; from level 6 it opens into a flower.
    private func drawTop(_ context: inout GraphicsContext) {
        let top: CGPoint = stem.point(1)
        let bud: Double = part(5) * (1 - part(6))
        if bud > 0 {
            var layer = context
            layer.opacity = bud
            layer.fill(PlantShapes.circle(top, radius: 4.5), with: .color(ink.opacity(0.6)))
        }
        let flower: Double = part(6)
        if flower > 0 { drawFlower(&context, at: top, scale: flower) }
    }

    /// Level 8 adds a smaller flower on the left, level 10 a third on the right.
    private func drawSideFlowers(_ context: inout GraphicsContext) {
        drawSideFlower(&context, t: 0.72, dx: -15, dy: -8, grown: part(8))
        drawSideFlower(&context, t: 0.62, dx: 15, dy: -7, grown: part(10))
    }

    private func drawSideFlower(_ context: inout GraphicsContext, t: Double, dx: Double, dy: Double, grown: Double) {
        guard grown > 0 else { return }
        let from: CGPoint = stem.point(t)
        let to = CGPoint(x: from.x + dx * grown, y: from.y + dy * grown)
        var branch = Path()
        branch.move(to: from)
        branch.addQuadCurve(to: to, control: CGPoint(x: from.x + dx * 0.3, y: to.y))
        context.stroke(branch, with: .color(stemColor), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        drawFlower(&context, at: to, scale: 0.7 * grown)
    }

    private func drawFlower(_ context: inout GraphicsContext, at center: CGPoint, scale: Double) {
        var layer = context
        layer.translateBy(x: center.x, y: center.y)
        layer.scaleBy(x: scale, y: scale)
        for i in 0..<5 {
            var petal = layer
            petal.rotate(by: .degrees(Double(i) * 72))
            let shape = Path(ellipseIn: CGRect(x: -3.2, y: -10, width: 6.4, height: 8))
            petal.fill(shape, with: .color(Theme.tint(.plan)))
            petal.stroke(shape, with: .color(Theme.ink(.plan).opacity(0.45)), lineWidth: 0.7)
        }
        layer.fill(PlantShapes.circle(.zero, radius: 2.8), with: .color(ink.opacity(0.6)))
    }

    /// Level 11 and up: two small companion plants beside the pot, at 60% scale.
    private func drawCompanions(_ context: inout GraphicsContext) {
        let grown: Double = part(11)
        guard grown > 0 else { return }
        drawCompanion(&context, x: 13, grown: grown)
        drawCompanion(&context, x: 87, grown: grown)
    }

    private func drawCompanion(_ context: inout GraphicsContext, x: Double, grown: Double) {
        var layer = context
        layer.translateBy(x: x, y: 98)
        layer.scaleBy(x: 0.6 * grown, y: 0.6 * grown)
        let small = PlantStem(baseY: 0, height: 30, baseX: 0)
        layer.stroke(small.path(), with: .color(stemColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        drawLeaf(&layer, at: small.point(0.45), left: true, scale: 1, color: PlantColors.lightLeaf)
        drawLeaf(&layer, at: small.point(0.7), left: false, scale: 1, color: PlantColors.green)
    }

    /// Level 12 and up: tiny sparkles above.
    private func drawSparkles(_ context: inout GraphicsContext) {
        let grown: Double = part(12)
        guard grown > 0 else { return }
        var layer = context
        layer.opacity = grown
        for spot in [CGPoint(x: 24, y: 14), CGPoint(x: 77, y: 9), CGPoint(x: 66, y: 24)] {
            layer.fill(PlantShapes.sparkle(spot, radius: 4), with: .color(ink.opacity(0.8)))
        }
    }
}

/// A soft curve up from the pot.
struct PlantStem {
    let baseY: Double
    let height: Double
    var baseX: Double = 50

    private var start: CGPoint { CGPoint(x: baseX, y: baseY) }
    private var end: CGPoint { CGPoint(x: baseX, y: baseY - height) }
    private var control: CGPoint { CGPoint(x: baseX + 6, y: baseY - height / 2) }

    func path() -> Path {
        var p = Path()
        p.move(to: start)
        p.addQuadCurve(to: end, control: control)
        return p
    }

    /// The point `t` of the way up (0 at the pot, 1 at the top).
    func point(_ t: Double) -> CGPoint {
        let u: Double = 1 - t
        let x: Double = u * u * start.x + 2 * u * t * control.x + t * t * end.x
        let y: Double = u * u * start.y + 2 * u * t * control.y + t * t * end.y
        return CGPoint(x: x, y: y)
    }
}

enum PlantColors {
    static let green = Color(red: 0x4E / 255, green: 0x9A / 255, blue: 0x8F / 255)
    static let lightLeaf = Color(red: 0x6F / 255, green: 0xB3 / 255, blue: 0xA8 / 255)
    static let seed = Color(red: 0x8B / 255, green: 0x5E / 255, blue: 0x3C / 255)
}

enum PlantShapes {
    /// A rounded trapezoid: 44 wide at the top, 34 at the base, 22 high, its base at the box's bottom.
    static func pot() -> Path {
        var p = Path()
        let topLeft = CGPoint(x: 28, y: 76), topRight = CGPoint(x: 72, y: 76)
        let baseRight = CGPoint(x: 67, y: 98), baseLeft = CGPoint(x: 33, y: 98)
        p.move(to: CGPoint(x: 50, y: 76))
        p.addArc(tangent1End: topRight, tangent2End: baseRight, radius: 3)
        p.addArc(tangent1End: baseRight, tangent2End: baseLeft, radius: 3)
        p.addArc(tangent1End: baseLeft, tangent2End: topLeft, radius: 3)
        p.addArc(tangent1End: topLeft, tangent2End: topRight, radius: 3)
        p.closeSubpath()
        return p
    }

    /// A teardrop 14 long and 8 wide, from the origin along +x.
    static func leaf() -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: 14, y: 0), control: CGPoint(x: 5, y: -8))
        p.addQuadCurve(to: .zero, control: CGPoint(x: 5, y: 8))
        p.closeSubpath()
        return p
    }

    static func circle(_ center: CGPoint, radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    /// A four-point star.
    static func sparkle(_ c: CGPoint, radius r: Double) -> Path {
        var p = Path()
        let k: Double = r * 0.28
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + k, y: c.y - k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - k, y: c.y - k))
        p.closeSubpath()
        return p
    }
}
