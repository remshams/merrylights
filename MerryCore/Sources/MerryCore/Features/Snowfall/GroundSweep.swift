import CoreGraphics
import Foundation

/// The pointer clears the snow on the ground. A fast stroke along the ground pushes a wave of snow ahead. A fast dive
/// onto the ground makes a splash to both sides.
struct GroundSweep: Sendable {
    private enum Stroke {
        case along(from: CGFloat, to: CGFloat, speed: Double)
        case dive(at: CGFloat, speed: Double)
    }

    /// Where the pointer just cleared the ground.
    struct Trail {
        var columns: Range<Int>
        /// Seconds until the snow beside it lies still.
        fileprivate(set) var left = settling
        /// True for calm snow, which nothing throws around.
        let fades: Bool
    }

    /// This close to the ground, and anywhere below it, a stroke sweeps.
    static let reach: CGFloat = 80
    /// Only a stroke faster than this, in points per second, sweeps. Somebody who reaches for the Dock is slower.
    static let slowestStroke = 1800.0
    static let slowestDive = 2000.0
    /// Between two frames that come right after each other, a twitch would look fast.
    private static let shortestStep: CGFloat = 15
    /// A dive goes off this far above the ground, about where the snow starts.
    private static let surface: CGFloat = 20
    /// Nobody saw where the pointer went in a longer frame, which follows a break.
    private static let longestFrame = 0.15
    /// A stroke that starts this close to a side of the screen takes the corner along.
    private static let corner: CGFloat = 180
    /// A stroke that goes on this close to a wave pushes that wave.
    private static let nearby: CGFloat = 260
    fileprivate static let settling = 1.2

    private(set) var waves: [SnowWave] = []
    private var splashes: [SnowSplash] = []
    private(set) var trails: [Trail] = []
    private var pointer: CGPoint?

    /// True while swept snow moves, which needs many frames. Calm snow only fades.
    var isMoving: Bool { trails.contains { !$0.fades } }

    /// Call it when the ground changes its size. Its columns and the pointer's coordinates are others then.
    mutating func startOver() {
        trails = []
        pointer = nil
    }

    /// `pointer` is in the coordinates of the ground. Nil means that it is on another screen.
    mutating func advance(
        by seconds: Double, pointer: CGPoint?, isCalm: Bool, over ground: inout SnowDrift, into loose: inout LooseSnow
    ) {
        let stroke = stroke(to: pointer, after: seconds, above: ground.ledge.y)
        self.pointer = pointer
        if isCalm {
            (waves, splashes) = ([], [])
            if let stroke { fade(stroke, on: ground) }
        } else {
            var pushed: Int?
            switch stroke {
            case .along(let start, let end, let speed):
                pushed = push(from: start, to: end, speed: speed, over: &ground, into: &loose)
            case .dive(let x, let speed): dive(at: x, speed: speed, onto: ground)
            case nil: break
            }
            runWaves(by: seconds, except: pushed, over: &ground, into: &loose)
            runSplashes(by: seconds, over: &ground, into: &loose)
        }
        settle(&ground, by: seconds)
    }

    private func stroke(to end: CGPoint?, after seconds: Double, above ground: CGFloat) -> Stroke? {
        guard let start = pointer, let end, seconds > 0, seconds < Self.longestFrame,
            hypot(end.x - start.x, end.y - start.y) > Self.shortestStep
        else { return nil }
        let speed = CGVector(dx: (end.x - start.x) / seconds, dy: (end.y - start.y) / seconds)
        if max(start.y, end.y) > ground - Self.reach, abs(speed.dx) > max(Self.slowestStroke, abs(speed.dy)) {
            return .along(from: start.x, to: end.x, speed: speed.dx)
        }
        let surface = ground - Self.surface
        if start.y < surface, end.y >= surface, speed.dy > Self.slowestDive { return .dive(at: end.x, speed: speed.dy) }
        return nil
    }

    /// Each stroke leaves a trail of its own, which grows as long as the stroke goes on.
    private mutating func note(_ columns: Range<Int>, fades: Bool = false) {
        guard let index = trails.firstIndex(where: { $0.fades == fades && $0.columns.overlaps(columns) }) else {
            return trails.append(Trail(columns: columns, fades: fades))
        }
        let old = trails[index].columns
        trails[index] = Trail(
            columns: min(old.lowerBound, columns.lowerBound)..<max(old.upperBound, columns.upperBound), fades: fades)
    }

    // MARK: Strokes

    private mutating func fade(_ stroke: Stroke, on ground: SnowDrift) {
        let columns =
            switch stroke {
            case .along(let start, let end, _): ground.columns(from: start, to: end)
            case .dive(let x, let speed):
                ground.columns(from: x - SnowSplash.reach(of: speed), to: x + SnowSplash.reach(of: speed))
            }
        if ground.isDeep(in: columns) { note(columns, fades: true) }
    }

    /// Returns the wave that the pointer pushes itself in this frame.
    private mutating func push(
        from start: CGFloat, to end: CGFloat, speed: Double, over ground: inout SnowDrift, into loose: inout LooseSnow
    ) -> Int? {
        let side = speed > 0 ? 1.0 : -1.0
        if let index = waves.firstIndex(where: { $0.side == side && abs($0.x - start) < Self.nearby }) {
            // A wave may run ahead of the pointer, but never falls behind it.
            guard (end - waves[index].x) * side > 0 else { return nil }
            waves[index].speed = speed
            note(waves[index].gather(to: end, from: &ground, into: &loose))
            return index
        }
        let edge = side > 0 ? 0 : ground.ledge.right
        let origin = abs(start - edge) < Self.corner ? edge : start
        guard ground.isDeep(in: ground.columns(from: origin, to: end)) else { return nil }
        waves.append(SnowWave(x: origin, speed: speed))
        note(waves[waves.count - 1].gather(to: end, from: &ground, into: &loose))
        return waves.count - 1
    }

    private mutating func dive(at x: CGFloat, speed: Double, onto ground: SnowDrift) {
        let reach = SnowSplash.reach(of: speed)
        guard ground.isDeep(in: ground.columns(from: x - reach, to: x + reach)) else { return }
        for side in [-1.0, 1] { splashes.append(SnowSplash(x: x, side: side, reach: reach)) }
    }

    // MARK: What goes on by itself

    private mutating func runWaves(
        by seconds: Double, except pushed: Int?, over ground: inout SnowDrift, into loose: inout LooseSnow
    ) {
        for index in waves.indices {
            if index != pushed { note(waves[index].run(by: seconds, over: &ground, into: &loose)) }
            waves[index].spray(for: seconds, over: ground, into: &loose)
        }
        waves.removeAll(where: \.isOver)
    }

    private mutating func runSplashes(by seconds: Double, over ground: inout SnowDrift, into loose: inout LooseSnow) {
        for index in splashes.indices { note(splashes[index].run(by: seconds, over: &ground, into: &loose)) }
        splashes.removeAll(where: \.isOver)
    }

    private mutating func settle(_ ground: inout SnowDrift, by seconds: Double) {
        for index in trails.indices {
            let columns = trails[index].columns
            if trails[index].fades { ground.melt(by: exp(-seconds / 0.25), in: columns) }
            ground.slump(min(0.5, seconds * 4.5), around: columns)
            trails[index].left -= seconds
        }
        trails.removeAll { $0.left <= 0 }
    }
}

/// A ridge of snow that the pointer pushes along the ground. It gathers what lies in its way, rolls on by itself when
/// the pointer stops, and breaks at the side of the screen.
struct SnowWave: Sendable {
    /// Below this speed it breaks.
    private static let slowest = 260.0
    /// The ridge from its back to its front, as parts of the crest. `x` is at `back`.
    private static let shape = [
        0.04, 0.12, 0.25, 0.42, 0.6, 0.77, 0.9, 0.98, 1, 0.97, 0.9, 0.8, 0.69, 0.58, 0.47, 0.37, 0.28, 0.2, 0.13, 0.07,
        0.03,
    ]
    private static let back = 5
    private static let highest = 52.0

    private(set) var x: CGFloat
    /// In points per second, below zero to the left.
    var speed: Double
    /// The snow it carries, in square points.
    private(set) var load = 0.0
    private(set) var isOver = false

    init(x: CGFloat, speed: Double) {
        self.x = x
        self.speed = speed
    }

    var side: Double { speed > 0 ? 1 : -1 }

    private var crest: CGFloat { min(Self.highest, load.squareRoot() * 0.94) }

    /// Moves to `end` and takes the snow on the way. Returns the columns it passed.
    mutating func gather(to end: CGFloat, from ground: inout SnowDrift, into loose: inout LooseSnow) -> Range<Int> {
        let columns = ground.columns(from: x, to: end)
        loose.removeFlakes(on: ground.ledge.window, in: min(x, end)...max(x, end))
        load += ground.take(1, from: columns)
        x = end
        return columns
    }

    /// Rolls on without the pointer.
    mutating func run(by seconds: Double, over ground: inout SnowDrift, into loose: inout LooseSnow) -> Range<Int> {
        let columns = gather(to: x + speed * seconds, from: &ground, into: &loose)
        speed *= exp(-seconds / 0.42)
        return columns
    }

    /// Loses snow off its crest, and all of it at the end.
    mutating func spray(for seconds: Double, over ground: SnowDrift, into loose: inout LooseSnow) {
        let (ledge, side, pace) = (ground.ledge, side, abs(speed))
        let isAtSide = side > 0 ? x >= ledge.right : x <= ledge.left
        let spot = CGPoint(x: min(ledge.right, max(ledge.left, x + side * 22)), y: ledge.y - crest * 0.8)
        guard isAtSide || pace < Self.slowest else {
            let lost = load * min(0.5, (1.5 + load / 2500) * seconds)
            load -= lost
            let lift = 100 + 420 * min(1, pace / 2000)
            loose.burst(lost, at: spot) { random in
                CGVector(dx: side * pace * (0.25 + 0.8 * random.unit), dy: -lift * (0.3 + 0.7 * random.unit))
            }
            return
        }
        isOver = true
        for part in 0..<7 {
            let place = CGFloat(part)
            let start = CGPoint(x: spot.x + side * place * (isAtSide ? -5 : 9), y: spot.y + place * 3)
            loose.burst(load / 7, at: start) { random in
                // At the side of the screen, it splashes up and back.
                isAtSide
                    ? CGVector(dx: -side * 420 * random.unit * random.unit, dy: -160 - 560 * random.unit)
                    : CGVector(dx: side * (60 + 420 * random.unit), dy: -90 - 330 * random.unit)
            }
        }
    }

    /// Adds the ridge to the snow that lies there.
    func raise(_ ground: inout SnowDrift) {
        let first = ground.column(at: x)
        for (place, part) in Self.shape.enumerated() {
            ground.raise(first + Int(side) * (place - Self.back), to: crest * part)
        }
    }
}

/// One side of what a dive throws up. It runs along the ground and gets weaker.
struct SnowSplash: Sendable {
    private var x: CGFloat
    private let side: Double
    private let reach: CGFloat
    private var run: CGFloat = 0
    private var speed = 1500.0

    init(x: CGFloat, side: Double, reach: CGFloat) {
        self.x = x
        self.side = side
        self.reach = reach
    }

    /// How far it gets to each side after a dive this fast.
    static func reach(of speed: Double) -> CGFloat { 300 + 500 * min(1, speed / 3500) }

    var isOver: Bool { run >= reach }

    /// Returns the columns it passed.
    mutating func run(by seconds: Double, over ground: inout SnowDrift, into loose: inout LooseSnow) -> Range<Int> {
        let left = 1 - run / reach
        let end = x + side * speed * seconds
        let columns = ground.columns(from: x, to: end)
        loose.removeFlakes(on: ground.ledge.window, in: min(x, end)...max(x, end))
        loose.fling(&ground, columns, share: min(1, left * 2.2)) { [side] random in
            CGVector(
                dx: side * (40 + 160 * random.unit), dy: -(90 + 640 * left) * (0.35 + 0.65 * random.unit))
        }
        run += speed * seconds
        x = end
        speed *= exp(-seconds / 0.9)
        return columns
    }
}
