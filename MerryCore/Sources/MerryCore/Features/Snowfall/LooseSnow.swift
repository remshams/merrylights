import CoreGraphics
import Foundation

/// The snow that comes off windows, and what flakes throw up when they land.
struct LooseSnow: Sendable {
    /// Enough for a wide window. More would cost too much to draw.
    static let most = 900

    var crumbs: [SnowCrumb] = []
    private var random: SeededRandom

    init(seed: UInt64) { random = SeededRandom(seed: seed) }

    /// True while something falls fast.
    var isFalling: Bool { crumbs.contains { $0.kind.isHeavy } }

    // MARK: Coming off a window

    /// Shakes snow off a window that turned around. The first turn only cracks the drift. The longer the shake goes on,
    /// the more comes off. `push` is the direction in which the snow flies.
    mutating func knock(_ drift: inout SnowDrift, push: CGVector) {
        let turns = drift.motion.turns
        removeFlakes(on: drift.ledge.window)
        if turns == 1 { crack(&drift) } else { for _ in 0...turns { breakLump(off: &drift, push: push) } }
        dust(off: &drift, share: 0.06 * Double(turns), push: push)
        if turns > 4 { drift.clearRemains() }
    }

    /// Drops the snow of a window that closed.
    mutating func release(_ drift: SnowDrift) {
        var drift = drift
        for _ in 0..<drift.heights.count / 8 { breakLump(off: &drift, push: .zero) }
        dust(off: &drift, share: 0.3, push: .zero)
    }

    private mutating func crack(_ drift: inout SnowDrift) {
        var column = 5
        while column < drift.heights.count - 4 {
            let spot = drift.surface(column)
            if drift.heights[column] > 3, drift.ledge.shows(spot.x) {
                _ = drift.take(0.9, from: column..<column + 1)
                splinter(3, from: spot, speed: 110, off: drift.ledge.window)
            }
            column += 8 + Int(random.unit * 9)
        }
    }

    private mutating func breakLump(off drift: inout SnowDrift, push: CGVector) {
        // A bare spot has nothing to give, so look in a few places.
        for _ in 0..<6 {
            let width = 3 + Int(random.unit * random.unit * 9)
            let start = Int(random.unit * Double(max(1, drift.heights.count - width)))
            let columns = start..<min(drift.heights.count, start + width)
            let spot = drift.surface((columns.lowerBound + columns.upperBound) / 2)
            let snow = columns.reduce(0) { $0 + drift.heights[$1] } * SnowDrift.columnWidth
            guard snow > 35, drift.ledge.shows(spot.x) else { continue }
            let radius = min(12, (drift.take(0.95, from: columns) / .pi).squareRoot() * 1.1)
            add(
                SnowCrumb(
                    kind: .lump, position: CGPoint(x: spot.x, y: spot.y - radius),
                    velocity: CGVector(
                        dx: push.dx * (90 + random.unit * 170), dy: push.dy * 60 - 90 - random.unit * 150),
                    radius: radius, angle: random.unit * 6, spin: (random.unit - 0.5) * 12, lifetime: 6,
                    window: drift.ledge.window, seed: Int(random.unit * 1000)))
            splinter(2 + Int(radius / 3), from: spot, speed: 140, off: drift.ledge.window)
            puff(at: spot, radius: radius)
            return
        }
    }

    private mutating func dust(off drift: inout SnowDrift, share: Double, push: CGVector) {
        for start in stride(from: 0, to: drift.heights.count, by: 5) {
            // Dry snow comes off in patches.
            let loose = min(1, share * (0.3 + 1.4 * random.unit))
            for column in start..<min(start + 5, drift.heights.count) {
                let spot = drift.surface(column)
                guard drift.ledge.shows(spot.x) else { continue }
                let grains = drift.take(loose, from: column..<column + 1) / 7
                // Rounds up or down at random, so that small amounts add up.
                for _ in 0..<Int(grains + random.unit) { add(grain(from: spot, push: push)) }
            }
        }
    }

    private mutating func grain(from spot: CGPoint, push: CGVector) -> SnowCrumb {
        let speed = 60 + random.unit * 260
        return SnowCrumb(
            kind: .dust, position: CGPoint(x: spot.x + random.unit * 6 - 3, y: spot.y - random.unit * 10),
            velocity: CGVector(
                dx: push.dx * speed + (random.unit - 0.5) * 90, dy: push.dy * speed * 0.6 - random.unit * 130),
            radius: 0.7 + random.unit * random.unit * 1.7, lifetime: 1.1 + random.unit * 1.7)
    }

    private mutating func splinter(_ count: Int, from spot: CGPoint, speed: Double, off window: Int?) {
        for _ in 0..<count {
            // Up, and to both sides.
            let angle = -.pi * (0.12 + 0.76 * random.unit)
            let pace = speed * (0.4 + random.unit)
            add(
                SnowCrumb(
                    kind: .splinter, position: CGPoint(x: spot.x, y: spot.y - 2),
                    velocity: CGVector(dx: cos(angle) * pace, dy: sin(angle) * pace),
                    radius: 0.9 + random.unit * 1.5, lifetime: 3, window: window))
        }
    }

    /// The cloud around a lump. A small one has none.
    private mutating func puff(at spot: CGPoint, radius: CGFloat) {
        guard radius > 5 else { return }
        add(
            SnowCrumb(
                kind: .mist, position: CGPoint(x: spot.x, y: spot.y - 4), velocity: CGVector(dx: 0, dy: -22),
                radius: radius * 2.6, lifetime: 0.5 + random.unit * 0.4))
    }

    // MARK: Swept off the ground

    /// Throws a share of the snow of some columns into the air. Each piece flies at a `velocity` of its own.
    mutating func fling(
        _ ground: inout SnowDrift, _ columns: Range<Int>, share: Double,
        _ velocity: (inout SeededRandom) -> CGVector
    ) {
        for start in stride(from: columns.lowerBound, to: columns.upperBound, by: 7) {
            let part = start..<min(columns.upperBound, start + 7)
            let spot = ground.surface((part.lowerBound + part.upperBound) / 2)
            burst(ground.take(share, from: part), at: spot, velocity)
        }
    }

    /// Turns so many square points of snow into lumps, with mist around the big ones and dust.
    mutating func burst(_ amount: Double, at spot: CGPoint, _ velocity: (inout SeededRandom) -> CGVector) {
        var left = amount
        while left > 50 {
            let part = min(left, 60 + 260 * random.unit)
            left -= part
            let radius = min(11, (part / .pi).squareRoot())
            add(
                SnowCrumb(
                    kind: .lump, position: spot, velocity: velocity(&random), radius: radius, angle: random.unit * 6,
                    spin: (random.unit - 0.5) * 12, lifetime: 6, window: SnowLedge.ground,
                    seed: Int(random.unit * 1000)))
            puff(at: spot, radius: radius)
        }
        // Rounds up or down at random, so that small amounts add up.
        for _ in 0..<min(14, Int(amount / 22 + random.unit)) {
            add(
                SnowCrumb(
                    kind: .dust,
                    position: CGPoint(x: spot.x + random.unit * 30 - 15, y: spot.y - random.unit * 8),
                    velocity: velocity(&random), radius: 0.7 + random.unit * random.unit * 1.8,
                    lifetime: 0.8 + random.unit * 1.3))
        }
    }

    private mutating func add(_ crumb: SnowCrumb) {
        if crumbs.count < Self.most { crumbs.append(crumb) }
    }

    // MARK: Landing

    /// A close flake lies on the drift for a moment and throws up a little dust. One far away is too small for that.
    mutating func land(_ flake: Snowflake, at spot: CGPoint, on window: Int) {
        guard flake.depth > 0.3 else { return }
        add(
            SnowCrumb(
                kind: .flake, position: CGPoint(x: spot.x, y: spot.y - flake.radius * 0.4),
                radius: flake.radius * 1.1, lifetime: 1.8, window: window))
        for side in [-1.0, 1] {
            add(
                SnowCrumb(
                    kind: .dust, position: spot,
                    velocity: CGVector(dx: side * (14 + random.unit * 18), dy: -34 - random.unit * 24),
                    radius: 0.6 + random.unit * 0.5, lifetime: 0.6))
        }
    }

    mutating func removeFlakes(on window: Int) {
        crumbs.removeAll { $0.kind == .flake && $0.window == window }
    }

    mutating func removeFlakes(on window: Int, in stretch: ClosedRange<CGFloat>) {
        crumbs.removeAll { $0.kind == .flake && $0.window == window && stretch.contains($0.position.x) }
    }

    /// Takes the flakes on a window along.
    mutating func follow(_ window: Int, by shift: CGVector) {
        // Most windows stand still, and there may be many crumbs.
        guard shift != .zero else { return }
        for index in crumbs.indices where crumbs[index].kind == .flake && crumbs[index].window == window {
            crumbs[index].position.x += shift.dx
            crumbs[index].position.y += shift.dy
        }
    }

    // MARK: Falling

    mutating func advance(by seconds: Double, weather: Weather, over drifts: inout [SnowDrift], bottom: CGFloat) {
        let old = crumbs
        crumbs = []
        for var crumb in old {
            let start = crumb.position.y
            crumb.advance(by: seconds, wind: weather.wind)
            if crumb.age >= crumb.lifetime || crumb.position.y > bottom + 20 { continue }
            if weather.settles, crumb.kind.isHeavy, settle(crumb, from: start, on: &drifts) { continue }
            crumbs.append(crumb)
        }
    }

    /// Makes a falling crumb part of the drift it just reached. Returns false while it is in the air.
    private mutating func settle(_ crumb: SnowCrumb, from start: CGFloat, on drifts: inout [SnowDrift]) -> Bool {
        guard crumb.velocity.dy > 0 else { return false }
        for index in drifts.indices where drifts[index].ledge.window != crumb.window {
            let ledge = drifts[index].ledge.y
            guard let height = drifts[index].height(at: crumb.position.x),
                crumb.position.y + crumb.radius / 2 >= ledge - height, start < ledge + 8
            else { continue }
            let amount = .pi * crumb.radius * crumb.radius / SnowDrift.columnWidth * 0.8
            guard crumb.kind == .lump else {
                drifts[index].settle(amount, at: crumb.position.x)
                return true
            }
            for offset in -2...2 {
                drifts[index].settle(
                    amount / 5, at: crumb.position.x + CGFloat(offset) * crumb.radius * 0.8, extra: SnowDrift.pile)
            }
            let spot = CGPoint(x: crumb.position.x, y: ledge - height)
            splinter(5, from: spot, speed: 150, off: nil)
            puff(at: spot, radius: crumb.radius)
            return true
        }
        return false
    }
}
