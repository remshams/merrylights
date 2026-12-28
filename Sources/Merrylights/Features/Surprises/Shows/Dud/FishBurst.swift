import MerryCore
import SwiftUI

/// What was in the rocket after all: a fish of golden sparks. It lights up once and softly, and sinks (ADR 0005).
struct FishBurst {
    static let life = 5.0
    private static let gold = Color(hex: 0xFF9F1C).components
    private static let blush = Color(hex: 0xFF5A3C).components
    private static let ice = Color(hex: 0x2F86F0).components

    let center: CGPoint
    /// Half the length of the fish.
    let reach: CGFloat
    /// Seconds since the burst.
    let age: Double
    let isMirrored: Bool

    func add(to batch: inout SpriteBatch) {
        guard age > 0, age < Self.life else { return }
        let light = StageSet.ease(0, 0.5, at: age) * (1 - StageSet.ease(Self.life * 0.66, Self.life, at: age))
        batch.sprites.append(.glow(at: center, radius: reach * 1.6, color: Self.gold, strength: 0.45 * light))
        // Its body glows, so it is a fish and not a drawing of one.
        for (x, y, size) in [(0.55, 0.0, 0.5), (0.15, 0, 0.55), (-0.25, 0, 0.36), (-0.8, 0, 0.34)] {
            batch.sprites.append(
                .glow(
                    at: place(CGPoint(x: x, y: y), at: age), radius: reach * size, color: Self.gold,
                    strength: 0.5 * light))
        }
        rays(to: &batch)
        for line in Self.outline { add(line, Self.gold, light, thickness: 8.6, to: &batch) }
        for line in Self.scales { add(line, Self.blush, light, thickness: 6.4, to: &batch) }
        add(Self.eye, Self.ice, light, thickness: 5, to: &batch)
        add([Self.pupil, Self.pupil], Self.ice, light, thickness: 11, to: &batch)
        for bubble in 0..<3 { blow(bubble, light, to: &batch) }
    }

    /// Bubbles of sparks that rise from its mouth. Nobody told it that it is made of fire.
    private func blow(_ bubble: Int, _ light: Double, to batch: inout SpriteBatch) {
        let since = age - 1.15 - Double(bubble) * 0.42
        let life = 1.5
        guard since > 0, since < life else { return }
        let glow = light * StageSet.ease(0, 0.2, at: since) * (1 - StageSet.ease(life - 0.4, life, at: since))
        let radius = (0.05 + 0.012 * Double(bubble)) * StageSet.ease(0, 0.4, at: since)
        let middle = CGPoint(x: 1.08 + 0.05 * sin(since * 5 + Double(bubble)), y: 0.02 - 0.42 * since)
        let ring = (0...8).map { step -> CGPoint in
            let angle = Double(step) / 8 * 2 * .pi
            return place(CGPoint(x: middle.x + cos(angle) * radius, y: middle.y + sin(angle) * radius), at: age)
        }
        for (from, to) in zip(ring, ring.dropFirst()) {
            batch.sprites.append(
                .streak(
                    from: from, through: from.mixed(with: to, by: 0.5), to: to, thickness: 3.4, color: Self.ice,
                    opacity: glow))
        }
    }

    /// The sparks that didn't make it into the fish fly on and go out first.
    private func rays(to batch: inout SpriteBatch) {
        let life = 1.5
        guard age < life else { return }
        for ray in 0..<90 {
            let angle = scatter(ray, 911) * 2 * .pi
            let speed = reach * (0.9 + 0.9 * scatter(ray, 912))
            func spot(_ age: Double) -> CGPoint {
                let way = (1 - exp(-3 * age)) * speed
                return CGPoint(x: center.x + cos(angle) * way, y: center.y + sin(angle) * way + 60 * age * age)
            }
            let tail = max(0, age - 0.16)
            batch.sprites.append(
                .streak(
                    from: spot(tail), through: spot((tail + age) / 2), to: spot(age),
                    thickness: 2 + 1.5 * scatter(ray, 913), color: ray.isMultiple(of: 3) ? Self.blush : Self.gold,
                    opacity: 0.6 * StageSet.ease(0, 0.4, at: age) * (1 - StageSet.ease(0.5, life, at: age))))
        }
    }

    /// A line of sparks. Each one glows on the way to the next, and trails behind while it flies and when it sinks.
    private func add(
        _ line: [CGPoint], _ color: SIMD4<Float>, _ light: Double, thickness: CGFloat, to batch: inout SpriteBatch
    ) {
        let trail = min(age, 0.22 - 0.16 * StageSet.ease(0.5, 1.2, at: age))
        // The line breaks up into single sparks in the end.
        let joined = light * (1 - StageSet.ease(2.9, 3.7, at: age))
        for (index, spot) in line.enumerated() {
            // It draws itself from the middle to its ends.
            let start = 0.02 + 0.4 * min(1, hypot(spot.x, spot.y))
            let light = light * StageSet.ease(start, start + 0.4, at: age)
            let joined = joined * StageSet.ease(start, start + 0.4, at: age)
            // Then they fall, each at its own pace.
            func falling(_ age: Double) -> CGPoint {
                var point = place(spot, at: age)
                point.y += (0.1 + 0.3 * scatter(index, 914)) * pow(max(0, age - 2.9), 2) * reach
                return point
            }
            let head = falling(age)
            let glimmer = 0.85 + 0.15 * sin(age * 4 + Double(index) * 2.4)
            batch.sprites.append(
                .streak(
                    from: falling(age - trail), through: falling(age - trail / 2), to: head,
                    thickness: thickness, color: color, opacity: light * glimmer))
            guard joined > 0.01, index + 1 < line.count else { continue }
            let next = place(line[index + 1], at: age)
            batch.sprites.append(
                .streak(
                    from: head, through: head.mixed(with: next, by: 0.5), to: next, thickness: thickness * 0.8,
                    color: color, opacity: joined))
        }
    }

    private func place(_ spot: CGPoint, at age: Double) -> CGPoint {
        let out = 1 - exp(-3.4 * age)
        // It swims on the spot.
        let tail = max(0, -0.35 - spot.x)
        let wave = 0.02 * sin(age * 3.4 + spot.x * 2.4) * out
        let flick = 0.36 * tail * sin(age * 4.4) * StageSet.ease(0.6, 1.4, at: age)
        return CGPoint(
            x: center.x + (isMirrored ? -1 : 1) * (spot.x + abs(flick) * 0.6) * out * reach,
            y: center.y + (spot.y * out + wave + flick + 0.035 * age * age) * reach)
    }

    // The fish looks to the right, from -1 at its tail to 1 at its mouth.
    private static let outline: [[CGPoint]] = [
        along([
            (0.98, 0.02), (0.8, -0.26), (0.45, -0.45), (0.05, -0.43), (-0.3, -0.24), (-0.55, -0.07), (-0.8, -0.32),
            (-1, -0.42), (-0.9, -0.2), (-0.86, 0), (-0.9, 0.2), (-1, 0.42), (-0.8, 0.32), (-0.55, 0.07), (-0.3, 0.24),
            (0.05, 0.43), (0.45, 0.45), (0.8, 0.26), (0.98, 0.02),
        ]),
        along([(0.42, -0.46), (0.22, -0.62), (-0.08, -0.61), (-0.36, -0.42), (-0.3, -0.25)]),
        along([(0.9, 0.13), (0.78, 0.17), (0.7, 0.13)]),
    ]
    private static let scales: [[CGPoint]] = [
        (0.36, -0.2), (0.36, 0.16), (0.13, -0.26), (0.13, 0), (0.13, 0.26), (-0.11, -0.13), (-0.11, 0.13),
    ].map { x, y in along([(x + 0.05, y - 0.09), (x - 0.03, y), (x + 0.05, y + 0.09)]) }
    private static let pupil = CGPoint(x: 0.64, y: -0.14)
    private static let eye: [CGPoint] = (0...8).map { index in
        let angle = Double(index) / 8 * 2 * .pi
        return CGPoint(x: 0.62 + 0.08 * cos(angle), y: -0.14 + 0.08 * sin(angle))
    }

    /// Points on a soft line through the corners, evenly spread between two of them.
    private static func along(_ corners: [(CGFloat, CGFloat)]) -> [CGPoint] {
        func corner(_ index: Int) -> CGPoint {
            let (x, y) = corners[min(max(index, 0), corners.count - 1)]
            return CGPoint(x: x, y: y)
        }
        return (0..<corners.count - 1).flatMap { index in
            let (before, from, to, after) = (corner(index - 1), corner(index), corner(index + 1), corner(index + 2))
            let count = max(1, Int((hypot(to.x - from.x, to.y - from.y) / 0.075).rounded()))
            func spline(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ way: CGFloat) -> CGFloat {
                b + way / 2 * (c - a + way * (2 * a - 5 * b + 4 * c - d + way * (3 * (b - c) + d - a)))
            }
            return (0..<count).map { step in
                let way = CGFloat(step) / CGFloat(count)
                return CGPoint(
                    x: spline(before.x, from.x, to.x, after.x, way), y: spline(before.y, from.y, to.y, after.y, way))
            }
        } + [corner(corners.count - 1)]
    }
}
