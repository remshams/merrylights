import MerryCore
import SwiftUI

/// Rockets that rise and burst. They have no state and no timetable, so whoever lights them decides when, where and how
/// many, and passes the age of each rocket.
///
/// All light in the sky together may flare up at most twice a second (ADR 0005). One rocket flares up once, when it
/// bursts. So let rockets burst together or at least half a second apart, and check the timetable and the drawn light
/// with `SkyFlashes` in the tests.
enum Fireworks {
    struct Rocket {
        /// Where it bursts, as a fraction of the width of the sky.
        let x: CGFloat
        /// Picks the color, the shape and the height, from 0 up. Neighboring numbers differ in color.
        let seed: Int
        /// The size of the burst. At 1 its radius is about a quarter of the height of a common screen.
        let scale: Double
    }

    /// Seconds from the launch to the burst.
    static let rise = 1.8
    /// Seconds from the launch until the last spark is out.
    static let life = rise + max(Shape.ball.life, Shape.willow.life)
    /// Seconds from the launch until the air has stopped the sparks and they only sink.
    static let sinking = rise + 0.8

    /// Draws a rocket that was launched `age` seconds ago from the lower edge of the sky.
    static func add(_ rocket: Rocket, age: Double, size: CGSize, to batch: inout SpriteBatch) {
        guard age > 0, age < life else { return }
        let peak = CGPoint(x: size.width * rocket.x, y: size.height * (0.17 + 0.2 * scatter(rocket.seed, 701)))
        climb(to: peak, seed: rocket.seed, age: age, size: size, to: &batch)
        guard age > rise else { return }
        let reach = min(size.width, size.height * 1.6) * 0.15 * rocket.scale
        Burst(center: peak, reach: reach, seed: rocket.seed, age: age - rise).add(to: &batch)
    }

    /// Where a rocket is `age` seconds after its launch, on its way to `peak`.
    static func climb(to peak: CGPoint, seed: Int, at age: Double, size: CGSize) -> CGPoint {
        let left = 1 - StageSet.progress(0, rise, at: age)
        let lean = (scatter(seed, 703) - 0.5) * size.width * 0.06
        return CGPoint(x: peak.x + lean * left, y: peak.y + (size.height + 20 - peak.y) * pow(left, 1.7))
    }

    /// The trail of a rocket on its way to `peak`, which it reaches after `rise` seconds. `seed` picks its curve.
    static func climb(to peak: CGPoint, seed: Int, age: Double, size: CGSize, to batch: inout SpriteBatch) {
        let fade = 1 - StageSet.progress(rise - 0.15, rise + 0.35, at: age)
        guard age > 0, fade > 0 else { return }
        func place(_ time: Double) -> CGPoint { climb(to: peak, seed: seed, at: time, size: size) }
        batch.sprites.append(
            .streak(
                from: place(age - 0.36), through: place(age - 0.18), to: place(age), thickness: 2.6,
                color: Burst.gold, opacity: 0.9 * fade))
    }
}

/// What the sparks of a burst do. Times are in seconds.
private enum Shape {
    /// A colored ball with a gold heart.
    case ball
    /// Long gold trails with colored tips that sink slowly.
    case willow

    var life: Double { self == .ball ? 4.2 : 4.8 }
    /// When the first glint lights up.
    var glints: Double { self == .ball ? 1.6 : 2.4 }
    /// How soon the air stops a spark.
    var drag: Double { self == .ball ? 1.6 : 1.5 }
    /// How far a spark sinks each second in the end, as a fraction of the burst's reach.
    var fall: Double { self == .ball ? 0.16 : 0.28 }
}

/// The sparks of one rocket at a moment.
private struct Burst {
    static let gold = Color(hex: 0xFFC247).components
    private static let glintColor = Color(hex: 0xFFE9A8).components
    private static let colors = [0xFF3B57, 0x4FA8FF, 0x2FD67B, 0xFF6FB5, 0xB67BFF, 0x3FD0C0].map {
        Color(hex: $0).components
    }

    let center: CGPoint
    let reach: CGFloat
    let seed: Int
    /// Seconds since the rocket burst.
    let age: Double

    private var shape: Shape { (seed % 5).isMultiple(of: 2) ? .willow : .ball }

    /// Softly in, so that it isn't a white flash, and slowly out.
    private var light: Double {
        StageSet.ease(0, 0.5, at: age) * (1 - StageSet.ease(shape.life * 0.35, shape.life, at: age))
    }

    func add(to batch: inout SpriteBatch) {
        let light = light
        let color = Self.colors[seed % Self.colors.count]
        let shine = shape == .ball ? color : Self.gold
        batch.sprites.append(.glow(at: center, radius: reach * 1.3, color: shine, strength: 0.22 * light))
        switch shape {
        case .willow:
            addSparks(72, trail: 1.5, thickness: 1.9, color: Self.gold, light: light, to: &batch)
            let tips = light * StageSet.ease(0.3, 1, at: age)
            addSparks(72, trail: 0.16, thickness: 3, color: color, light: tips, to: &batch)
        case .ball:
            addSparks(96, trail: 0.8, thickness: 2.5, color: color, light: light, to: &batch)
            addSparks(30, spread: 0.5, trail: 0.8, thickness: 2.1, color: Self.gold, light: light, to: &batch)
        }
        addGlints(to: &batch)
    }

    /// `trail` is how long a spark's trail glows, in seconds.
    private func addSparks(
        _ count: Int, spread: Double = 1, trail: Double, thickness: CGFloat, color: SIMD4<Float>, light: Double,
        to batch: inout SpriteBatch
    ) {
        guard light > 0.01 else { return }
        // A trail starts at the burst.
        let trail = min(trail, age)
        // The same for every spark, so it isn't worked out for each of them. The air stops a spark early,
        // so the middle of its path is older than the middle of its time.
        let (tail, middle, head) = (flight(age - trail), flight(age - trail * 0.6), flight(age))
        for index in 0..<count {
            let way = direction(index, of: count)
            let glimmer = 0.8 + 0.2 * sin(age * 5 + Double(index) * 2.4)
            batch.sprites.append(
                .streak(
                    from: place(way, spread, tail), through: place(way, spread, middle),
                    to: place(way, spread, head), thickness: thickness, color: color, opacity: light * glimmer))
        }
    }

    /// Small stars that light up once each where sparks go out.
    private func addGlints(to batch: inout SpriteBatch) {
        let now = flight(age)
        let count = 16
        for index in 0..<count {
            let progress = (age - shape.glints - 1.4 * scatter(index + seed, 730)) / 0.9
            guard progress > 0, progress < 1 else { continue }
            let light = sin(progress * .pi)
            let spot = place(direction(index, of: count), 1, now)
            var color = Self.glintColor
            color.w = Float(light)
            batch.sprites += [
                .glow(at: spot, radius: 16, color: Self.gold, strength: 0.6 * light),
                .sparkle(at: spot, outer: 5 + 6 * light, inner: 1.8, color: color),
            ]
        }
    }

    /// Evenly spread over a ball that is seen from the side.
    private func direction(_ index: Int, of count: Int) -> CGVector {
        let height = 1 - 2 * (Double(index) + 0.5) / Double(count)
        // The golden angle never lines sparks up.
        let angle = Double(index) * 2.39996 + Double(seed)
        return CGVector(
            dx: (1 - height * height).squareRoot() * (0.94 + 0.12 * scatter(index + seed, 711)) * cos(angle),
            dy: height)
    }

    /// How far a spark is out, from 0 to 1, and how far it sank, both as fractions of the reach.
    private func flight(_ time: Double) -> (out: CGFloat, sunk: CGFloat) {
        let out = 1 - exp(-shape.drag * time)
        return (out, shape.fall * (time - out / shape.drag))
    }

    private func place(_ way: CGVector, _ spread: Double, _ flight: (out: CGFloat, sunk: CGFloat)) -> CGPoint {
        CGPoint(
            x: center.x + way.dx * spread * flight.out * reach,
            y: center.y + (way.dy * spread * flight.out + flight.sunk) * reach)
    }
}
