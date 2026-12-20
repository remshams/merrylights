import CoreGraphics
import Foundation

public struct Snowflake: Equatable, Sendable {
    public internal(set) var position: CGPoint
    /// 0 is far away, small and slow. 1 is close.
    public internal(set) var depth: Double
    /// How far it came down in the last step.
    var descent = 0.0
    var sway: Double

    public var radius: CGFloat { 1 + depth * 2.1 }
}

/// What the weather does in one step.
public struct Weather: Equatable, Sendable {
    /// 0 is no snow, 1 a thick snowfall.
    public var amount: Double
    /// Sideways drift in points per second.
    public var wind: Double
    /// Flakes drift out of the pointer's way, and it sweeps the ground. It may be below the ground, over the Dock.
    public var pointer: CGPoint?
    public var settles: Bool
    /// For people who get motion sick: a few small flakes fall straight down at the sides of the screen. Nothing blows
    /// or pushes them, whatever the other values say.
    public var isCalm: Bool

    public init(
        amount: Double, wind: Double = 0, pointer: CGPoint? = nil, settles: Bool = true, isCalm: Bool = false
    ) {
        self.amount = amount
        self.wind = wind
        self.pointer = pointer
        self.settles = settles
        self.isCalm = isCalm
    }
}

/// The falling snow on one screen and the drifts it leaves behind.
public struct Snowfall: Sendable {
    /// Flakes per 10,000 square points at an amount of 1.
    private static let density = 2.6
    private static let pointerReach: CGFloat = 70
    /// Calm snow is this part of the usual number of flakes.
    private static let calmShare = 0.12
    /// Calm flakes are all far away, which makes them small, faint and slow, and nearly equally fast.
    private static let calmDepth = 0.15
    /// How far calm snow reaches in from each side, as a part of the screen's width.
    private static let calmReach = 0.12
    /// The ground is always the first drift.
    private static let ground = 0
    /// After macOS announced another Space, the windows of the old one leave the list within this many seconds.
    private static let switchTime = 0.5

    public private(set) var size: CGSize
    public private(set) var flakes: [Snowflake] = []
    public private(set) var drifts: [SnowDrift]
    private var loose: LooseSnow
    private var shelf = SnowShelf()
    /// Seconds until a window that leaves counts as closed again.
    private var switching = 0.0
    private var sweep = GroundSweep()
    private var random: SeededRandom
    private var time = 0.0
    private var squall = 0.0

    public init(size: CGSize, seed: UInt64) {
        self.size = size
        random = SeededRandom(seed: seed)
        // With the same seed, the snow that comes off would repeat the places of the flakes.
        loose = LooseSnow(seed: seed &+ 1)
        drifts = [SnowDrift(ledge: .ground(size: size))]
    }

    public var crumbs: [SnowCrumb] { loose.crumbs }

    /// The drifts as they look now, with the waves that the pointer pushes along the ground.
    public var shownDrifts: [SnowDrift] {
        var shown = drifts
        for wave in sweep.waves { wave.raise(&shown[Self.ground]) }
        return shown
    }

    public var isClear: Bool { flakes.isEmpty && crumbs.isEmpty && sweep.waves.isEmpty && drifts.allSatisfy(\.isEmpty) }

    /// True while a blizzard blows or snow falls off a window, which both move fast.
    public var isStormy: Bool { squall > 0 || loose.isFalling }

    /// True while a window moves and its snow shows, or the windows of two Spaces trade places. `setLedges` then needs
    /// their places in every frame.
    public var followsWindow: Bool {
        switching > 0 || drifts.contains { $0.motion.isMoving && !$0.ledge.open.isEmpty && !$0.isEmpty }
    }

    /// True while the pointer sweeps the ground and the snow it moved comes to rest.
    public var isSwept: Bool { sweep.isMoving }

    /// Whether a fast pointer sweeps the ground here. `pointer` counts from the top left of an area of this height.
    public static func isSwept(at pointer: CGPoint, height: CGFloat) -> Bool { pointer.y > height - GroundSweep.reach }

    /// A few seconds of blizzard, for example after the user shook the pointer.
    public mutating func startSquall() { squall = 1 }

    /// Keeps the snow when the screen changes its size, as it does when the Dock grows.
    public mutating func resize(to size: CGSize) {
        guard size != self.size else { return }
        self.size = size
        drifts[Self.ground].fit(.ground(size: size))
        sweep.startOver()
    }

    /// Call it when macOS announces that another Space shows.
    public mutating func noticeSpaceSwitch() { switching = Self.switchTime }

    /// Updates where the windows are. Their snow goes with them, and falls when one closes. The snow of windows on
    /// another Space waits for them.
    public mutating func setLedges(_ ledges: [SnowLedge]) {
        var old = Dictionary(drifts.dropFirst().map { ($0.ledge.window, $0) }, uniquingKeysWith: { first, _ in first })
        let windows = Set(ledges.map(\.window))
        let gone = drifts.dropFirst().map(\.ledge).filter { !windows.contains($0.window) }
        let new = ledges.filter { old[$0.window] == nil }
        // The windows of a Space that the user comes back to slide in before macOS announces it.
        if new.contains(where: { shelf.holds($0.window) }) { noticeSpaceSwitch() }
        // A window that goes to full screen leaves even earlier, and a picture of it fills the screen.
        // A window on another screen lies beside this one too, but it doesn't slide there.
        let slidAway = gone.contains { $0.isBeside(size) && old[$0.window]?.motion.isMoving == true }
        let isSwitch = switching > 0 || slidAway || new.contains { $0.fills(size) }
        var updated = [drifts[Self.ground]]
        for ledge in ledges {
            // Each tab of a window is a window of its own to macOS. When the user switches tabs, one leaves and another
            // takes its place.
            let tab = isSwitch ? nil : gone.first { $0.isInPlace(of: ledge) }?.window
            let window = old[ledge.window] == nil ? tab : ledge.window
            var drift =
                window.flatMap { old.removeValue(forKey: $0) } ?? shelf.take(for: ledge) ?? SnowDrift(ledge: ledge)
            loose.follow(ledge.window, by: drift.follow(ledge))
            updated.append(drift)
        }
        for ledge in gone {
            loose.removeFlakes(on: ledge.window)
            guard let drift = old[ledge.window] else { continue }
            // When several leave at once, the user most likely hid an app or quit it.
            if isSwitch {
                // The picture of a window on its way to full screen never comes back.
                if !drift.isEmpty || !ledge.fills(size) { shelf.keep(drift) }
            } else if gone.count == 1 {
                loose.release(drift)
            }
        }
        drifts = updated
    }

    /// How far from its place to draw a crumb. A flake that just landed moves with the drift it lies on.
    public func lead(of crumb: SnowCrumb) -> CGVector {
        guard crumb.kind == .flake else { return .zero }
        return drifts.first { $0.ledge.window == crumb.window }?.lead ?? .zero
    }

    public mutating func advance(by seconds: Double, weather: Weather) {
        time += seconds
        switching = max(0, switching - seconds)
        squall = weather.isCalm ? 0 : max(0, squall - seconds / 7)
        if weather.isCalm { keepOnlyCalmFlakes() }
        let target = targetCount(weather)
        spawn(toward: target, seconds: seconds, weather: weather)

        var index = 0
        while index < flakes.count {
            flakes[index] = moved(flakes[index], by: seconds, weather: weather)
            if hasLanded(flakes[index], weather: weather) {
                if flakes.count > target {
                    flakes.swapAt(index, flakes.count - 1)
                    flakes.removeLast()
                    continue
                }
                flakes[index] = newFlake(y: -6, weather: weather)
            }
            index += 1
        }
        shakeDrifts(by: seconds, weather: weather)
        sweep.advance(
            by: seconds, pointer: weather.pointer, isCalm: weather.isCalm, over: &drifts[Self.ground], into: &loose)
        loose.advance(by: seconds, weather: weather, over: &drifts, bottom: size.height)
        // Settled snow lasts about twenty minutes, or a few seconds after the snow is turned off.
        let lifetime = weather.settles ? 1200.0 : 1.5
        let factor = exp(-seconds / lifetime)
        for index in drifts.indices { drifts[index].melt(by: factor) }
        shelf.advance(by: seconds, weather: weather, melting: factor)
    }

    private mutating func shakeDrifts(by seconds: Double, weather: Weather) {
        for index in drifts.indices {
            let push = drifts[index].motion.advance(by: seconds)
            if weather.isCalm {
                // Nothing flies around in calm snow. It fades while the window shakes. Somebody who puts a window in its
                // place may turn around once or twice.
                if drifts[index].motion.turns > 2 { drifts[index].melt(by: exp(-seconds / 0.4)) }
            } else if let push {
                loose.knock(&drifts[index], push: push)
            }
        }
    }

    private func targetCount(_ weather: Weather) -> Int {
        let area = Double(size.width * size.height) / 10_000
        let amount = weather.isCalm ? weather.amount * Self.calmShare : min(1.6, weather.amount + squall * 1.2)
        return Int(area * Self.density * amount)
    }

    /// Removes what is too fast or over the middle when the user turns on calm snow. The other flakes finish their
    /// fall, even if there are more than calm snow has. Also removes what came off the windows.
    private mutating func keepOnlyCalmFlakes() {
        loose.crumbs = []
        let (width, sides) = (size.width, 0...(size.width * Self.calmReach))
        flakes.removeAll { flake in
            let inset = min(flake.position.x, width - flake.position.x)
            return flake.depth > Self.calmDepth || !sides.contains(inset)
        }
    }

    private mutating func spawn(toward target: Int, seconds: Double, weather: Weather) {
        guard flakes.count < target else { return }
        // A new snowfall starts at the top and fills the screen over a few seconds.
        // Calm flakes are about equally fast and would stay together in a band, so they take as long as one flake falls.
        let fillTime = weather.isCalm ? size.height / Self.fallSpeed(depth: Self.calmDepth) : 6
        let perSecond = Double(target) / fillTime
        let wanted = perSecond * seconds
        let count = Int(wanted) + (random.unit < wanted - wanted.rounded(.down) ? 1 : 0)
        for _ in 0..<min(count, target - flakes.count) {
            flakes.append(newFlake(y: -6 - random.unit * 30, weather: weather))
        }
    }

    private mutating func newFlake(y: Double, weather: Weather) -> Snowflake {
        if weather.isCalm {
            // Left of the screen's edge means the same distance from the right one.
            let x = (random.unit * 2 - 1) * size.width * Self.calmReach
            return Snowflake(
                position: CGPoint(x: x < 0 ? size.width + x : x, y: y),
                depth: random.unit * Self.calmDepth, sway: random.unit * 2 * .pi)
        }
        let depth = random.unit
        return Snowflake(
            position: CGPoint(x: random.unit * (size.width + 120) - 60, y: y), depth: depth * depth,
            sway: random.unit * 2 * .pi)
    }

    /// In points per second.
    private static func fallSpeed(depth: Double) -> Double { 26 + 62 * depth }

    private func moved(_ flake: Snowflake, by seconds: Double, weather: Weather) -> Snowflake {
        var flake = flake
        if weather.isCalm {
            flake.descent = Self.fallSpeed(depth: flake.depth) * seconds
            flake.position.y += flake.descent
            return flake
        }
        let closeness = 0.4 + 0.6 * flake.depth
        let fall = Self.fallSpeed(depth: flake.depth) * (1 + squall * 1.4)
        let wind = (weather.wind + squall * 260) * closeness
        let flutter = sin(time * 1.3 + flake.sway) * 14
        let start = flake.position.y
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
        flake.descent = flake.position.y - start
        // The wind carries flakes out on one side and new ones in on the other.
        let span = size.width + 120
        if flake.position.x > size.width + 60 { flake.position.x -= span }
        if flake.position.x < -60 { flake.position.x += span }
        return flake
    }

    /// Far flakes pass behind the windows. So does every third close one, or the ground below a window and the windows
    /// below other windows would stay bare. Calm snow has only far flakes, so there they settle too.
    private func settlesOnWindow(_ flake: Snowflake, _ drift: Int, weather: Weather) -> Bool {
        (weather.isCalm || flake.depth > 0.22) && !(Int(flake.sway * 1000) + drift).isMultiple(of: 3)
    }

    private mutating func hasLanded(_ flake: Snowflake, weather: Weather) -> Bool {
        if flake.position.y > size.height + 4 { return true }
        guard weather.settles else { return false }
        for index in drifts.indices where index == Self.ground || settlesOnWindow(flake, index, weather: weather) {
            guard let height = drifts[index].height(at: flake.position.x) else { continue }
            let ledge = drifts[index].ledge.y
            // Only a flake that has just come down to the snow lands. One that is further below passes behind.
            if flake.position.y >= ledge - height, flake.position.y - flake.descent < ledge + 8 {
                drifts[index].settle(0.5 + CGFloat(flake.depth) * 0.9, at: flake.position.x)
                if !weather.isCalm {
                    loose.land(
                        flake, at: CGPoint(x: flake.position.x, y: ledge - height), on: drifts[index].ledge.window)
                }
                return true
            }
        }
        return false
    }
}
