import MerryCore
import SwiftUI

/// The sparks behind the box: its fountains, its wheel and its last rocket.
extension LongFuseShow {
    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        let gravity: CGFloat = 760
        let speed = (2 * gravity * min(set.size.height * 0.62, 640)).squareRoot()
        for side in [-1.0, 1] {
            let jet = SparkJet(
                start: bursts + 0.1, end: drops + 0.1, rate: 1000, swells: 0.5, fades: 0.9, life: 2,
                speed: speed, spread: 0.34, trail: 0.22, thickness: 1.8, light: 0.6, gravity: gravity,
                salt: side < 0 ? 840 : 850,
                colors: side < 0 ? [SparkJet.gold, pink, rose, pink] : [SparkJet.gold, green, mint, green])
            jet.add(set, to: &batch) { _ in
                let mouth = tube(side, set)
                return (CGPoint(x: mouth.x, y: mouth.y - 40), -.pi / 2 + side * lean)
            }
        }
        // All at once, once.
        SparkJet(
            start: bursts, end: bursts + 0.3, rate: 700, swells: 0.05, fades: 0.1, life: 1.1,
            speed: speed, spread: 0.8, trail: 0.2, light: 0.7, gravity: gravity, salt: 830,
            colors: [SparkJet.gold, SparkJet.silver]
        ).add(set, to: &batch) { _ in (CGPoint(x: boxX(set), y: boxTop(set)), -.pi / 2) }
        flare(set, to: &batch)
        // The tubes of the wheel would light up a place each time they pass, and it rolls fast. So the sparks leave the
        // whole rim, evenly spread, and its light is steady (ADR 0005).
        let rate = 1800.0
        SparkJet(
            start: boards - 0.15, end: crashes, rate: rate, swells: 0.4, fades: 0.2, life: 0.75, speed: 400,
            spread: 0.2,
            trail: 0.26, thickness: 1.9, light: 0.36, gravity: 260, salt: 860,
            colors: [SparkJet.gold, orange, blue]
        ).add(set, to: &batch) { time in
            let center = wheel(at: time, set).center
            let angle = SparkJet.even(Int((time * rate).rounded()), over: 23, 867) * 2 * .pi
            return (
                CGPoint(
                    x: center.x + cos(angle) * FuseCrate.wheelRadius, y: center.y + sin(angle) * FuseCrate.wheelRadius),
                angle + .pi / 2
            )
        }
    }

    /// What the last rocket has in it.
    static let finale = Fireworks.Rocket(x: 0.5, seed: 30, scale: 1.5)

    /// Where the last rocket is after the bang, from the box up to where it bursts.
    static func escaping(at time: Double, _ set: StageSet) -> (place: CGPoint, angle: Double) {
        let peak = Fireworks.peak(of: finale, in: set.size)
        let way = 1 - pow(1 - StageSet.progress(bang, blooms, at: time), 1.8)
        let from = CGPoint(x: boxX(set), y: boxTop(set))
        // It wriggles, because nobody planned this.
        return (
            CGPoint(
                x: from.x + (set.x(peak.x) - from.x) * way + 26 * sin(way * 9) * (1 - way),
                y: from.y + (peak.y - from.y) * way),
            0.3 * cos(way * 9) * (1 - way)
        )
    }

    /// The fire of the last rocket, and its burst.
    private static func flare(_ set: StageSet, to batch: inout SpriteBatch) {
        SparkJet(
            start: bang, end: blooms, rate: 600, swells: 0.1, fades: 0.2, life: 0.6, speed: 260, spread: 0.4,
            trail: 0.14, light: 0.6, gravity: 160, salt: 890, colors: [SparkJet.gold, orange]
        ).add(set, to: &batch) { (escaping(at: $0, set).place, .pi / 2) }
        // It has climbed already, so only the burst is left to do.
        guard set.time > blooms else { return }
        let first = batch.sprites.count
        Fireworks.add(finale, age: Fireworks.rise + set.time - blooms, size: set.size, to: &batch)
        // The last sparks go out with the show.
        let left = 1 - set.ease(set.duration - 0.8, set.duration)
        for index in first..<batch.sprites.count { batch.sprites[index] = batch.sprites[index].faded(to: left) }
    }

    private static let pink = Color(hex: 0xFF3D96).components
    private static let rose = Color(hex: 0xFF86B8).components
    private static let mint = Color(hex: 0x74DDA0).components
    private static let green = Color(hex: 0x12B565).components
    private static let blue = Color(hex: 0x2F86F0).components
    private static let orange = Color(hex: 0xFF8A1E).components

    /// How far the fountains lean to the side, in radians.
    static let lean = 0.26

    /// Where the tube of a fountain stands in the box.
    static func tube(_ side: Double, _ set: StageSet) -> CGPoint {
        let up = set.ease(bursts, bursts + 0.25) * (1 - set.ease(crashes, crashes + 0.18))
        return CGPoint(x: boxX(set) + side * 56, y: boxTop(set) + 60 * (1 - up))
    }
}
