import MerryCore
import SwiftUI

/// What stands on the village's square at New Year: the year in golden letters with light bulbs, the lucky pig on top,
/// and rockets on both sides. The middle of its foot is at zero.
enum NewYearSquare {
    private struct Digit {
        /// The middle line of the strokes, in a box 100 wide and 170 high.
        let line: Path
        let bulbs: [CGPoint]

        /// A closed line ends where it starts, so its bulbs stay away from that point.
        init(_ line: Path, bulbs count: Int, isClosed: Bool = false) {
            self.line = line
            bulbs = (0..<count).compactMap { index in
                let share = isClosed ? (Double(index) + 0.5) / Double(count) : Double(index) / Double(count - 1)
                return line.trimmedPath(from: 0, to: max(share, 0.001)).currentPoint
            }
        }
    }

    private static let digits = [
        Digit(
            .blob([(50, 0), (86, 30), (92, 85), (86, 140), (50, 170), (14, 140), (8, 85), (14, 30)]), bulbs: 16,
            isClosed: true),
        Digit(.line([(22, 36), (54, 2), (54, 168)]), bulbs: 9),
        Digit(
            Path { path in
                path.addPath(.curve([(10, 44), (22, 10), (52, 0), (84, 14), (88, 50), (66, 90), (10, 168)]))
                path.addLine(to: CGPoint(x: 92, y: 168))
            }, bulbs: 14),
        Digit(
            .curve([(12, 14), (50, 0), (86, 22), (76, 64), (48, 80), (80, 94), (90, 134), (56, 170), (10, 154)]),
            bulbs: 13),
        Digit(.line([(70, 168), (70, 2), (6, 116), (96, 116)]), bulbs: 15),
        Digit(
            .curve([(86, 2), (22, 2), (16, 74), (54, 66), (90, 96), (84, 146), (48, 170), (10, 154)]), bulbs: 13),
        Digit(
            .curve([
                (80, 6), (36, 30), (10, 100), (22, 154), (52, 170), (88, 148), (88, 104), (54, 84), (18, 106),
            ]), bulbs: 14),
        Digit(.line([(8, 2), (92, 2), (44, 168)]), bulbs: 11),
        Digit(
            .blob([
                (50, 80), (18, 58), (20, 18), (50, 0), (80, 18), (82, 58), (50, 80), (12, 106), (14, 152), (50, 170),
                (86, 152), (88, 106),
            ]), bulbs: 18, isClosed: true),
        Digit(
            .curve([(20, 164), (64, 140), (90, 70), (78, 16), (48, 0), (12, 22), (12, 66), (46, 86), (82, 64)]),
            bulbs: 14),
    ]

    private static func layout(_ year: Int) -> [(digit: Digit, origin: CGPoint)] {
        let numbers = String(year).compactMap(\.wholeNumberValue)
        return numbers.enumerated().map { place, number in
            let shift = CGFloat(place) - CGFloat(numbers.count - 1) / 2
            return (digits[number], CGPoint(x: shift * 141 - 50, y: -190))
        }
    }

    // MARK: Still parts

    static func draw(year: Int, in context: GraphicsContext) {
        let layout = layout(year)
        for (digit, origin) in layout {
            var local = context
            local.translateBy(x: origin.x, y: origin.y)
            draw(digit, in: local)
        }
        // The pig sits on the second digit, which is the zero until 2100.
        if let seat = layout.dropFirst().first?.origin {
            context.picture(at: CGPoint(x: seat.x + 50, y: seat.y - 72), size: 92) {
                CharmArt.draw(.luckyPig, variant: 0, isLit: true, in: $0)
                PartyHat.luckyPig.draw(in: $0)
            }
        }
        crate(in: place(338, 14, scale: 1.15, in: context))
        bottle(angle: -0.08, in: place(-338, 14, scale: 1.1, in: context))
        bottle(angle: 0.06, in: place(-300, 22, scale: 1.1, in: context))
    }

    private static func place(_ x: CGFloat, _ y: CGFloat, scale: CGFloat, in context: GraphicsContext)
        -> GraphicsContext
    {
        var local = context
        local.translateBy(x: x, y: y)
        local.scaleBy(x: scale, y: scale)
        return local
    }

    private static func draw(_ digit: Digit, in context: GraphicsContext) {
        context.fill(.oval(50, 190, 150, 24), with: .color(VillageArt.shadow))
        var snow = context
        snow.translateBy(x: 0, y: -8)
        snow.tube(digit.line, 41, Paint.snow, edge: 45)
        context.tube(digit.line, 40, Paint.amber.darker(0.15), edge: 44)
        var face = context
        face.translateBy(x: -1.5, y: -2)
        face.stroke(
            digit.line,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFE27A), Paint.gold, Paint.amber]), startPoint: CGPoint(x: 0, y: -10),
                endPoint: CGPoint(x: 90, y: 180)),
            style: StrokeStyle(lineWidth: 33, lineCap: .round, lineJoin: .round))
        for bulb in digit.bulbs { context.ball(bulb.x, bulb.y, 7, Color(hex: 0xA8501E), outline: 1.4) }
        context.fill(
            .blob([(-26, 196), (-10, 182), (18, 186), (46, 180), (80, 187), (108, 181), (128, 196), (50, 203)]),
            with: .color(Paint.snow))
    }

    /// A rocket on its stick, which starts at zero.
    private static func rocket(in context: GraphicsContext) {
        context.tube(.line([(0, 0), (0, -50)]), 2.4, Paint.cookie, edge: 4.6)
        context.picture(at: CGPoint(x: 0, y: -72), size: 74) {
            CharmArt.draw(.rocket, variant: 0, isLit: false, in: $0)
        }
    }

    /// An empty bottle with a rocket, ready for midnight.
    private static func bottle(angle: Double, in context: GraphicsContext) {
        context.fill(.oval(0, 0, 40, 10), with: .color(VillageArt.shadow))
        var stick = context
        stick.translateBy(x: 0, y: -20)
        stick.rotate(by: .radians(angle))
        rocket(in: stick)
        context.paint(
            .blob([(-10, 0), (-11, -22), (-5, -33), (-4.5, -48), (4.5, -48), (5, -33), (11, -22), (10, 0)]),
            Color(hex: 0x2F7D55))
        context.paint(.box(-8, -20, 16, 11, round: 1), Paint.warm, outline: 1)
        context.gloss(.box(-7, -31, 2.6, 9, round: 1.3), 0.6)
    }

    private static func crate(in context: GraphicsContext) {
        context.fill(.oval(0, 0, 110, 16), with: .color(VillageArt.shadow))
        for (x, angle) in [(-26.0, -0.2), (-9, -0.06), (8, 0.06), (25, 0.2)] {
            var stick = context
            stick.translateBy(x: x, y: -8)
            stick.rotate(by: .radians(angle))
            rocket(in: stick)
        }
        for y in [-44.0, -29, -14] { context.paint(.box(-42, y, 84, 14, round: 1.5), Paint.cookie) }
        for x in [-38.0, 30] { context.paint(.box(x, -46, 8, 47, round: 1), Paint.crust) }
        context.fill(.star(0, -21, outer: 9, inner: 4), with: .color(Paint.cranberry))
        context.ink(.line([(-40, -46), (40, -46)]), 5, Paint.snow)
    }

    // MARK: Moving parts

    private static let gold = Paint.gold.components
    private static let lit = Color(hex: 0xFFF6D8).components

    /// The light of the bulbs, which runs through each digit. `foot` is where the square is in the picture.
    static func addLights(year: Int, to batch: inout SpriteBatch, foot: CGPoint, unit: CGFloat, time: Double) {
        for (place, (digit, origin)) in layout(year).enumerated() {
            for (index, bulb) in digit.bulbs.enumerated() {
                let center = CGPoint(
                    x: foot.x + (origin.x + bulb.x) * unit, y: foot.y + (origin.y + bulb.y) * unit)
                let strength = 0.6 + 0.4 * sin(time * 1.7 - Double(index + place * 3) * 0.7)
                if strength > 0.4 { batch.sprites.append(.disc(at: center, radius: 6 * unit, color: lit)) }
                batch.sprites.append(.glow(at: center, radius: 22 * unit, color: gold, strength: strength))
            }
        }
    }
}
