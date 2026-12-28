import MerryCore
import SwiftUI

/// Champagne foam on its way out of the bottle.
enum Foam {
    /// A jet from the mouth of a bottle that gets weaker and dies down.
    struct Jet {
        let start: Double
        let end: Double
        /// Points per second at the start.
        let speed: Double
        /// The angle of the jet's cone, in radians.
        let spread: Double

        private static let life = 1.5
        private static let gravity = 1040.0

        func draw(from mouth: CGPoint, _ set: StageSet, in context: GraphicsContext) {
            guard set.time > start, set.time < end + Self.life else { return }
            let drops = set.emissions(rate: 210, life: Self.life).filter { $0.born > start && $0.born < end }
            var foam: [Cloud.Bubble] = []
            for (index, born, age) in drops {
                let spot = place(index, born: born, age: age, from: mouth)
                guard spot.y < set.ground + 10 else { continue }
                let left = 1 - StageSet.ease(0.7, Self.life, at: age)
                if index.isMultiple(of: 11) {
                    let droplet = Path.circle(spot.x + 12, spot.y - 8, 4.2 * left)
                    context.paint(droplet, Paint.gold.lighter(0.25), outline: 1)
                } else {
                    let growth = 13 * StageSet.ease(0, 0.6, at: age) * (0.45 + 0.7 * scatter(index, 34))
                    foam.append((spot.x, spot.y, (8 + growth) * left))
                }
            }
            Cloud.foam.draw(foam, in: context)
        }

        private func place(_ index: Int, born: Double, age: Double, from mouth: CGPoint) -> CGPoint {
            let strength = 1 - StageSet.progress(start, end, at: born)
            let push = speed * (0.3 + 0.7 * pow(strength, 0.6)) * (0.9 + 0.1 * sin(born * 17))
            // Most of it is one thick jet. Every fifth drop sprays out of it.
            let isSpray = index.isMultiple(of: 5)
            let angle = 0.06 * sin(born * 7) + (scatter(index, 31) - 0.5) * spread * (isSpray ? 1.7 : 0.75)
            let own = scatter(index, 33)
            let velocity = push * (isSpray ? 0.75 + 0.4 * own : 0.92 + 0.12 * own)
            return CGPoint(
                x: mouth.x + (scatter(index, 35) - 0.5) * 12 + sin(angle) * velocity * age,
                y: mouth.y + 6 - cos(angle) * velocity * age + Self.gravity / 2 * age * age)
        }
    }
}

extension Cloud {
    static let foam = Cloud(shade: Color(hex: 0xF2D9A0), body: Color(hex: 0xFFF7E2), shine: .white)
}
