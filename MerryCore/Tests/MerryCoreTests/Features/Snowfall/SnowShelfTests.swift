import CoreGraphics
import Testing

@testable import MerryCore

/// Snow on windows whose Space the user leaves and comes back to.
struct SnowShelfTests {
    private static let screen = CGSize(width: 800, height: 600)
    private static let window = DesktopWindow(id: 9, frame: CGRect(x: 250, y: 200, width: 300, height: 150))
    private static let other = DesktopWindow(id: 4, frame: CGRect(x: 100, y: 420, width: 600, height: 150))
    private static let clear = Weather(amount: 0)
    private static let snowy = Weather(amount: 0.5)

    /// A Space with a single snowed-in window, and nothing in the air.
    private static let snowedIn: Snowfall = {
        var snow = Snowfall(size: screen, seed: 5)
        show([window], in: &snow)
        pass(200, in: Weather(amount: 1), &snow)
        pass(40, in: clear, &snow)
        return snow
    }()

    private static func show(_ windows: [DesktopWindow], in snow: inout Snowfall) {
        snow.setLedges(SnowLedge.ledges(of: windows, in: screen))
    }

    private static func pass(_ seconds: Double, in weather: Weather, _ snow: inout Snowfall) {
        for _ in 0..<Int((seconds * 30).rounded()) { snow.advance(by: 1.0 / 30, weather: weather) }
    }

    /// The average height of the snow on a window.
    private func height(on window: DesktopWindow, in snow: Snowfall) -> CGFloat {
        let heights = snow.drifts.filter { $0.ledge.window == window.id }.flatMap(\.heights)
        return heights.reduce(0, +) / CGFloat(max(1, heights.count))
    }

    /// The user goes to another Space, and macOS announces it.
    private func leave(_ snow: inout Snowfall, to windows: [DesktopWindow] = []) {
        snow.noticeSpaceSwitch()
        Self.show(windows, in: &snow)
    }

    @Test func noSnowFallsFromTheOnlyWindowOfASpace() {
        var snow = Self.snowedIn
        leave(&snow, to: [Self.other])
        #expect(snow.crumbs.isEmpty)
        #expect(height(on: Self.other, in: snow) == 0)
    }

    @Test func theWindowHasItsSnowWhenTheUserIsBack() {
        var snow = Self.snowedIn
        let before = height(on: Self.window, in: snow)
        #expect(before > 2)
        leave(&snow)
        Self.show([Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) == before)
    }

    /// The windows of a Space slide in from the side. That is no shake.
    @Test func theSnowSlidesInWithItsWindow() throws {
        var snow = Self.snowedIn
        leave(&snow)
        Self.pass(5, in: Self.clear, &snow)
        #expect(!snow.followsWindow)
        for x in stride(from: -900.0, through: 0, by: 100) {
            let frame = Self.window.frame.offsetBy(dx: x, dy: 0)
            Self.show([DesktopWindow(id: Self.window.id, frame: frame)], in: &snow)
            #expect(snow.followsWindow)
            snow.advance(by: 1.0 / 60, weather: Self.clear)
        }
        #expect(snow.crumbs.isEmpty)
        let drift = try #require(snow.drifts.last)
        #expect(drift.ledge.left == Self.window.frame.minX)
        #expect(drift.motion.turns == 0)
    }

    /// macOS lists the windows of the other Space for a moment when the user only peeks at it.
    @Test func aPeekAtASpaceLeavesItsSnow() {
        var snow = Self.snowedIn
        let before = height(on: Self.window, in: snow)
        leave(&snow, to: [Self.other])
        Self.pass(5, in: Self.clear, &snow)
        Self.show([Self.other, Self.window], in: &snow)
        Self.show([Self.other], in: &snow)
        #expect(snow.crumbs.isEmpty)
        Self.show([Self.other, Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) > before * 0.99)
    }

    /// Both Spaces have a window in the same place, which looks like a tab.
    @Test func aWindowInTheSamePlaceOnAnotherSpaceStartsBare() {
        var snow = Self.snowedIn
        let twin = DesktopWindow(id: 77, frame: Self.window.frame)
        leave(&snow, to: [twin])
        #expect(height(on: twin, in: snow) == 0)
        leave(&snow, to: [Self.window])
        #expect(height(on: Self.window, in: snow) > 2)
    }

    /// A picture of the window fills the screen before macOS announces the new Space.
    @Test func aWindowThatGoesToFullScreenKeepsItsSnow() {
        var snow = Self.snowedIn
        let before = height(on: Self.window, in: snow)
        // The screen has a menu bar above the overlay and the Dock below it.
        let picture = DesktopWindow(id: 77, frame: CGRect(x: 0, y: -30, width: 800, height: 700))
        Self.show([picture], in: &snow)
        #expect(snow.crumbs.isEmpty)
        Self.show([Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) == before)
    }

    /// The picture never comes back, so it takes no room from windows that do.
    @Test func manyTripsToFullScreenLeaveTheSnowOfOtherSpaces() {
        var snow = Self.snowedIn
        leave(&snow)
        for trip in 0...SnowShelf.most {
            Self.show([DesktopWindow(id: 100 + trip, frame: CGRect(origin: .zero, size: Self.screen))], in: &snow)
            leave(&snow)
        }
        Self.show([Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) > 2)
    }

    /// While in full screen, the window carries its snow along. A bare one has room on the shelf too.
    @Test func snowGoesToFullScreenAndBack() {
        var snow = Self.snowedIn
        let before = height(on: Self.window, in: snow)
        leave(&snow, to: [DesktopWindow(id: Self.window.id, frame: CGRect(origin: .zero, size: Self.screen))])
        leave(&snow, to: [Self.other])
        leave(&snow, to: [Self.window])
        // Stretching the snow to the full screen and back smooths it a little.
        #expect(abs(height(on: Self.window, in: snow) - before) < 0.01 * before)
        Self.pass(600, in: Self.snowy, &snow)
        leave(&snow, to: [Self.other])
        #expect(height(on: Self.other, in: snow) > 2)
    }

    /// A window beside the screen that stood still is on another screen.
    @Test func aWindowThatStoodBesideTheScreenDropsItsSnow() {
        var snow = Self.snowedIn
        let frame = Self.window.frame.offsetBy(dx: 800, dy: 0)
        Self.show([DesktopWindow(id: Self.window.id, frame: frame)], in: &snow)
        Self.pass(WindowMotion.restAfter * 1.1, in: Self.clear, &snow)
        Self.show([], in: &snow)
        Self.show([Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) == 0)
    }

    /// The user switches tabs on the screen to the right, where nothing slides.
    @Test func tabsOnAnotherScreenTakeNoRoom() {
        var snow = Self.snowedIn
        leave(&snow)
        Self.pass(5, in: Self.clear, &snow)
        for tab in 0...SnowShelf.most {
            let frame = CGRect(x: 900, y: 200, width: 500, height: 300)
            Self.show([DesktopWindow(id: 100 + tab, frame: frame)], in: &snow)
            Self.show([], in: &snow)
        }
        Self.show([Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) > 2)
    }

    /// The list may lose a window that slid away before the app hears about the switch.
    @Test(arguments: [(-300.0, true), (-299, false), (800, true), (799, false)])
    func aWindowThatSlidAwayKeepsItsSnow(left: Double, isKept: Bool) {
        var snow = Self.snowedIn
        let frame = CGRect(origin: CGPoint(x: left, y: 200), size: Self.window.frame.size)
        Self.show([DesktopWindow(id: Self.window.id, frame: frame)], in: &snow)
        Self.pass(WindowMotion.restAfter * 0.9, in: Self.clear, &snow)
        Self.show([], in: &snow)
        Self.show([Self.window], in: &snow)
        #expect((height(on: Self.window, in: snow) > 2) == isKept)
    }

    @Test(arguments: [
        CGRect(x: 1, y: 0, width: 799, height: 600), CGRect(x: 0, y: 0, width: 799, height: 600),
        CGRect(x: 0, y: 1, width: 800, height: 599),
    ])
    func aWindowThatDoesNotFillTheScreenIsNoSwitch(frame: CGRect) {
        var snow = Self.snowedIn
        Self.show([DesktopWindow(id: 77, frame: frame)], in: &snow)
        #expect(!snow.crumbs.isEmpty)
    }

    /// The old windows leave macOS's list a moment after it announced the switch.
    @Test func aWindowThatClosesLaterDropsItsSnow() {
        var (early, late) = (Self.snowedIn, Self.snowedIn)
        early.noticeSpaceSwitch()
        Self.pass(0.4, in: Self.clear, &early)
        #expect(early.followsWindow)
        Self.show([], in: &early)
        #expect(early.crumbs.isEmpty)
        late.noticeSpaceSwitch()
        Self.pass(0.6, in: Self.clear, &late)
        #expect(!late.followsWindow)
        Self.show([], in: &late)
        #expect(!late.crumbs.isEmpty)
    }

    /// The user hid an app or quit it.
    @Test func windowsThatLeaveTogetherWithoutASwitchComeBackBare() {
        var snow = Self.snowedIn
        Self.show([Self.window, Self.other], in: &snow)
        Self.show([], in: &snow)
        Self.show([Self.window, Self.other], in: &snow)
        #expect(height(on: Self.window, in: snow) == 0)
    }

    /// Flakes pile up on a window that shows. The shelf has to come to the same.
    @Test(arguments: [3.0, 15.0])
    func snowPilesUpAsFastAsOnAWindowThatShows(minutes: Double) {
        var (away, here) = (Self.snowedIn, Self.snowedIn)
        leave(&away)
        Self.pass(minutes * 60, in: Self.snowy, &away)
        Self.pass(minutes * 60, in: Self.snowy, &here)
        Self.show([Self.window], in: &away)
        let (counted, real) = (height(on: Self.window, in: away), height(on: Self.window, in: here))
        #expect(real > height(on: Self.window, in: Self.snowedIn) * 1.2)
        #expect(abs(counted / real - 1) < 0.15, "\(counted) instead of \(real)")
    }

    /// Nothing falls on the window, or too little to show, so its snow only melts.
    @Test(arguments: [clear, Weather(amount: 1, isCalm: true)])
    func snowMeltsWhileTheUserIsAway(weather: Weather) {
        var (away, here) = (Self.snowedIn, Self.snowedIn)
        leave(&away)
        Self.pass(300, in: weather, &away)
        Self.pass(300, in: Self.clear, &here)
        Self.show([Self.window], in: &away)
        #expect(abs(height(on: Self.window, in: away) - height(on: Self.window, in: here)) < 0.001)
    }

    @Test func snowThatNoLongerSettlesMeltsOnEverySpace() {
        var snow = Self.snowedIn
        leave(&snow)
        Self.pass(30, in: Weather(amount: 1, settles: false), &snow)
        Self.show([Self.window], in: &snow)
        #expect(height(on: Self.window, in: snow) < 0.001)
    }

    /// Windows that closed on another Space never come back.
    @Test func theOldestSnowMakesRoom() {
        func ledge(_ window: Int) -> SnowLedge {
            SnowLedge(window: window, left: 0, right: 300, y: 200, bottom: 300, deepest: 13, open: [0...300])
        }
        var shelf = SnowShelf()
        for window in 0...SnowShelf.most { shelf.keep(SnowDrift(ledge: ledge(window))) }
        #expect(!shelf.holds(0))
        #expect((1...SnowShelf.most).allSatisfy(shelf.holds))
        #expect(shelf.take(for: ledge(1)) != nil)
        #expect(!shelf.holds(1))
    }
}
