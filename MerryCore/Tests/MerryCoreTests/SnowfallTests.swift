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
        var snow = Snowfall(size: screen, seed: 3)
        let pointer = CGPoint(x: 400, y: 300)
        run(&snow, seconds: 40, Weather(amount: 1, pointer: pointer))
        let near = snow.flakes.count { hypot($0.position.x - pointer.x, $0.position.y - pointer.y) < 30 }
        // The same circle holds about eight flakes without a pointer.
        #expect(near <= 2)
    }

    @Test func snowSettlesOnAWindowAndFallsOffWhenItMoves() throws {
        var snow = Snowfall(size: screen, seed: 5)
        let window = DesktopWindow(id: 9, frame: CGRect(x: 200, y: 300, width: 300, height: 200))
        snow.setLedges(SnowLedge.ledges(of: [window], in: screen))
        run(&snow, seconds: 200, Weather(amount: 1))
        snow.setLedges(SnowLedge.ledges(of: [window], in: screen))
        let drift = try #require(snow.drifts.last)
        #expect(drift.ledge.y == 300)
        #expect(!drift.isEmpty)

        let moved = DesktopWindow(id: 9, frame: window.frame.offsetBy(dx: 40, dy: 0))
        snow.setLedges(SnowLedge.ledges(of: [moved], in: screen))
        #expect(snow.drifts.last?.isEmpty == true)
        #expect(snow.flakes.contains { $0.isClump })
        run(&snow, seconds: 5, Weather(amount: 1))
        #expect(!snow.flakes.contains { $0.isClump })
    }

    @Test func onlyTheVisiblePartOfAWindowCollectsSnow() {
        let back = DesktopWindow(id: 1, frame: CGRect(x: 100, y: 200, width: 600, height: 300))
        let front = DesktopWindow(id: 2, frame: CGRect(x: 300, y: 100, width: 200, height: 300))
        let ledges = SnowLedge.ledges(of: [front, back], in: screen)
        #expect(ledges.map(\.left) == [300, 100, 500])
        #expect(ledges.map(\.right) == [500, 300, 700])
        #expect(Set(ledges.map(\.id)).count == 3)
    }

    @Test func aWindowUnderTheMenuBarStaysClear() {
        let window = DesktopWindow(id: 1, frame: CGRect(x: 0, y: 30, width: 800, height: 500))
        #expect(SnowLedge.ledges(of: [window], in: screen).isEmpty)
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

    @Test func theWeatherIsRemembered() {
        let preferences = InMemoryPreferences()
        let store = SnowStore(preferences: preferences)
        store.amount = 0.9
        store.settles = false
        let next = SnowStore(preferences: preferences)
        #expect(next.amount == 0.9)
        #expect(!next.settles)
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
