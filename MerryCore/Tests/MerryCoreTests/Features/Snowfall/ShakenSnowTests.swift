import CoreGraphics
import Foundation
import Testing

@testable import MerryCore

/// Snow on windows that move, shake and close.
struct ShakenSnowTests {
    private static let screen = CGSize(width: 800, height: 600)
    private static let shaken = DesktopWindow(id: 9, frame: CGRect(x: 250, y: 200, width: 300, height: 150))
    private static let below = DesktopWindow(id: 4, frame: CGRect(x: 100, y: 420, width: 600, height: 150))
    private static let frame = 1.0 / 60
    /// Nothing new falls, so whatever moves came off a window.
    private static let clear = Weather(amount: 0)

    /// A screen with two snowed-in windows, one above the other, and nothing in the air.
    private static let snowedIn: Snowfall = {
        var snow = Snowfall(size: screen, seed: 5)
        place(shaken, in: &snow)
        for _ in 0..<(200 * 30) { snow.advance(by: 1.0 / 30, weather: Weather(amount: 1)) }
        for _ in 0..<(40 * 30) { snow.advance(by: 1.0 / 30, weather: clear) }
        return snow
    }()

    private static func place(_ window: DesktopWindow, in snow: inout Snowfall) {
        snow.setLedges(SnowLedge.ledges(of: [window, below], in: screen))
    }

    private func amount(on window: DesktopWindow, in snow: Snowfall) -> CGFloat {
        snow.drifts.filter { $0.ledge.window == window.id }.flatMap(\.heights).reduce(0, +)
    }

    private func count(_ kind: SnowCrumb.Kind, in snow: Snowfall) -> Int { snow.crumbs.count { $0.kind == kind } }

    /// Moves the upper window along `path` and calls `watch` after each frame.
    private func move(
        _ snow: inout Snowfall, seconds: Double, in weather: Weather = clear, along path: (Double) -> CGVector,
        watch: (Snowfall) -> Void = { _ in }
    ) {
        for number in 1...Int(seconds * 60) {
            let offset = path(Double(number) * Self.frame)
            Self.place(
                DesktopWindow(id: Self.shaken.id, frame: Self.shaken.frame.offsetBy(dx: offset.dx, dy: offset.dy)),
                in: &snow)
            snow.advance(by: Self.frame, weather: weather)
            watch(snow)
        }
    }

    private func shake(_ time: Double) -> CGVector { CGVector(dx: 85 * sin(time * 3.6 * 2 * .pi), dy: 0) }
    private func rest(_ time: Double) -> CGVector { .zero }

    @Test func theTestsStartWithSnowOnBothWindowsAndAClearSky() {
        let snow = Self.snowedIn
        #expect(amount(on: Self.shaken, in: snow) > 50)
        #expect(amount(on: Self.below, in: snow) > 50)
        #expect(snow.flakes.isEmpty && snow.crumbs.isEmpty)
        #expect(!snow.isStormy && !snow.followsWindow)
    }

    @Test func aDraggedWindowKeepsItsSnow() {
        var snow = Self.snowedIn
        let before = amount(on: Self.shaken, in: snow)
        move(&snow, seconds: 1, along: { time in CGVector(dx: 150 * time, dy: 40 * time) }) { snow in
            #expect(snow.followsWindow)
            #expect(snow.crumbs.isEmpty)
        }
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
        #expect(snow.drifts.contains { $0.ledge.left == 400 && $0.ledge.y == 240 })
        #expect(!snow.isStormy)
    }

    /// A shortcut moves a window to half of the screen at once.
    @Test func aWindowThatJumpsKeepsItsSnow() {
        var snow = Self.snowedIn
        let before = amount(on: Self.shaken, in: snow)
        move(&snow, seconds: 1, along: { time in CGVector(dx: time < 0.5 ? 0 : 200, dy: 0) })
        #expect(snow.crumbs.isEmpty)
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
    }

    @Test func aShakeCleansTheWindow() {
        var snow = Self.snowedIn
        var lumps = 0
        move(&snow, seconds: 1.5, along: shake) { snow in
            lumps = max(lumps, count(.lump, in: snow))
            #expect(!snow.drifts.contains { $0.heights.contains { $0 < 0 } })
        }
        #expect(lumps > 3)
        #expect(amount(on: Self.shaken, in: snow) == 0)
    }

    /// The first turn only cracks the snow. After that, more comes off with every turn.
    @Test func theFirstTurnOnlyCracksTheSnow() {
        var snow = Self.snowedIn
        let before = amount(on: Self.shaken, in: snow)
        // A shake turns for the first time after a quarter of its wave.
        move(&snow, seconds: 0.16, along: shake)
        #expect(count(.splinter, in: snow) > 0)
        #expect(count(.dust, in: snow) > 0)
        #expect(count(.lump, in: snow) == 0)
        let cracked = amount(on: Self.shaken, in: snow)
        #expect(cracked < before && cracked > before * 0.7)
    }

    @Test func lumpsPileUpOnTheWindowBelow() {
        var snow = Self.snowedIn
        let before = amount(on: Self.below, in: snow)
        var mist = 0
        move(&snow, seconds: 1.5, along: shake) { mist = max(mist, count(.mist, in: $0)) }
        #expect(mist > 0)
        move(&snow, seconds: 3, along: rest)
        #expect(count(.lump, in: snow) == 0)
        #expect(amount(on: Self.below, in: snow) > before * 1.05)
        let deepest = snow.drifts.filter { $0.ledge.window == Self.below.id }.flatMap(\.heights).max() ?? .infinity
        #expect(deepest <= 13 + SnowDrift.pile)
    }

    @Test func snowThatSettlesNowhereFallsOffTheScreen() {
        var snow = Self.snowedIn
        move(&snow, seconds: 0.5, along: shake)
        #expect(count(.lump, in: snow) > 0)
        let below = amount(on: Self.below, in: snow)
        move(&snow, seconds: 2, in: Weather(amount: 0, settles: false), along: rest)
        #expect(snow.crumbs.allSatisfy { !$0.kind.isHeavy })
        #expect(amount(on: Self.below, in: snow) < below)
    }

    /// Frames in between would cost power all day.
    @Test func theOverlayCalmsDownAfterAShake() {
        var snow = Self.snowedIn
        move(&snow, seconds: 1, along: shake)
        #expect(snow.isStormy)
        #expect(snow.followsWindow || amount(on: Self.shaken, in: snow) == 0)
        move(&snow, seconds: 4, along: rest)
        #expect(!snow.isStormy)
        #expect(!snow.followsWindow)
        #expect(snow.crumbs.isEmpty)
    }

    /// A window without snow has nothing to follow.
    @Test func aBareWindowIsNotFollowed() {
        var snow = Snowfall(size: Self.screen, seed: 5)
        move(&snow, seconds: 0.5, along: shake) { snow in
            #expect(!snow.followsWindow)
            #expect(snow.crumbs.isEmpty)
        }
    }

    @Test func aClosedWindowDropsItsSnow() {
        var snow = Self.snowedIn
        snow.setLedges(SnowLedge.ledges(of: [Self.below], in: Self.screen))
        #expect(snow.drifts.map(\.ledge.window) == [SnowLedge.ground, Self.below.id])
        #expect(count(.lump, in: snow) > 0)
        #expect(count(.dust, in: snow) > 0)
        #expect(snow.isStormy)
        #expect(snow.crumbs.allSatisfy { (200...600).contains($0.position.x) && $0.position.y < 210 })
    }

    @Test func flakesOnAClosedWindowDoNotHangInTheAir() {
        var snow = Self.snowedIn
        func flakes() -> [Int?] { snow.crumbs.filter { $0.kind == .flake }.map(\.window) }
        for _ in 0..<3000 where !Set(flakes()).isSuperset(of: [Self.shaken.id, Self.below.id]) {
            snow.advance(by: Self.frame, weather: Weather(amount: 1))
        }
        #expect(Set(flakes()).isSuperset(of: [Self.shaken.id, Self.below.id]))
        snow.setLedges(SnowLedge.ledges(of: [Self.below], in: Self.screen))
        #expect(!flakes().contains(Self.shaken.id))
        #expect(flakes().contains(Self.below.id))
    }

    /// macOS shows a window of its own for each tab.
    @Test func snowStaysWhenTheUserSwitchesTabs() throws {
        var snow = Self.snowedIn
        for _ in 0..<3000 where !snow.crumbs.contains(where: { $0.window == Self.shaken.id }) {
            snow.advance(by: Self.frame, weather: Weather(amount: 1))
        }
        #expect(snow.crumbs.contains { $0.window == Self.shaken.id })
        let before = amount(on: Self.shaken, in: snow)
        let tab = DesktopWindow(id: 77, frame: Self.shaken.frame)
        Self.place(tab, in: &snow)
        #expect(snow.drifts.count == 3)
        #expect(amount(on: tab, in: snow) == before)
        #expect(!snow.crumbs.contains { $0.window == Self.shaken.id || $0.kind == .lump })
    }

    /// Each of these differs from the window that closed in one side only.
    @Test(arguments: [
        CGRect(x: 240, y: 200, width: 310, height: 150), CGRect(x: 250, y: 200, width: 310, height: 150),
        CGRect(x: 250, y: 210, width: 300, height: 150),
    ])
    func aWindowElsewhereDoesNotTakeOverTheSnow(frame: CGRect) {
        var snow = Self.snowedIn
        let other = DesktopWindow(id: 77, frame: frame)
        Self.place(other, in: &snow)
        #expect(amount(on: other, in: snow) == 0)
        #expect(count(.lump, in: snow) > 0)
    }

    @Test func aWindowInFrontOfAnotherOfTheSameSizeStartsBare() {
        var snow = Self.snowedIn
        let other = DesktopWindow(id: 77, frame: Self.shaken.frame)
        let before = amount(on: Self.shaken, in: snow)
        snow.setLedges(SnowLedge.ledges(of: [other, Self.shaken, Self.below], in: Self.screen))
        #expect(amount(on: other, in: snow) == 0)
        #expect(amount(on: Self.shaken, in: snow) == before)
    }

    /// macOS lists only the windows of the Space that shows. They are still open.
    @Test func noSnowFallsWhenTheUserSwitchesToAnotherSpace() {
        var snow = Self.snowedIn
        snow.setLedges([])
        #expect(snow.crumbs.isEmpty)
        #expect(snow.drifts.map(\.ledge.window) == [SnowLedge.ground])
    }

    /// A window on the other Space may lie in the same place as one on this Space, like a tab.
    @Test func noSnowFallsWhenTheOtherSpaceHasAWindowInTheSamePlace() {
        var snow = Self.snowedIn
        snow.setLedges(
            SnowLedge.ledges(of: [DesktopWindow(id: 77, frame: Self.below.frame)], in: Self.screen))
        #expect(snow.crumbs.isEmpty)
    }

    /// The window is still open, so its snow doesn't fall, and this screen has nothing to follow.
    @Test func aWindowOnItsWayToAnotherScreenTakesItsSnowAlong() {
        var snow = Self.snowedIn
        let before = amount(on: Self.shaken, in: snow)
        move(&snow, seconds: 1, along: { time in CGVector(dx: 1200 * time, dy: 0) })
        #expect(snow.crumbs.isEmpty)
        #expect(!snow.followsWindow)
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
        move(&snow, seconds: 1, along: { time in CGVector(dx: 1200 * (1 - time), dy: 0) })
        #expect(snow.followsWindow)
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
    }

    @Test func snowBelowAnotherWindowDoesNotFall() {
        var snow = Self.snowedIn
        // The whole edge is covered, then the window closes.
        let front = DesktopWindow(id: 1, frame: Self.shaken.frame.insetBy(dx: -50, dy: -50))
        snow.setLedges(SnowLedge.ledges(of: [front, Self.shaken, Self.below], in: Self.screen))
        #expect(amount(on: Self.shaken, in: snow) > 50)
        snow.setLedges(SnowLedge.ledges(of: [front, Self.below], in: Self.screen))
        #expect(snow.crumbs.isEmpty)
    }

    /// A shake of the covered window neither cracks nor dusts.
    @Test func coveredSnowDoesNotComeOff() {
        var snow = Self.snowedIn
        let front = DesktopWindow(id: 1, frame: Self.shaken.frame.insetBy(dx: -150, dy: -50))
        let before = amount(on: Self.shaken, in: snow)
        for number in 1...30 {
            let shift = shake(Double(number) * Self.frame)
            let window = DesktopWindow(id: Self.shaken.id, frame: Self.shaken.frame.offsetBy(dx: shift.dx, dy: 0))
            snow.setLedges(SnowLedge.ledges(of: [front, window, Self.below], in: Self.screen))
            snow.advance(by: Self.frame, weather: Self.clear)
        }
        #expect(snow.crumbs.isEmpty)
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
    }

    /// For people who get motion sick, nothing flies around.
    @Test func calmSnowFadesWhenShaken() {
        let calm = Weather(amount: 0, isCalm: true)
        var snow = Self.snowedIn
        let before = amount(on: Self.shaken, in: snow)
        move(&snow, seconds: 0.5, in: calm, along: { time in CGVector(dx: 200 * time, dy: 0) })
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
        move(&snow, seconds: 0.5, in: calm, along: shake) { #expect($0.crumbs.isEmpty) }
        let half = amount(on: Self.shaken, in: snow)
        #expect(half < before * 0.8 && half > before * 0.1)
        move(&snow, seconds: 1.5, in: calm, along: shake) { #expect($0.crumbs.isEmpty) }
        #expect(amount(on: Self.shaken, in: snow) < before * 0.05)
        #expect(amount(on: Self.below, in: snow) > 50)
    }

    @Test func calmSnowStaysWhenAWindowOnlyOvershootsItsPlace() {
        var snow = Self.snowedIn
        let before = amount(on: Self.shaken, in: snow)
        // Too far to the right, too far back, and into its place.
        let path = { (time: Double) in
            let (over, back) = (min(max(0, time - 0.3), 0.1), min(max(0, time - 0.4), 0.1))
            return CGVector(dx: 1000 * min(time, 0.3) - 900 * over + 700 * back, dy: 0)
        }
        move(&snow, seconds: 1, in: Weather(amount: 0, isCalm: true), along: path)
        #expect(snow.drifts.contains { $0.motion.turns == 2 })
        #expect(amount(on: Self.shaken, in: snow) > before * 0.99)
    }

    /// The drift is drawn ahead of its window, so a flake on it has to be as well.
    @Test func aLandedFlakeLeadsLikeItsDrift() throws {
        var snow = Self.snowedIn
        func flake(on window: DesktopWindow) -> SnowCrumb? {
            snow.crumbs.first { $0.kind == .flake && $0.window == window.id && $0.left > 0.8 }
        }
        for _ in 0..<6000 where flake(on: Self.shaken) == nil || flake(on: Self.below) == nil {
            snow.advance(by: Self.frame, weather: Weather(amount: 1))
        }
        move(&snow, seconds: 0.3, along: { time in CGVector(dx: 0, dy: 300 * time) })
        let drift = try #require(snow.drifts.first { $0.ledge.window == Self.shaken.id })
        #expect(drift.lead.dy > 2)
        let moving = try #require(snow.crumbs.first { $0.kind == .flake && $0.window == Self.shaken.id })
        #expect(snow.lead(of: moving) == drift.lead)
        let resting = try #require(snow.crumbs.first { $0.kind == .flake && $0.window == Self.below.id })
        #expect(snow.lead(of: resting) == .zero)
        let lump = SnowCrumb(kind: .lump, position: .zero, radius: 5, lifetime: 1, window: Self.shaken.id)
        #expect(snow.lead(of: lump) == .zero)
    }

    @Test func aLandingFlakeThrowsUpSomeDust() throws {
        var snow = Self.snowedIn
        var flake: SnowCrumb?
        for _ in 0..<3000 where flake == nil {
            snow.advance(by: Self.frame, weather: Weather(amount: 1))
            flake = snow.crumbs.first { $0.kind == .flake && $0.window == Self.shaken.id }
        }
        let landed = try #require(flake)
        #expect(count(.dust, in: snow) >= 2)
        #expect(landed.radius > Snowflake(position: .zero, depth: 0.3, sway: 0).radius)
        // It lies on the window and goes along.
        let moved = DesktopWindow(id: Self.shaken.id, frame: Self.shaken.frame.offsetBy(dx: 30, dy: 10))
        let others = snow.crumbs.filter { $0.window != Self.shaken.id }
        Self.place(moved, in: &snow)
        let place = CGPoint(x: landed.position.x + 30, y: landed.position.y + 10)
        #expect(snow.crumbs.contains { $0.kind == .flake && $0.position == place })
        #expect(snow.crumbs.filter { $0.window != Self.shaken.id } == others)
        // A shake throws it off. A flake that lands after the last turn stays.
        move(&snow, seconds: 0.3, along: shake)
        #expect(!snow.crumbs.contains { $0.kind == .flake && $0.window == Self.shaken.id && $0.age > 0.29 })
        // It sinks in after a moment.
        move(&snow, seconds: 60, along: rest)
        #expect(snow.crumbs.isEmpty)
    }

    @Test func calmFlakesLandWithoutDust() {
        var snow = Self.snowedIn
        move(&snow, seconds: 60, in: Weather(amount: 1, isCalm: true), along: rest) { #expect($0.crumbs.isEmpty) }
    }

    /// The screen changes its size when the Dock grows.
    @Test func snowStaysWhenTheScreenChangesItsSize() throws {
        var snow = Self.snowedIn
        let before = snow
        snow.resize(to: Self.screen)
        #expect(snow.drifts == before.drifts)
        snow.resize(to: CGSize(width: 800, height: 560))
        #expect(snow.size.height == 560)
        let ground = try #require(snow.drifts.first)
        #expect(ground.ledge.y == 560)
        #expect(!ground.isEmpty)
        #expect(ground.heights == before.drifts.first?.heights)
        #expect(amount(on: Self.shaken, in: snow) == amount(on: Self.shaken, in: before))
    }

    /// The most that the overlay ever has to draw.
    @Test func thereAreNeverTooManyCrumbs() {
        let wide = CGSize(width: 20000, height: 400)
        let window = DesktopWindow(id: 1, frame: CGRect(x: 0, y: 200, width: 20000, height: 50))
        var snow = Snowfall(size: wide, seed: 5)
        snow.setLedges(SnowLedge.ledges(of: [window], in: wide))
        for _ in 0..<(200 * 20) { snow.advance(by: 1.0 / 20, weather: Weather(amount: 1)) }
        snow.setLedges([])
        #expect(snow.crumbs.count == LooseSnow.most)
    }
}

struct SnowCrumbTests {
    private func crumb(_ kind: SnowCrumb.Kind) -> SnowCrumb {
        SnowCrumb(kind: kind, position: .zero, velocity: CGVector(dx: 100, dy: 0), radius: 2, spin: 2, lifetime: 2)
    }

    @Test func dustIsSlowedDownAndBlownAwayButALumpIsNot() {
        var (dust, lump) = (crumb(.dust), crumb(.lump))
        for _ in 0..<60 {
            dust.advance(by: 1.0 / 60, wind: -100)
            lump.advance(by: 1.0 / 60, wind: -100)
        }
        #expect(dust.velocity.dx < 0)
        #expect(lump.velocity.dx == 100)
        #expect(abs(lump.position.x - 100) < 0.001)
        #expect(lump.position.y > dust.position.y * 3 && dust.position.y > 0)
        #expect(abs(lump.angle - 2) < 0.001)
        #expect(abs(lump.left - 0.5) < 0.001)
    }

    @Test func aNewCrumbHasItsWholeLifeLeft() { #expect(crumb(.dust).left == 1) }
}
