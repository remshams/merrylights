import AppKit
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

/// Keeps the decorations cheap enough to run all day (ADR 0006).
///
/// The limits count the instructions of the thread that draws, in a Debug build, about a quarter above what a frame
/// took when they were set. Each case has a limit for the average frame and one for the worst, so a short spike can't
/// hide in the average. If a feature is worth more, raise its limit in the same commit. `scripts/measure-usage.py`
/// shows the cost on a real screen, including the part that Metal's threads and macOS's window server pay.
@Suite(.serialized) struct PerformanceTests {
    private static let size = CGSize(width: 1920, height: 1080)
    private static let start = Date(timeIntervalSinceReferenceDate: 829_000_000)
    private static let look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0.4)

    private let runtime = Snapshots.makeRuntime()

    // MARK: The cost of a frame

    @Test func calmOverlayFrameIsCheap() throws {
        let overlay = OverlayPlayer(runtime: runtime)
        let screen = try Screen()
        overlay.play(until: Self.settled, on: screen)
        let cost = screen.measure(2 * Self.second, overlay.frame)
        #expect(cost.average < 5.3)
        #expect(cost.worst < 5.4)
        #expect(cost.drawCalls == 1)
    }

    /// The limits after each change. A show's first second has a limit of its own, so a slow start can't hide below
    /// the show's busiest frame.
    nonisolated private static let changes: [(Change, average: Double, worst: Double, firstSecond: Double?)] = [
        (.squall, 9.5, 11, nil), (.windowIsDragged, 14.6, 14.8, nil), (.windowIsShaken, 16.5, 21.5, nil),
        (.windowCloses, 13.7, 21.2, nil), (.groundIsSwept, 17.2, 18.4, nil), (.pointerDives, 16.4, 17.3, nil),
        (.garlandChanges, 8, 58, nil),
        (.surprise(.sleigh, busiest: 8), 16.8, 20.6, 11.4), (.surprise(.burnedOutBulb, busiest: 11), 9, 11.1, 6.8),
        (.surprise(.cat, busiest: 5), 7.7, 9.1, 6.3), (.surprise(.gingerbreadChase, busiest: 6), 8.3, 9, 6.9),
        (.surprise(.train, busiest: 5), 15.8, 16.8, 13.8), (.surprise(.snowballFight, busiest: 10), 7.7, 8.6, 6.3),
        (.surprise(.reindeer, busiest: 5), 7.6, 8.6, 6.2), (.surprise(.northernLights, busiest: 4), 8, 8.9, 6.8),
        (.surprise(.shootingStar, busiest: 3), 7.2, 8.1, 5.9),
        (.surprise(.nutcracker, busiest: 5), 8.4, 10.1, 6.8), (.surprise(.smokerMan, busiest: 10), 8.1, 9.1, 6.7),
        (.surprise(.candlePyramid, busiest: 10), 10.9, 12, 9.4),
        (.surprise(.nikolausBoots, busiest: 10), 9.2, 10.6, 7.5),
        (.surprise(.christkind, busiest: 6), 10.4, 12.2, 7.9), (.surprise(.adventWreath, busiest: 6), 11.8, 16.3, 9.4),
        (.surprise(.candleArch, busiest: 3), 11.5, 13.4, 10), (.surprise(.christmasPickle, busiest: 8), 8.6, 11, 7.7),
        (.surprise(.stuckInChimney, busiest: 7), 8.1, 10.3, 6.8), (.surprise(.penguinRace, busiest: 4), 9, 9.9, 7.7),
        (.surprise(.yeti, busiest: 8), 9.4, 11.6, 6.3), (.surprise(.drone, busiest: 3), 8.2, 9.5, 6.7),
    ]

    @Test func everySurpriseHasLimits() {
        let surprises = Self.changes.compactMap { change -> Surprise? in
            guard case .surprise(let surprise, let busiest) = change.0, change.firstSecond != nil else { return nil }
            #expect(Double(busiest) + Self.busyStretch <= surprise.duration, "\(surprise) ends too soon.")
            return surprise
        }
        #expect(Set(surprises) == Set(Surprise.allCases))
    }

    /// Measures from the change until the overlay is calm again, and on while the charms it touched still swing. Of a
    /// surprise, it measures only the first second and the busiest stretch, which keeps the suite short. The show
    /// still plays to the end of its `Surprise.duration`.
    @Test(arguments: changes)
    func overlayFrameAfterAChangeIsCheap(
        change: Change, average: Double, worst: Double, firstSecond: Double?
    ) throws {
        let (calm, cost) = try costOfFrames(after: change)
        // Without the change in the picture, the test would have nothing to measure. Noise moves a frame by a few
        // hundredths. A dragged window takes along snow that was there before, so it costs the same. If it stood
        // still, `overlayIsFastOnlyWhileSnowMovesFast` would fail.
        if change != .windowIsDragged { #expect(cost.worst > calm.worst * 1.1) }
        #expect(cost.average < average)
        #expect(cost.worst < worst)
        if let firstSecond { #expect(cost.firstSecond < firstSecond) }
        #expect(cost.drawCalls == 1)
    }

    @Test func nightShowFrameIsCheap() throws {
        let scene = NightShowScene(sprites: runtime.sprites)
        let screen = try Screen()
        var number = 0
        func frame() -> [SpriteBatch] {
            // Late enough that the sleigh flies past the moon.
            let time = Double(number) / Double(Self.second) + 5
            number += 1
            scene.advance(size: Self.size, to: time, look: Self.look, isSnowCalm: false)
            return scene.sprites(size: Self.size, time: time, greeting: "Merry Christmas", look: Self.look)
        }
        while number < Self.settled - Self.second { _ = frame() }
        _ = screen.measure(Self.second, frame)
        let cost = screen.measure(2 * Self.second, frame)
        #expect(cost.average < 7)
        #expect(cost.worst < 7.1)
        // One less means that a part was missing, for example the sleigh, and the cost is too low.
        #expect(cost.drawCalls == 6)
    }

    /// Plays the overlay until it settles and measures a second of it. Then makes the change and measures at least a
    /// second after it, until the overlay is calm again.
    private func costOfFrames(after change: Change) throws -> (calm: FrameCosts, changed: FrameCosts) {
        let overlay = OverlayPlayer(runtime: runtime)
        let screen = try Screen()
        if change.needsWindows { overlay.windows = Self.windows }
        // Snow needs a couple of minutes to pile up on the windows.
        overlay.play(until: change.needsWindows ? 120 * Self.second : Self.settled, on: screen)
        let calm = screen.measure(Self.second, overlay.frame)
        overlay.apply(change)
        var changed = screen.measure(
            change.needsWindows ? Int(FrameRate.following.rawValue) : Self.second, overlay.frame)
        var played = Self.second
        if case .surprise(_, let busiest) = change {
            while played < busiest * Self.second {
                overlay.advance()
                played += 1
            }
            changed.append(screen.measure(Int(Self.busyStretch) * Self.second, overlay.frame))
            played += Int(Self.busyStretch) * Self.second
        }
        // A minute is longer than any show, and a change that never calms down fails instead of running forever.
        while !overlay.isCalm, played < 60 * Self.second {
            if case .surprise = change { overlay.advance() } else { changed.append(screen.measure(1, overlay.frame)) }
            played += 1
        }
        #expect(overlay.isCalm, "The overlay doesn't calm down after the change.")
        return (calm, changed)
    }

    /// The frames of a second at the rate of the calm overlay. The tests play everything at this rate, except a window
    /// that moves.
    private static let second = Int(FrameRate.smooth.rawValue)
    /// Ten seconds in, snow falls everywhere.
    private static let settled = 10 * second
    /// The seconds of a surprise's busiest stretch that the tests measure.
    nonisolated private static let busyStretch = 2.0

    /// Two wide windows, because more snow costs more. What comes off the first one lands on the second.
    private static let windows = [
        DesktopWindow(id: 1, frame: CGRect(x: 200, y: 300, width: 1500, height: 400)),
        DesktopWindow(id: 2, frame: CGRect(x: 100, y: 750, width: 1700, height: 250)),
    ]

    enum Change: Equatable, Sendable, CustomTestStringConvertible {
        /// A blizzard, as after the user shakes the pointer.
        case squall
        /// The snow goes along with a window that the user moves for a second.
        case windowIsDragged
        /// The user shakes a window for a second, and its snow comes off.
        case windowIsShaken
        /// The snow of a window falls all at once.
        case windowCloses
        /// The pointer sweeps the snow on the ground from one side to the other.
        case groundIsSwept
        /// The pointer dives onto the snow on the ground.
        case pointerDives
        /// The garland is laid out again.
        case garlandChanges
        /// A surprise starts. `busiest` is the second of the show where its busiest stretch starts.
        case surprise(Surprise, busiest: Int)

        var needsWindows: Bool {
            [.windowIsDragged, .windowIsShaken, .windowCloses, .groundIsSwept, .pointerDives].contains(self)
        }

        /// How far from its first place a window is after some seconds.
        func shift(after seconds: Double) -> CGFloat? {
            switch self {
            case .windowIsDragged: 200 * seconds
            case .windowIsShaken: 85 * sin(seconds * 3.6 * 2 * .pi)
            default: nil
            }
        }

        /// Where the pointer is after some seconds.
        func pointer(after seconds: Double) -> CGPoint? {
            switch self {
            case .groundIsSwept: CGPoint(x: 40 + 1840 * seconds, y: PerformanceTests.size.height - 10)
            case .pointerDives: CGPoint(x: 900, y: 400 + 2500 * seconds)
            default: nil
            }
        }

        var testDescription: String {
            switch self {
            case .squall: "squall"
            case .windowIsDragged: "window is dragged"
            case .windowIsShaken: "window is shaken"
            case .windowCloses: "window closes"
            case .groundIsSwept: "ground is swept"
            case .pointerDives: "pointer dives"
            case .garlandChanges: "garland changes"
            case .surprise(let surprise, _): surprise.rawValue
            }
        }
    }

    /// Plays the overlay of one screen.
    private final class OverlayPlayer {
        private let scene: ScreenScene
        private var decorations = Decorations(
            look: PerformanceTests.look, showsGarland: true, weather: Weather(amount: 0.45, wind: 20),
            squallCount: 0, performance: nil)
        var windows: [DesktopWindow] = [] {
            didSet { hasNewWindows = true }
        }
        private var number = 0
        private var date = PerformanceTests.start
        private var hasNewWindows = false
        private var movement: (change: Change, start: Date)?

        init(runtime: HolidayRuntime) { scene = ScreenScene(sprites: runtime.sprites) }

        /// The rate at which the overlay would draw now.
        var frameRate: FrameRate { scene.frameRate(for: decorations.performance?.surprise) }

        /// True when nothing moves fast and no surprise plays.
        var isCalm: Bool { decorations.performance == nil && frameRate == .smooth }

        func apply(_ change: Change) {
            switch change {
            case .squall: decorations.squallCount += 1
            case .windowIsDragged, .windowIsShaken, .groundIsSwept, .pointerDives: movement = (change, date)
            case .windowCloses: windows.removeFirst()
            case .garlandChanges: decorations.look.garland = GarlandPreset.northPole.garland
            case .surprise(let surprise, _): decorations.performance = Performance(surprise: surprise, start: date)
            }
        }

        /// Moves on to frame `end` and draws only the last second before it, which loads the pictures.
        func play(until end: Int, on screen: Screen) {
            while number < end - PerformanceTests.second { advance() }
            _ = screen.measure(end - number, frame)
        }

        /// Moves to the next frame and describes it. A surprise in front of the garland draws a picture of its own,
        /// like its view does in the overlay's window. Making a new picture each frame costs a little more than the
        /// view, which keeps its canvas.
        func frame() -> [SpriteBatch] {
            advance()
            if let performance = decorations.performance, !performance.surprise.isSky {
                _ = Canvas { context, size in
                    self.scene.drawSurprise(self.decorations, in: context, size: size, date: self.date)
                }
                .cgImage(size: PerformanceTests.size, scale: 1)
            }
            return scene.sprites(decorations, size: PerformanceTests.size, date: date)
        }

        /// Moves to the next frame without describing it.
        func advance() {
            number += 1
            let rate = movement != nil || scene.isFast ? FrameRate.following : .smooth
            date.addTimeInterval(1 / Double(rate.rawValue))
            // The surprise's store ends the show.
            if let performance = decorations.performance,
                performance.elapsed(at: date) >= performance.surprise.duration
            {
                decorations.performance = nil
            }
            moveWindow()
            decorations.weather.pointer = movement.flatMap {
                $0.change.pointer(after: date.timeIntervalSince($0.start))
            }
            scene.advance(decorations, size: PerformanceTests.size, to: date)
            if hasNewWindows { placeWindows() }
        }

        private func moveWindow() {
            guard let (change, start) = movement else { return }
            let seconds = date.timeIntervalSince(start)
            guard seconds <= 1 else { return movement = nil }
            guard let shift = change.shift(after: seconds) else { return }
            let home = PerformanceTests.windows[0]
            windows[0] = DesktopWindow(id: home.id, frame: home.frame.offsetBy(dx: shift, dy: 0))
            placeWindows()
        }

        private func placeWindows() {
            scene.setLedges(SnowLedge.ledges(of: windows, in: PerformanceTests.size))
            hasNewWindows = false
        }
    }

    /// Draws frames on a layer the size of the screen and counts the instructions of each.
    private struct Screen {
        private let renderer: SpriteRenderer
        private let layer = CAMetalLayer()

        init() throws {
            renderer = try #require(SpriteRenderer.shared)
            layer.device = renderer.device
            layer.drawableSize = PerformanceTests.size
        }

        /// Makes and draws `count` frames.
        func measure(_ count: Int, _ makeFrame: () -> [SpriteBatch]) -> FrameCosts {
            var costs = FrameCosts()
            for _ in 0..<count {
                var drawCalls = 0
                let cost = instructions {
                    autoreleasepool {
                        let frame = makeFrame()
                        renderer.draw(frame, on: layer, size: PerformanceTests.size)
                        drawCalls = frame.count { !$0.sprites.isEmpty }
                    }
                }
                #expect(cost > 0, "The Mac doesn't count instructions.")
                costs.frames.append(cost / 1_000_000)
                costs.drawCalls = max(costs.drawCalls, drawCalls)
            }
            return costs
        }
    }

    /// The millions of instructions that each frame took, and the most batches that a frame drew.
    private struct FrameCosts {
        var frames: [Double] = []
        var drawCalls = 0

        /// Not a number without frames, so no limit holds.
        var average: Double { frames.reduce(0, +) / Double(frames.count) }
        var worst: Double { frames.max() ?? .nan }
        var firstSecond: Double { frames.prefix(PerformanceTests.second).max() ?? .nan }

        mutating func append(_ other: FrameCosts) {
            frames += other.frames
            drawCalls = max(drawCalls, other.drawCalls)
        }
    }

    // MARK: The number of frames

    /// Each frame also costs time in the window server, however little changes. Fewer frames would save more, but below 20
    /// a second snow and lights visibly jump.
    @Test func backgroundScenesDrawJustEnoughFrames() {
        #expect(FrameRate.smooth.rawValue == 20)
        let scene = ScreenScene(sprites: runtime.sprites)
        let decorations = Decorations(
            look: Self.look, showsGarland: true, weather: Weather(amount: 0.45, wind: 20), squallCount: 0,
            performance: nil)
        scene.advance(decorations, size: Self.size, to: Self.start)
        #expect(scene.frameRate(for: nil) == .smooth)
        #expect(scene.frameRate(for: .northernLights) == .smooth)
        #expect(scene.frameRate(for: .sleigh) == .lively)
    }

    /// Snow on a moving window lags behind at a lower rate, and a sweep would jump. But the overlay
    /// must not stay at this one.
    @Test(arguments: [Change.windowIsDragged, .windowIsShaken, .groundIsSwept, .pointerDives])
    func overlayIsFastOnlyWhileSnowMovesFast(change: Change) throws {
        let overlay = OverlayPlayer(runtime: runtime)
        overlay.windows = Self.windows
        for _ in 0..<(120 * Self.second) { overlay.advance() }
        #expect(overlay.frameRate == .smooth)
        overlay.apply(change)
        for _ in 0..<Int(FrameRate.following.rawValue / 3) { overlay.advance() }
        #expect(overlay.frameRate == .following)
        // The second half of the movement, and then long enough for lumps to fall off the screen.
        for _ in 0..<Int(FrameRate.following.rawValue * 4) { overlay.advance() }
        #expect(overlay.frameRate == .smooth)
    }

    /// Only a push may speed up the overlay. The breeze goes on all day.
    @Test func strongestBreezeDoesNotSpeedUpTheOverlay() {
        let scene = ScreenScene(sprites: runtime.sprites)
        runtime.snow.windiness = 1
        var look = Self.look
        look.wind = runtime.snow.breeze
        let decorations = Decorations(
            look: look, showsGarland: true, weather: Weather(amount: 0), squallCount: 0, performance: nil)
        var fastFrames = 0
        for number in 0..<4000 {
            scene.advance(
                decorations, size: Self.size, to: Self.start.addingTimeInterval(Double(number) / Double(Self.second)))
            // New charms swing for a few seconds until they settle in the wind.
            if number > 200, scene.frameRate(for: nil) != .smooth { fastFrames += 1 }
        }
        #expect(fastFrames == 0)
    }

    @Test func lightsTurnedOffInMidSwingCalmDown() {
        let scene = ScreenScene(sprites: runtime.sprites)
        var decorations = Decorations(
            look: Self.look, showsGarland: true, weather: Weather(amount: 0), squallCount: 0, performance: nil)
        for number in 0..<30 {
            // The pointer brushes along the top charms.
            decorations.look.pointer = CGPoint(x: 400 + number * 20, y: 30)
            scene.advance(decorations, size: Self.size, to: Self.start.addingTimeInterval(Double(number) / 30))
        }
        #expect(scene.frameRate(for: nil) == .lively)
        decorations.showsGarland = false
        scene.advance(decorations, size: Self.size, to: Self.start.addingTimeInterval(1))
        #expect(scene.frameRate(for: nil) == .smooth)
    }

    /// A view draws nothing at all while the display sleeps, so only a visible one must draw.
    @Test(arguments: [.smooth, nil] as [FrameRate?])
    func viewDrawsNoMoreThanItsRate(rate: FrameRate?) async throws {
        var frames = 0
        let view = SpriteView(frameRate: rate) { _, _ in
            frames += 1
            return []
        }
        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: 50, height: 50), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.contentView = view
        panel.orderFrontRegardless()
        defer { panel.close() }
        let began = ContinuousClock.now
        try await Task.sleep(for: .seconds(1))
        let seconds = (ContinuousClock.now - began) / .seconds(1)
        // The screen rounds the rate to one it can show, for example 25 at 75 Hz.
        #expect(Double(frames) <= Double(rate?.rawValue ?? 0) * 1.3 * seconds)
        if rate != nil, panel.occlusionState.contains(.visible) { #expect(frames > 0) }
    }

    @Test func overlayStandsStillWhenNobodySeesIt() async throws {
        let others = Set(NSApp.windows)
        let overlay = OverlayController(
            garland: runtime.garland, snow: runtime.snow, surprises: runtime.surprises, season: runtime.season,
            sprites: runtime.sprites, look: { Self.look })
        overlay.update(isHidden: false)
        let panels = NSApp.windows.filter { !others.contains($0) }
        let views = panels.flatMap { $0.contentView?.subviews ?? [] }.compactMap { $0 as? SpriteView }
        #expect(!views.isEmpty)
        #expect(panels.filter(\.isVisible).count == panels.count)

        // The window server needs a moment before it reports the new window as visible.
        try await Task.sleep(for: .seconds(0.3))
        overlay.update(isHidden: false)
        // Behind a sleeping display or a full-screen app, no panel is visible and no view may draw.
        #expect(views.map(\.frameRate) == panels.map { $0.occlusionState.contains(.visible) ? .smooth : nil })

        overlay.update(isHidden: true)
        #expect(panels.filter(\.isVisible).isEmpty)
        #expect(views.compactMap(\.frameRate).isEmpty)

        runtime.garland.isOn = false
        runtime.snow.isOn = false
        overlay.update(isHidden: false)
        #expect(panels.filter(\.isVisible).isEmpty)
        #expect(views.compactMap(\.frameRate).isEmpty)
    }

    /// The windows of two Spaces trade places within a moment.
    @Test(arguments: [true, false])
    func overlayIsFastWhileTheUserSwitchesSpaces(isSnowOn: Bool) async throws {
        runtime.snow.isOn = isSnowOn
        let others = Set(NSApp.windows)
        let overlay = OverlayController(
            garland: runtime.garland, snow: runtime.snow, surprises: runtime.surprises, season: runtime.season,
            sprites: runtime.sprites, look: { Self.look })
        overlay.update(isHidden: false)
        let panels = NSApp.windows.filter { !others.contains($0) }
        defer { panels.forEach { $0.close() } }
        // The window server needs a moment before it reports the new window as visible, and the first frame makes snow.
        for _ in 0..<2 {
            try await Task.sleep(for: .seconds(0.3))
            overlay.update(isHidden: false)
        }
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        overlay.update(isHidden: false)
        for panel in panels where panel.occlusionState.contains(.visible) {
            let view = try #require(panel.contentView?.subviews.compactMap { $0 as? SpriteView }.first)
            #expect(view.frameRate == (isSnowOn ? .following : .smooth))
        }
    }
}
