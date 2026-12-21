import CoreGraphics
import Testing

@testable import MerryCore

struct LooseSnowTests {
    private static let still = Weather(amount: 0)

    private func ledge(_ window: Int = 1) -> SnowLedge {
        SnowLedge(window: window, left: 100, right: 400, y: 300, bottom: 400, deepest: 13, open: [100...400])
    }

    private func falling(_ kind: SnowCrumb.Kind, y: CGFloat = 296, speed: Double = 300, off window: Int? = nil)
        -> SnowCrumb
    {
        SnowCrumb(
            kind: kind, position: CGPoint(x: 250, y: y), velocity: CGVector(dx: 0, dy: speed), radius: 8, lifetime: 6,
            window: window)
    }

    /// Lets a crumb fall for a frame above a bare window. Returns what is in the air then, and the window's snow.
    private func fall(_ crumb: SnowCrumb, _ weather: Weather = still) -> (crumbs: [SnowCrumb], drift: SnowDrift) {
        var snow = LooseSnow(seed: 1)
        snow.crumbs = [crumb]
        var drifts = [SnowDrift(ledge: ledge())]
        snow.advance(by: 0.02, weather: weather, over: &drifts, bottom: 600)
        return (snow.crumbs, drifts[0])
    }

    @Test func aLumpBurstsWhereItLands() throws {
        let (crumbs, drift) = fall(falling(.lump))
        #expect(crumbs.map(\.kind) == Array(repeating: .splinter, count: 5) + [.mist])
        #expect(crumbs.allSatisfy { $0.position.x == 250 && (290...300).contains($0.position.y) })
        // It spreads to both sides.
        for x in [238.0, 250, 262] { #expect(try #require(drift.height(at: x)) > 1) }
        #expect(drift.height(at: 150) == 0)
    }

    @Test func aSplinterOnlyAddsItsSnow() throws {
        let (crumbs, drift) = fall(falling(.splinter))
        #expect(crumbs.isEmpty)
        #expect(try #require(drift.height(at: 250)) > 1)
    }

    @Test func onlyWhatFallsOntoTheLedgeLands() {
        // Still above the snow, already below the ledge, on its way up, and off this very window.
        let passing = [
            falling(.lump, y: 200), falling(.lump, y: 340), falling(.lump, speed: -100), falling(.lump, off: 1),
            falling(.dust),
        ]
        for crumb in passing {
            let (crumbs, drift) = fall(crumb)
            #expect(crumbs.map(\.kind) == [crumb.kind])
            #expect(drift.isEmpty)
        }
        #expect(fall(falling(.lump), Weather(amount: 0, settles: false)).drift.isEmpty)
    }

    /// A lump that breaks off throws up splinters, and a cloud if it is big.
    @Test func aBigLumpHasMoreSplintersAndACloud() {
        var drift = SnowDrift(ledge: ledge())
        for x in stride(from: 100.0, to: 400, by: 6) {
            for _ in 0..<(x < 250 ? 3 : 20) { drift.settle(3, at: x) }
        }
        var snow = LooseSnow(seed: 1)
        for _ in 0..<6 { snow.release(drift) }
        let lumps = snow.crumbs.filter { $0.kind == .lump }
        let big = lumps.count { $0.radius > 5 }
        #expect(big > 0 && big < lumps.count)
        #expect(snow.crumbs.count { $0.kind == .mist } == big)
        #expect(snow.crumbs.count { $0.kind == .splinter } == lumps.reduce(0) { $0 + 2 + Int($1.radius / 3) })
    }

    /// Swept snow flies as lumps and dust, with a cloud around each big lump.
    @Test func sweptSnowFliesInPieces() {
        var snow = LooseSnow(seed: 1)
        snow.burst(3000, at: CGPoint(x: 200, y: 300)) { _ in CGVector(dx: 70, dy: -90) }
        let lumps = snow.crumbs.filter { $0.kind == .lump }
        #expect(lumps.count > 8)
        #expect(snow.crumbs.count { $0.kind == .mist } == lumps.count { $0.radius > 5 })
        #expect(snow.crumbs.count { $0.kind == .dust } == 14)
        #expect(snow.crumbs.filter { $0.kind != .mist }.allSatisfy { $0.velocity == CGVector(dx: 70, dy: -90) })
    }

    @Test func onlyTheFlakesOfAWindowGoWithIt() {
        var snow = LooseSnow(seed: 1)
        let flake = Snowflake(position: .zero, depth: 1, sway: 0)
        snow.land(flake, at: CGPoint(x: 200, y: 300), on: 1)
        snow.land(flake, at: CGPoint(x: 500, y: 300), on: 2)
        let before = snow.crumbs
        #expect(before.count == 6)
        snow.follow(1, by: CGVector(dx: 30, dy: 10))
        let moved = zip(before, snow.crumbs).filter { $0 != $1 }
        #expect(moved.count == 1)
        #expect(moved.first?.1.window == 1)
        #expect(moved.first.map { $0.1.position.x - $0.0.position.x } == 30)
    }

    @Test func aFarFlakeLandsWithoutATrace() {
        var snow = LooseSnow(seed: 1)
        snow.land(Snowflake(position: .zero, depth: 0.2, sway: 0), at: .zero, on: 1)
        #expect(snow.crumbs.isEmpty)
    }
}
