import MerryCore
import SwiftUI

/// What stands on the village's square at New Year: the year in golden letters with light bulbs, the lucky pig on top,
/// and rockets on both sides. The middle of its foot is at zero.
enum NewYearSquare {
    private struct Digit {
        /// The middle line of the strokes, see `DigitLine`.
        let line: Path
        let bulbs: [CGPoint]

        /// A closed line ends where it starts, so its bulbs stay away from that point.
        init(_ line: Path, bulbs count: Int, isClosed: Bool) {
            self.line = line
            bulbs = (0..<count).compactMap { index in
                let share = isClosed ? (Double(index) + 0.5) / Double(count) : Double(index) / Double(count - 1)
                return line.trimmedPath(from: 0, to: max(share, 0.001)).currentPoint
            }
        }
    }

    /// How many bulbs each digit from 0 to 9 has. The lines of 0 and 8 are closed.
    private static let digits = zip(DigitLine.all, [16, 9, 14, 13, 15, 13, 14, 11, 18, 14]).enumerated().map {
        Digit($1.0, bulbs: $1.1, isClosed: [0, 8].contains($0))
    }

    private static func layout(_ year: Int) -> [(digit: Digit, origin: CGPoint)] {
        let numbers = DigitLine.digits(of: year)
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
