import MerryCore
import SwiftUI

/// Sparks from a tube, drawn as sprites behind the garland. Many short lives overlap, so the light of a jet stays even
/// (ADR 0005). It swells and dies down once.
struct SparkJet {
    let start: Double
    let end: Double
    /// Sparks a second.
    let rate: Double
    /// Seconds until the jet has its full power.
    let swells: Double
    /// Seconds in which it dies down.
    let fades: Double
    /// Seconds until a spark is out.
    let life: Double
    /// Points per second.
    let speed: CGFloat
    /// The angle of the cone in radians.
    let spread: Double
    /// How long the trail of a spark glows, in seconds.
    let trail: Double
    /// The thickness of the widest sparks.
    var thickness: CGFloat = 1.7
    /// How bright a spark is, from 0 to 1. Many faint sparks give a steadier light than a few bright ones.
    let light: Double
    /// Points per second, gained in each second.
    let gravity: CGFloat
    /// Separates the sparks of one jet from those of another.
    let salt: Int
    /// The colors that the sparks take turns with.
    let colors: [SIMD4<Float>]

    static let gold = Paint.gold.components
    static let silver = Paint.warm.components

    /// Adds the sparks that fly at the moment of `set`. `nozzle` is the mouth of the tube at a moment and the direction
    /// in which it points in radians, where 0 is to the right. Both are those of a show that runs left to right, because
    /// sprites have no `mirrored` context.
    func add(_ set: StageSet, to batch: inout SpriteBatch, nozzle: (Double) -> (point: CGPoint, angle: Double)) {
        guard set.time > start, set.time < end + life else { return }
        for (index, born, age) in set.emissions(rate: rate, life: life) where born > start && born < end {
            let power = StageSet.ease(start, start + swells, at: born) * (1 - StageSet.ease(end - fades, end, at: born))
            let (mouth, heading) = nozzle(born)
            let point = CGPoint(x: set.x(mouth.x), y: mouth.y)
            let direction = set.isMirrored ? .pi - heading : heading
            // More of them in the middle, so the cone has a soft edge.
            let aside = 2 * Self.even(index, over: 17, salt) - 1
            let angle = direction + aside * (0.35 + 0.65 * abs(aside)) * spread
            let push = speed * (0.2 + 0.8 * power) * (0.72 + 0.4 * Self.even(index, over: 7, salt + 2))
            func spot(_ age: Double) -> CGPoint {
                CGPoint(
                    x: point.x + cos(angle) * push * age,
                    y: point.y + sin(angle) * push * age + gravity / 2 * age * age)
            }
            let own = life * (0.65 + 0.35 * scatter(index, salt + 3)) * (0.4 + 0.6 * power)
            guard age < own else { continue }
            let left = 1 - StageSet.ease(0.55, 1, at: age / own)
            let tail = max(0, age - trail)
            batch.sprites.append(
                .streak(
                    from: spot(tail), through: spot((tail + age) / 2), to: spot(age),
                    thickness: thickness * (0.55 + 0.45 * scatter(index, salt + 4)),
                    color: colors[index % colors.count],
                    opacity: light * left * (0.5 + 0.5 * power)))
        }
    }

    /// A random number from 0 to 1 for a spark. Pure chance would let sparks bunch up, and a part of the sky would flicker.
    /// So of `count` sparks in a row, each one gets a different part of the range.
    static func even(_ index: Int, over count: Int, _ salt: Int) -> Double {
        (Double(index * 5 % count) + scatter(index, salt)) / Double(count)
    }
}
