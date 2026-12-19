import CoreGraphics
import Testing

@testable import MerryCore

struct SnowfallTests {
    private let screen = CGSize(width: 800, height: 600)

    private func run(_ snow: inout Snowfall, seconds: Double, _ weather: Weather) {
        for _ in 0..<Int(seconds * 30) { snow.advance(by: 1.0 / 30, weather: weather) }
    }

    @Test func theSameSeedGivesTheSameSnow() {
        var first = Snowfall(size: screen, seed: 7)
        var second = Snowfall(size: screen, seed: 7)
        run(&first, seconds: 5, Weather(amount: 1))
        run(&second, seconds: 5, Weather(amount: 1))
        #expect(first.flakes == second.flakes)
        #expect(!first.flakes.isEmpty)
    }

    @Test func snowPilesUpOnTheGroundAndStopsAtItsDeepest() throws {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 90, Weather(amount: 1))
        let early = try #require(snow.drifts.first?.heights.max())
        #expect(early > 1)
        run(&snow, seconds: 1200, Weather(amount: 1))
        let deepest = try #require(snow.drifts.first?.heights.max())
        #expect(deepest > early)
        #expect(deepest <= 30)
    }

    /// The overlay draws as seldom as it can, so a flake must not jump over a window's snow between two frames.
    @Test func asMuchSnowSettlesAtALowFrameRate() {
        func settledSnow(framesPerSecond: Double) -> CGFloat {
            var snow = Snowfall(size: screen, seed: 1)
            let window = DesktopWindow(id: 1, frame: CGRect(x: 100, y: 200, width: 600, height: 300))
            snow.setLedges(SnowLedge.ledges(of: [window], in: screen))
            for _ in 0..<Int(60 * framesPerSecond) {
                snow.advance(by: 1 / framesPerSecond, weather: Weather(amount: 1))
            }
            return snow.drifts.flatMap(\.heights).reduce(0, +)
        }
        let (low, high) = (settledSnow(framesPerSecond: 10), settledSnow(framesPerSecond: 60))
        // The flakes land elsewhere, so the sums differ a little.
        #expect(abs(low - high) < high * 0.25)
    }

    @Test func nothingSettlesWhenTheUserTurnsThatOff() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 60, Weather(amount: 1, settles: false))
        #expect(snow.drifts.allSatisfy { $0.isEmpty })
    }

    @Test func turnedOffSnowClearsCompletely() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 60, Weather(amount: 1))
        run(&snow, seconds: 60, Weather(amount: 0, settles: false))
        #expect(snow.isClear)
    }

    @Test func itIsStormyOnlyDuringASquall() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 5, Weather(amount: 1))
        #expect(!snow.isStormy)
        snow.startSquall()
        #expect(snow.isStormy)
        run(&snow, seconds: 10, Weather(amount: 1))
        #expect(!snow.isStormy)
    }

    @Test func aSquallBringsMoreSnowAndPasses() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 20, Weather(amount: 0.4))
        let calm = snow.flakes.count
        snow.startSquall()
        run(&snow, seconds: 3, Weather(amount: 0.4))
        #expect(snow.flakes.count > calm * 3 / 2)
        run(&snow, seconds: 60, Weather(amount: 0.4))
        #expect(snow.flakes.count <= calm + 2)
    }

    @Test func flakesMakeRoomForThePointer() {
        let pointer = CGPoint(x: 400, y: 300)
        /// Adds up the flakes close to the pointer's place over half a minute, because a single frame has one or none.
        func flakesNearby(_ weather: Weather) -> Int {
            var snow = Snowfall(size: screen, seed: 3)
            run(&snow, seconds: 10, weather)
            return (0..<900).reduce(0) { sum, _ in
                snow.advance(by: 1.0 / 30, weather: weather)
                return sum + snow.flakes.count { hypot($0.position.x - pointer.x, $0.position.y - pointer.y) < 30 }
            }
        }
        let undisturbed = flakesNearby(Weather(amount: 1))
        #expect(undisturbed > 200)
        #expect(flakesNearby(Weather(amount: 1, pointer: pointer)) < undisturbed / 4)
    }

    @Test func aPointerFarAwayMovesNoFlake() {
        var alone = Snowfall(size: screen, seed: 3)
        var watched = alone
        run(&alone, seconds: 10, Weather(amount: 1))
        run(&watched, seconds: 10, Weather(amount: 1, pointer: CGPoint(x: 400, y: 2000)))
        #expect(!alone.flakes.isEmpty)
        #expect(alone.flakes == watched.flakes)
    }

    @Test func aSnowfallBuildsUpOverSixSeconds() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 60, Weather(amount: 1))
        let all = snow.flakes.count
        snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 3, Weather(amount: 1))
        #expect((all * 2 / 5...all * 3 / 5).contains(snow.flakes.count))
    }

    @Test func theSkyIsClearOnlyWithoutFlakesAndDrifts() {
        var snow = Snowfall(size: screen, seed: 1)
        #expect(snow.isClear)
        run(&snow, seconds: 1, Weather(amount: 1))
        #expect(snow.drifts.allSatisfy { $0.isEmpty })
        #expect(!snow.isClear)
        run(&snow, seconds: 60, Weather(amount: 1))
        run(&snow, seconds: 60, Weather(amount: 0))
        #expect(snow.flakes.isEmpty)
        #expect(!snow.isClear)
    }

    @Test(arguments: [-200.0, 200])
    func theWindCarriesFlakesAroundTheScreen(wind: Double) {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 20, Weather(amount: 1, wind: wind))
        #expect(!snow.flakes.isEmpty)
        #expect(snow.flakes.allSatisfy { (-60...860).contains($0.position.x) })
    }

    @Test func farFlakesPassBehindTheWindows() {
        var snow = Snowfall(size: screen, seed: 2)
        let window = DesktopWindow(id: 1, frame: CGRect(x: 0, y: 300, width: 800, height: 200))
        snow.setLedges(SnowLedge.ledges(of: [window], in: screen))
        run(&snow, seconds: 20, Weather(amount: 1))
        var landed: [Snowflake] = []
        for _ in 0..<1800 {
            let before = snow.flakes
            snow.advance(by: 1.0 / 30, weather: Weather(amount: 1))
            // A flake that landed starts again at the top, in the same place of the list.
            landed += zip(before, snow.flakes).filter { $0.sway != $1.sway && $0.position.y < 400 }.map(\.0)
        }
        #expect(landed.count > 50)
        #expect(landed.allSatisfy { $0.depth > 0.22 })
    }

    @Test func closeFlakesAreBigger() {
        let far = Snowflake(position: .zero, depth: 0, sway: 0)
        let close = Snowflake(position: .zero, depth: 1, sway: 0)
        #expect(far.radius == 1)
        #expect(close.radius == 3.1)
    }

    @Test func onlyTheVisiblePartOfAWindowCollectsSnow() {
        let back = DesktopWindow(id: 1, frame: CGRect(x: 100, y: 200, width: 600, height: 300))
        let front = DesktopWindow(id: 2, frame: CGRect(x: 300, y: 100, width: 200, height: 300))
        let ledges = SnowLedge.ledges(of: [front, back], in: screen)
        #expect(ledges.map(\.window) == [2, 1])
        #expect(ledges.map(\.left) == [300, 100])
        #expect(ledges.map(\.right) == [500, 700])
        #expect(ledges.map(\.open) == [[300...500], [100...300, 500...700]])
    }

    @Test func eachScreenGetsTheLedgesOfItsOwnWindows() {
        let here = DesktopWindow(id: 1, frame: CGRect(x: 100, y: 200, width: 300, height: 300))
        let there = DesktopWindow(id: 2, frame: CGRect(x: 1100, y: -300, width: 300, height: 200))
        let second = SnowLedge.ledges(of: [here, there], in: screen, at: CGPoint(x: 1000, y: -400))
        #expect(second.map(\.window) == [2])
        #expect(second.first?.left == 100)
        #expect(second.first?.right == 400)
        #expect(second.first?.y == 100)
        #expect(SnowLedge.ledges(of: [here, there], in: screen).map(\.window) == [1])
    }

    /// Windows anywhere on and around the screen, front to back, and where the screen starts among them.
    struct Desktop: CustomStringConvertible {
        let windows: [DesktopWindow]
        let origin: CGPoint

        var description: String { "\(windows.map(\.frame)) seen from \(origin)" }
    }

    private static func desktop(_ random: inout SeededRandom) -> Desktop {
        let origin = random.pick([CGPoint.zero, CGPoint(x: 1000, y: -400)])
        let windows = (0..<random.int(1...6)).map { id in
            let frame = CGRect(
                x: random.int(-200...900),
                y: random.pick([
                    30, Int(SnowLedge.topClearance), Int(SnowLedge.topClearance) + 1, random.int(-100...700),
                ]),
                width: random.int(20...700), height: random.int(20...500))
            return DesktopWindow(id: id, frame: frame.offsetBy(dx: origin.x, dy: origin.y))
        }
        return Desktop(windows: windows, origin: origin)
    }

    /// Snow lies only on the visible part of a window's top edge, below the menu bar and above the ground.
    @Test func snowLiesOnlyWhereAWindowsEdgeShows() {
        // Ids count from the front, as in the generated desktops.
        let back = DesktopWindow(id: 1, frame: CGRect(x: 100, y: 200, width: 600, height: 300))
        let touching = DesktopWindow(id: 0, frame: CGRect(x: 300, y: 100, width: 200, height: 100))
        let underTheMenuBar = DesktopWindow(id: 0, frame: CGRect(x: 0, y: 30, width: 800, height: 500))
        let edges = [
            Desktop(windows: [touching, back], origin: .zero), Desktop(windows: [underTheMenuBar], origin: .zero),
        ]
        forAll(seed: 9, edges: edges, Self.desktop) { desktop in
            let windows = desktop.windows.map { $0.frame.offsetBy(dx: -desktop.origin.x, dy: -desktop.origin.y) }
            let ledges = SnowLedge.ledges(of: desktop.windows, in: screen, at: desktop.origin)
            let isPlaced = ledges.allSatisfy { ledge in
                let window = windows[ledge.window]
                let fronts = windows[..<ledge.window].filter { $0.minY <= ledge.y && $0.maxY > ledge.y }
                guard ledge.y == window.minY, ledge.left == window.minX, ledge.right == window.maxX else {
                    return false
                }
                return ledge.open.allSatisfy { open in
                    ledge.y > SnowLedge.topClearance && ledge.y < screen.height - SnowLedge.shortest
                        && open.upperBound - open.lowerBound >= SnowLedge.shortest
                        && open.lowerBound >= max(0, window.minX) && open.upperBound <= min(screen.width, window.maxX)
                        && !fronts.contains { $0.minX < open.upperBound && $0.maxX > open.lowerBound }
                }
            }
            // A window that nothing covers gets its whole edge.
            let isComplete = windows.indices.allSatisfy { index in
                let window = windows[index]
                let width = min(screen.width, window.maxX) - max(0, window.minX)
                let covered = windows[..<index].contains { $0.minY <= window.minY && $0.maxY > window.minY }
                guard !covered, width >= SnowLedge.shortest, window.minY > SnowLedge.topClearance,
                    window.minY < screen.height - SnowLedge.shortest
                else { return true }
                return ledges.contains { ledge in
                    ledge.window == index && ledge.open.map { $0.upperBound - $0.lowerBound } == [width]
                }
            }
            return isPlaced && isComplete && Set(ledges.map(\.window)).count == ledges.count
        }
    }
}

struct CalmSnowTests {
    private let screen = CGSize(width: 800, height: 600)
    private let calm = Weather(amount: 1, wind: 50, pointer: CGPoint(x: 40, y: 300), isCalm: true)

    private func run(_ snow: inout Snowfall, seconds: Double, _ weather: Weather) {
        for _ in 0..<Int(seconds * 30) { snow.advance(by: 1.0 / 30, weather: weather) }
    }

    private func isInTheMiddle(_ flake: Snowflake) -> Bool { (200...600).contains(flake.position.x) }

    @Test func fewFlakesFallStraightDownAtTheSides() throws {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 60, calm)
        var usual = Snowfall(size: screen, seed: 1)
        run(&usual, seconds: 60, Weather(amount: 1))
        #expect(!snow.flakes.isEmpty)
        #expect(snow.flakes.count < usual.flakes.count / 4)
        #expect(usual.flakes.contains(where: isInTheMiddle))
        #expect(!snow.flakes.contains(where: isInTheMiddle))
        #expect(snow.flakes.contains { $0.position.x < 200 })
        #expect(snow.flakes.contains { $0.position.x > 600 })

        let before = snow.flakes
        snow.advance(by: 0.01, weather: calm)
        // A flake that landed starts again at the top.
        let falls = zip(before, snow.flakes).filter { $1.position.y > $0.position.y }
        #expect(!falls.isEmpty)
        #expect(falls.allSatisfy { $0.position.x == $1.position.x })
        let speeds = falls.map { ($1.position.y - $0.position.y) / 0.01 }
        // A crash would read to Muter as a mutant that doesn't build, so an empty list fails here instead.
        let (slowest, fastest) = (try #require(speeds.min()), try #require(speeds.max()))
        #expect(fastest < slowest * 1.5)
    }

    /// Flakes that start together and fall equally fast would come down as one band again and again.
    @Test func flakesSpreadOverTheWholeHeight() {
        var snow = Snowfall(size: CGSize(width: 1920, height: 1080), seed: 1)
        // Just after the first flakes landed. Later on, even a band has spread out.
        run(&snow, seconds: 45, Weather(amount: 1, isCalm: true))
        let quarters = Set(snow.flakes.map { Int(max(0, $0.position.y) / 270) })
        #expect(quarters.isSuperset(of: 0...3))
    }

    @Test func aStormEndsAtOnce() {
        var snow = Snowfall(size: screen, seed: 5)
        let window = DesktopWindow(id: 9, frame: CGRect(x: 200, y: 300, width: 300, height: 200))
        snow.setLedges(SnowLedge.ledges(of: [window], in: screen))
        run(&snow, seconds: 200, Weather(amount: 1))
        snow.setLedges([])
        snow.startSquall()
        #expect(!snow.crumbs.isEmpty)
        snow.advance(by: 1.0 / 30, weather: calm)
        #expect(!snow.isStormy)
        #expect(snow.crumbs.isEmpty)
        #expect(!snow.flakes.contains(where: isInTheMiddle))
    }

    @Test func usualSnowComesBack() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 60, calm)
        run(&snow, seconds: 60, Weather(amount: 1))
        #expect(snow.flakes.contains(where: isInTheMiddle))
    }

    @Test func turnedOffCalmSnowClearsCompletely() {
        var snow = Snowfall(size: screen, seed: 1)
        run(&snow, seconds: 60, calm)
        #expect(!snow.isClear)
        run(&snow, seconds: 60, Weather(amount: 0, settles: false, isCalm: true))
        #expect(snow.isClear)
    }

    @Test func calmSnowSettlesOnWindowsToo() {
        var snow = Snowfall(size: screen, seed: 5)
        let window = DesktopWindow(id: 9, frame: CGRect(x: 0, y: 300, width: 300, height: 200))
        snow.setLedges(SnowLedge.ledges(of: [window], in: screen))
        run(&snow, seconds: 300, calm)
        #expect(snow.drifts.count == 2)
        #expect(snow.drifts.allSatisfy { !$0.isEmpty })
    }
}

struct PointerShakeTests {
    private func shake(stroke: Double, every interval: Double, turns: Int) -> Int {
        var shake = PointerShake()
        var recognized = 0
        for turn in 0..<turns {
            for step in 0...4 {
                let along = stroke * Double(step) / 4
                let x = turn.isMultiple(of: 2) ? along : stroke - along
                if shake.move(to: x, at: (Double(turn) + Double(step) / 5) * interval) { recognized += 1 }
            }
        }
        return recognized
    }

    @Test func fastTurnsAreAShake() { #expect(shake(stroke: 200, every: 0.12, turns: 9) == 1) }
    @Test func slowTurnsAreNot() { #expect(shake(stroke: 200, every: 0.5, turns: 20) == 0) }
    @Test func aTremblingHandIsNot() { #expect(shake(stroke: 20, every: 0.1, turns: 30) == 0) }
}

@MainActor
struct SnowStoreTests {
    @Test func aSquallNeedsSnow() {
        let store = SnowStore(preferences: InMemoryPreferences())
        store.startSquall()
        #expect(store.squallCount == 1)
        store.isOn = false
        store.startSquall()
        #expect(store.squallCount == 1)
    }

    @Test func calmSnowHasNoSquallAndNoBreeze() {
        let store = SnowStore(preferences: InMemoryPreferences())
        #expect(!store.weather(at: 10, pointer: nil).isCalm)
        store.isCalm = true
        store.startSquall()
        #expect(store.squallCount == 0)
        #expect(store.breeze == 0)
        #expect(store.weather(at: 10, pointer: nil).isCalm)
    }

    @Test func theWeatherIsRemembered() {
        let preferences = InMemoryPreferences()
        let store = SnowStore(preferences: preferences)
        store.amount = 0.9
        store.settles = false
        store.isCalm = true
        let next = SnowStore(preferences: preferences)
        #expect(next.amount == 0.9)
        #expect(!next.settles)
        #expect(next.isCalm)
    }
}

@MainActor
struct WeatherTests {
    @Test func turnedOffSnowIsCalm() {
        let store = SnowStore(preferences: InMemoryPreferences())
        store.windiness = 0.5
        #expect(store.breeze > 0)
        #expect(store.weather(at: 10, pointer: nil).amount == store.amount)
        #expect(store.weather(at: 10, pointer: nil).wind != store.weather(at: 14, pointer: nil).wind)
        store.isOn = false
        #expect(store.breeze == 0)
        #expect(store.weather(at: 10, pointer: nil).amount == 0)
        #expect(!store.weather(at: 10, pointer: nil).settles)
    }
}
