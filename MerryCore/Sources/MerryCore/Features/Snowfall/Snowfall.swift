import CoreGraphics
import Foundation

public struct Snowflake: Equatable, Sendable {
    public internal(set) var position: CGPoint
    /// 0 is far away, small and slow. 1 is close.
    public internal(set) var depth: Double
    /// How far it moved in the last step, for a trail that smooths the motion.
    public internal(set) var travel = CGVector.zero
    var sway: Double
    /// A clump that slid off a moved window. It falls fast and melts on the ground.
    public internal(set) var isClump = false

    public var radius: CGFloat { isClump ? 2.4 : 1 + depth * 2.1 }
}

/// What the weather does in one step.
public struct Weather: Equatable, Sendable {
    /// 0 is no snow, 1 a thick snowfall.
    public var amount: Double
    /// Sideways drift in points per second.
    public var wind: Double
    /// Flakes drift out of the pointer's way.
    public var pointer: CGPoint?
    public var settles: Bool

    public init(amount: Double, wind: Double = 0, pointer: CGPoint? = nil, settles: Bool = true) {
        self.amount = amount
        self.wind = wind
        self.pointer = pointer
        self.settles = settles
    }
}

/// The falling snow on one screen and the drifts it leaves behind.
public struct Snowfall: Sendable {
    /// Flakes per 10,000 square points at an amount of 1.
    private static let density = 2.6
    private static let pointerReach: CGFloat = 70
    private static let mostClumps = 70
    /// The ground is always the first drift.
    private static let ground = 0

    public let size: CGSize
    public private(set) var flakes: [Snowflake] = []
    public private(set) var drifts: [SnowDrift]
    private var random: SeededRandom
    private var time = 0.0
    private var squall = 0.0

    public init(size: CGSize, seed: UInt64) {
        self.size = size
        random = SeededRandom(seed: seed)
        drifts = [SnowDrift(ledge: .ground(size: size))]
    }

    public var isClear: Bool { flakes.isEmpty && drifts.allSatisfy(\.isEmpty) }

    /// True while a blizzard blows or snow falls off a window, which both move fast.
    public var isStormy: Bool { squall > 0 || flakes.contains(where: \.isClump) }

    /// A few seconds of blizzard, for example after the user shook the pointer.
    public mutating func startSquall() { squall = 1 }

    /// Updates where the windows are. Snow on a window that moved or closed falls off.
    public mutating func setLedges(_ ledges: [SnowLedge]) {
        var old = Dictionary(drifts.dropFirst().map { ($0.ledge.id, $0) }, uniquingKeysWith: { first, _ in first })
        var updated = [drifts[Self.ground]]
        for ledge in ledges {
            if let drift = old[ledge.id], drift.ledge == ledge {
                updated.append(drift)
                old[ledge.id] = nil
            } else {
                updated.append(SnowDrift(ledge: ledge))
            }
        }
        for drift in old.values { tumble(drift) }
        drifts = updated
    }

    private mutating func tumble(_ drift: SnowDrift) {
        for (index, point) in drift.surface.enumerated() where index.isMultiple(of: 2) && drift.heights[index] > 1.5 {
            guard flakes.count(where: \.isClump) < Self.mostClumps else { return }
            flakes.append(Snowflake(position: point, depth: 1, sway: random.unit * 6, isClump: true))
        }
    }

    public mutating func advance(by seconds: Double, weather: Weather) {
        let seconds = min(seconds, 0.2)
        time += seconds
        squall = max(0, squall - seconds / 7)
        let target = targetCount(weather)
        spawn(toward: target, seconds: seconds)

        var index = 0
        while index < flakes.count {
            flakes[index] = moved(flakes[index], by: seconds, weather: weather)
            if hasLanded(flakes[index], settles: weather.settles) {
                if flakes[index].isClump || flakes.count > target {
                    flakes.swapAt(index, flakes.count - 1)
                    flakes.removeLast()
                    continue
                }
                flakes[index] = newFlake(y: -6)
            }
            index += 1
        }
        // Settled snow lasts about twenty minutes, or a few seconds after the snow is turned off.
        let lifetime = weather.settles ? 1200.0 : 1.5
        let factor = exp(-seconds / lifetime)
        for index in drifts.indices { drifts[index].melt(by: factor) }
    }

    private func targetCount(_ weather: Weather) -> Int {
        let area = Double(size.width * size.height) / 10_000
        return Int(area * Self.density * min(1.6, weather.amount + squall * 1.2))
    }

    private mutating func spawn(toward target: Int, seconds: Double) {
        guard flakes.count < target else { return }
        // A new snowfall starts at the top and fills the screen over a few seconds.
        let perSecond = Double(target) / 6
        let wanted = perSecond * seconds
        let count = Int(wanted) + (random.unit < wanted - wanted.rounded(.down) ? 1 : 0)
        for _ in 0..<min(count, target - flakes.count) { flakes.append(newFlake(y: -6 - random.unit * 30)) }
    }

    private mutating func newFlake(y: Double) -> Snowflake {
        let depth = random.unit
        return Snowflake(
            position: CGPoint(x: random.unit * (size.width + 120) - 60, y: y), depth: depth * depth,
            sway: random.unit * 2 * .pi)
    }

    private func moved(_ flake: Snowflake, by seconds: Double, weather: Weather) -> Snowflake {
        var flake = flake
        let closeness = 0.4 + 0.6 * flake.depth
        let fall = flake.isClump ? 320 : (26 + 62 * flake.depth) * (1 + squall * 1.4)
        let wind = (weather.wind + squall * 260) * closeness
        let flutter = flake.isClump ? 0 : sin(time * 1.3 + flake.sway) * 14
        let start = flake.position
        flake.position.x += (wind + flutter) * seconds
        flake.position.y += fall * seconds
        if let pointer = weather.pointer {
            let offset = CGPoint(x: flake.position.x - pointer.x, y: flake.position.y - pointer.y)
            let distance = hypot(offset.x, offset.y)
            if distance > 0.5, distance < Self.pointerReach {
                let push = (1 - distance / Self.pointerReach) * 240 * seconds
                flake.position.x += offset.x / distance * push
                flake.position.y += offset.y / distance * push
            }
        }
        flake.travel = CGVector(dx: flake.position.x - start.x, dy: flake.position.y - start.y)
        // The wind carries flakes out on one side and new ones in on the other.
        let span = size.width + 120
        if flake.position.x > size.width + 60 { flake.position.x -= span }
        if flake.position.x < -60 { flake.position.x += span }
        return flake
    }

    /// Far flakes pass behind the windows. So does every third close one, or the ground below a window and the windows
    /// below other windows would stay bare.
    private func settlesOnWindow(_ flake: Snowflake, _ drift: Int) -> Bool {
        flake.depth > 0.22 && !(Int(flake.sway * 1000) + drift).isMultiple(of: 3)
    }

    private mutating func hasLanded(_ flake: Snowflake, settles: Bool) -> Bool {
        if flake.position.y > size.height + 4 { return true }
        guard settles, !flake.isClump else { return false }
        for index in drifts.indices where index == Self.ground || settlesOnWindow(flake, index) {
            guard let height = drifts[index].height(at: flake.position.x) else { continue }
            let ledge = drifts[index].ledge.y
            // Only a flake that has just come down to the snow lands. One that is further below passes behind.
            if flake.position.y >= ledge - height, flake.position.y - flake.travel.dy < ledge + 8 {
                drifts[index].settle(0.5 + CGFloat(flake.depth) * 0.9, at: flake.position.x)
                return true
            }
        }
        return false
    }
}
