import AppKit
import Testing

@testable import MerryCore
@testable import Merrylights

/// Keeps the decorations cheap enough to run all day (ADR 0006).
///
/// The costs are for what shows all day, not for a surprise or a squall, which are over in a minute. They count the
/// instructions of our own code that moves and describes a frame, in a Debug build. They leave out `SpriteRenderer`,
/// because macOS takes about a million more there in some frames, at random. Without it, a cost repeats within three
/// percent, however busy the Mac is, so the limits are only a tenth above it. `scripts/measure-usage.py` shows the
/// cost on a real screen, including the part that drawing, Metal's threads and macOS's window server pay.
///
/// When a cost goes over its limit, find out what made the frames more expensive. If a feature is worth more, raise its
/// limit in the same commit.
@Suite(.serialized) struct PerformanceTests {
    private static let size = CGSize(width: 1920, height: 1080)
    private static let start = Date(timeIntervalSinceReferenceDate: 829_000_000)
    private static let look = look(.classic)

    private static func look(_ preset: GarlandPreset) -> GarlandLook {
        GarlandLook(garland: preset.garland, size: 46, wind: 0.4)
    }

    private let runtime = Snapshots.makeRuntime()

    // MARK: The cost of a frame

    /// The garlands that hang up by themselves, one for each occasion. More charms of "Midnight" glow, so it costs more.
    @Test(arguments: [
        (GarlandPreset.classic, Scene.garland, limit: 2.4), (.classic, .garlandAndSnow, limit: 6.3),
        (.classic, .garlandAndSnowOnWindows, limit: 12), (.midnight, .garland, limit: 2.6),
        (.midnight, .garlandAndSnow, limit: 6.5), (.midnight, .garlandAndSnowOnWindows, limit: 12.4),
    ])
    func overlayFrameIsCheap(preset: GarlandPreset, scene: Scene, limit: Double) {
        let overlay = OverlayPlayer(runtime: runtime, look: Self.look(preset), showsSnow: scene != .garland)
        if scene == .garlandAndSnowOnWindows { overlay.windows = Self.windows }
        let cost = averageCost(advance: overlay.advance, sprites: overlay.sprites)
        check(cost, of: "\(scene), \(preset)", limit: limit, drawCalls: 1)
    }

    /// What the night show shows for a long time. The rockets go by the clock, so each night has a date.
    enum Night {
        case christmas, newYear, lastHourOfTheYear, bigShow

        /// When the measurement starts, at no small show.
        var date: Date {
            let (day, hour, minute) =
                switch self {
                case .christmas: (16, 20, 0)
                case .newYear: (28, 20, 0)
                case .lastHourOfTheYear: (31, 23, 42)
                case .bigShow: (32, 0, 5)
                }
            let parts = DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)
            return Calendar.current.date(from: parts) ?? .distantPast
        }
    }

    /// One draw call less means that a part is missing. At New Year that's the sleigh, and rockets bring two: their
    /// sparks and the land in front of them.
    @Test(arguments: [
        (Night.christmas, GarlandPreset.classic, limit: 6.1, drawCalls: 6),
        (.newYear, .midnight, limit: 6.4, drawCalls: 7),
        (.lastHourOfTheYear, .midnight, limit: 7.2, drawCalls: 7), (.bigShow, .midnight, limit: 9.3, drawCalls: 7),
    ])
    func nightShowFrameIsCheap(night: Night, preset: GarlandPreset, limit: Double, drawCalls: Int) {
        let look = Self.look(preset)
        let store = runtime.nightShow
        runtime.occasions.choice = .automatic
        let start = night.date.addingTimeInterval(-Double(Self.settled) / Double(Self.second))
        let scene = NightShowScene(sprites: runtime.sprites)
        var time = 0.0
        let cost = averageCost {
            time += 1 / Double(Self.second)
            scene.advance(
                size: Self.size, to: time, date: start.addingTimeInterval(time), look: look, isSnowCalm: false)
        } sprites: {
            let date = start.addingTimeInterval(time)
            return scene.sprites(
                size: Self.size, time: time, village: store.village(on: date), churchClock: ChurchClock(at: date),
                rockets: store.rockets(at: date), greeting: "Merry Christmas", look: look)
        }
        check(cost, of: "night show, \(night)", limit: limit, drawCalls: drawCalls)
    }

    /// The overlay looks for them in every frame while a mouse button is down. The windows lie in a pile, each a bit
    /// lower than the one in front, so every window covers the edges of those behind it.
    @Test func findingLedgesOnManyWindowsIsCheap() {
        let windows = (0..<20).map { index in
            DesktopWindow(id: index, frame: CGRect(x: 300 + 10 * index, y: 100 + 20 * index, width: 1000, height: 600))
        }
        // The first look also pays for what Swift prepares once.
        var ledges = SnowLedge.ledges(of: windows, in: Self.size)
        let cost = instructions { ledges = SnowLedge.ledges(of: windows, in: Self.size) } / 1_000_000
        #expect(ledges.map(\.open.isEmpty) == [false] + Array(repeating: true, count: 19))
        guard !isVirtualMac else { return print("No cost of ledges, because a virtual Mac doesn't count.") }
        let summary = "Finding the ledges of 20 windows costs \(String(format: "%.2f", cost)) million instructions."
        print(summary)
        #expect(cost > 0 && cost < 3.3, "\(summary)")
    }

    /// Plays a scene until it settles. Then takes the average cost of a frame, in millions of instructions, and the
    /// most draw calls that a frame needs.
    private func averageCost(
        advance: () -> Void, sprites: () -> [SpriteBatch]
    ) -> (instructions: Double, drawCalls: Int) {
        for _ in 0..<Self.settled { advance() }
        // The first picture of the night show draws the village, the sleigh and the greeting.
        _ = sprites()
        var (total, drawCalls) = (0.0, 0)
        for _ in 0..<Self.measured {
            var frame: [SpriteBatch] = []
            total += instructions {
                advance()
                frame = sprites()
            }
            drawCalls = max(drawCalls, frame.count { !$0.sprites.isEmpty })
        }
        return (total / Double(Self.measured) / 1_000_000, drawCalls)
    }

    private func check(
        _ cost: (instructions: Double, drawCalls: Int), of name: String, limit: Double, drawCalls: Int,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        #expect(cost.drawCalls == drawCalls, sourceLocation: sourceLocation)
        guard !isVirtualMac else {
            return print("No cost of \(name), because a virtual Mac doesn't count instructions.")
        }
        let summary = "A frame of \(name) costs \(String(format: "%.2f", cost.instructions)) million instructions."
        print(summary)
        #expect(
            cost.instructions < limit,
            "\(summary) Find out what made it more expensive before you raise the limit.",
            sourceLocation: sourceLocation)
        // Far below the limit, a part of the picture is missing, or the limit is too loose to notice anything.
        #expect(
            cost.instructions > limit * 0.8, "\(summary) Lower the limit if that's right.",
            sourceLocation: sourceLocation)
    }

    /// What the overlay shows all day.
    enum Scene {
        case garland, garlandAndSnow, garlandAndSnowOnWindows
    }

    /// The frames of a second at the rate of the calm overlay. The tests play everything at this rate, except a window
    /// that moves.
    private static let second = Int(FrameRate.smooth.rawValue)
    /// The frames until enough snow lies on the ground and the windows. Fewer would make the scenes look too cheap.
    private static let settled = 120 * second
    /// The night show's sleigh flies past the moon at some time in half a minute, and on a quiet day of New Year one
    /// rocket rises in this time.
    private static let measured = RocketTimetable.quietPause * second

    /// Two wide windows, because more snow costs more. What comes off the first one lands on the second.
    private static let windows = [
        DesktopWindow(id: 1, frame: CGRect(x: 200, y: 300, width: 1500, height: 400)),
        DesktopWindow(id: 2, frame: CGRect(x: 100, y: 750, width: 1700, height: 250)),
    ]

    /// What makes the overlay draw more frames for a while.
    enum Change: Sendable {
        /// A blizzard, as after the user shakes the pointer.
        case squall
        case surprise(Surprise)
        /// The snow goes along with a window that the user moves for a second.
        case windowIsDragged
        /// The user shakes a window for a second, and its snow comes off.
        case windowIsShaken
        /// The pointer sweeps the snow on the ground from one side to the other.
        case groundIsSwept
        /// The pointer dives onto the snow on the ground.
        case pointerDives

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
    }

    /// Plays the overlay of one screen.
    private final class OverlayPlayer {
        private let scene: ScreenScene
        private var decorations: Decorations
        var windows: [DesktopWindow] = [] {
            didSet { hasNewWindows = true }
        }
        private var date = PerformanceTests.start
        private var hasNewWindows = false
        private var movement: (change: Change, start: Date)?

        init(runtime: HolidayRuntime, look: GarlandLook = PerformanceTests.look, showsSnow: Bool = true) {
            scene = ScreenScene(sprites: runtime.sprites)
            decorations = Decorations(
                look: look, showsGarland: true,
                weather: Weather(amount: showsSnow ? 0.45 : 0, wind: 20), squallCount: 0, performance: nil)
        }

        /// The rate at which the overlay would draw now.
        var frameRate: FrameRate { scene.frameRate(for: decorations.performance?.surprise) }

        func apply(_ change: Change) {
            switch change {
            case .squall: decorations.squallCount += 1
            case .surprise(let surprise): decorations.performance = Performance(surprise: surprise, start: date)
            case .windowIsDragged, .windowIsShaken, .groundIsSwept, .pointerDives: movement = (change, date)
            }
        }

        func stopSurprise() { decorations.performance?.stop(at: date) }

        func sprites() -> [SpriteBatch] { scene.sprites(decorations, size: PerformanceTests.size, date: date) }

        /// Moves to the next frame.
        func advance() {
            let rate = movement != nil || scene.isFast ? FrameRate.following : .smooth
            date.addTimeInterval(1 / Double(rate.rawValue))
            // The surprise's store ends the show.
            if let performance = decorations.performance,
                performance.elapsed(at: date) >= performance.surprise.duration
                    || (performance.sinceStop(at: date) ?? 0) >= Performance.farewell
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
    func overlayIsFastOnlyWhileSnowMovesFast(change: Change) {
        let overlay = OverlayPlayer(runtime: runtime)
        overlay.windows = Self.windows
        for _ in 0..<Self.settled { overlay.advance() }
        #expect(overlay.frameRate == .smooth)
        overlay.apply(change)
        for _ in 0..<Int(FrameRate.following.rawValue / 3) { overlay.advance() }
        #expect(overlay.frameRate == .following)
        // The second half of the movement, and then long enough for lumps to fall off the screen.
        for _ in 0..<Int(FrameRate.following.rawValue * 4) { overlay.advance() }
        #expect(overlay.frameRate == .smooth)
    }

    /// Falling flakes jump at a lower rate. But the overlay must not stay at this one.
    @Test func overlayIsFastOnlyWhileAStoppedSurpriseCrumbles() {
        let overlay = OverlayPlayer(runtime: runtime)
        for _ in 0..<(20 * Self.second) { overlay.advance() }
        overlay.apply(.surprise(.train))
        for _ in 0..<(8 * Self.second) { overlay.advance() }
        overlay.stopSurprise()
        overlay.advance()
        #expect(overlay.frameRate == .following)
        for _ in 0..<(5 * Self.second) { overlay.advance() }
        #expect(overlay.frameRate == .smooth)
    }

    /// Whatever swings or blows must come to rest, or the overlay draws too many frames for the rest of the day.
    @Test(arguments: [.squall] + Surprise.allCases.map(Change.surprise))
    func overlayCalmsDownAfterAChange(change: Change) {
        let overlay = OverlayPlayer(runtime: runtime)
        // Enough for new charms to stop swinging.
        for _ in 0..<(20 * Self.second) { overlay.advance() }
        #expect(overlay.frameRate == .smooth)
        overlay.apply(change)
        for _ in 0..<5 { overlay.advance() }
        // Fireworks are in the sky too, but a rocket is fast.
        let isSlow = if case .surprise(.northernLights) = change { true } else { false }
        #expect(overlay.frameRate == (isSlow ? .smooth : .lively))
        // A minute is longer than any show.
        for _ in 0..<(60 * Self.second) { overlay.advance() }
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
        // fixed-wait: counts the frames of a second
        try await Task.sleep(for: .seconds(1))
        let seconds = (ContinuousClock.now - began) / .seconds(1)
        // The screen rounds the rate to one it can show, for example 25 at 75 Hz.
        #expect(Double(frames) <= Double(rate?.rawValue ?? 0) * 1.3 * seconds)
        if rate != nil, panel.occlusionState.contains(.visible) { #expect(frames > 0) }
    }

    @Test func overlayStandsStillWhenNobodySeesIt() async throws {
        // Snow would have to melt before the overlay hides.
        runtime.snow.isOn = false
        let others = Set(NSApp.windows)
        let overlay = runtime.makeOverlay()
        overlay.update(isHidden: false)
        let panels = NSApp.windows.filter { !others.contains($0) }
        let views = panels.flatMap { $0.contentView?.subviews ?? [] }.compactMap { $0 as? SpriteView }
        #expect(!views.isEmpty)
        #expect(panels.filter(\.isVisible).count == panels.count)
        raise(panels)

        // Nothing updates the overlay after that, as between two ticks.
        try await waitForVisibility()
        // Behind a sleeping display or a full-screen app, no panel is visible and no view may draw.
        #expect(views.map(\.frameRate) == panels.map { $0.occlusionState.contains(.visible) ? .smooth : nil })

        overlay.update(isHidden: true)
        #expect(panels.filter(\.isVisible).isEmpty)
        #expect(views.compactMap(\.frameRate).isEmpty)

        runtime.garland.isOn = false
        overlay.update(isHidden: false)
        #expect(panels.filter(\.isVisible).isEmpty)
        #expect(views.compactMap(\.frameRate).isEmpty)
    }

    /// Between two ticks, only the overlay that somebody covers or uncovers may change.
    @Test func eachOverlayDrawsOnlyWhileItIsSeen() async throws {
        let (overlay, screens, panels) = try showOnTwoScreens()
        defer { panels.forEach { $0.close() } }
        let views = panels.flatMap { $0.contentView?.subviews ?? [] }.compactMap { $0 as? SpriteView }
        try #require(views.count == 2)

        try await waitForVisibility()
        let isSeen = panels.map { $0.occlusionState.contains(.visible) }
        #expect(views.map(\.frameRate) == isSeen.map { $0 ? .smooth : nil })
        // To macOS, a window beside every screen is as invisible as a covered one. A cover would hide the user's work.
        panels[0].setFrameOrigin(CGPoint(x: -100_000, y: -100_000))
        try await waitForVisibility()
        #expect(views.map(\.frameRate) == [nil, isSeen[1] ? .smooth : nil])
        panels[0].setFrameOrigin(screens[0].visibleFrame.origin)
        try await waitForVisibility()
        #expect(views.map(\.frameRate) == isSeen.map { $0 ? .smooth : nil })

        // The user unplugs the first screen.
        overlay.update(isHidden: false, screens: [screens[1]])
        #expect(!panels[0].isVisible)
        #expect(views[0].frameRate == nil)
    }

    /// SwiftUI goes on with the canvas of a surprise that nobody sees, so the overlay takes it away.
    @Test func eachOverlayPlaysASurpriseOnlyWhileItIsSeen() async throws {
        let (overlay, screens, panels) = try showOnTwoScreens()
        defer { panels.forEach { $0.close() } }
        let beside = CGPoint(x: -100_000, y: -100_000)
        /// Nothing updates the overlay meanwhile, as between two ticks.
        func move(to origin: CGPoint) async throws {
            panels[0].setFrameOrigin(origin)
            try await waitForVisibility()
        }
        /// A tick while the first panel is beside the screen.
        func tick() {
            let hidden = HalfScreen(id: 1, area: CGRect(origin: beside, size: panels[0].frame.size))
            overlay.update(isHidden: false, screens: [hidden, screens[1]])
            raise(panels)
        }
        func expect(_ surprise: Surprise?, sourceLocation: SourceLocation = #_sourceLocation) {
            for panel in panels {
                let isSeen = panel.occlusionState.contains(.visible)
                let views = panel.contentView?.subviews ?? []
                let rates = views.compactMap { ($0 as? SpriteView)?.frameRate }
                #expect(rates == (isSeen ? [surprise?.show.frameRate ?? .smooth] : []), sourceLocation: sourceLocation)
                let hasCanvas = isSeen && surprise?.isSky == false
                #expect(views.count == (hasCanvas ? 2 : 1), sourceLocation: sourceLocation)
            }
        }
        try await move(to: screens[0].visibleFrame.origin)
        let isSeen = panels[0].occlusionState.contains(.visible)

        runtime.surprises.play(.train, now: .now)
        overlay.update(isHidden: false, screens: screens)
        raise(panels)
        expect(.train)
        try await move(to: beside)
        #expect(!panels[0].occlusionState.contains(.visible))
        expect(.train)
        try await move(to: screens[0].visibleFrame.origin)
        #expect(panels[0].occlusionState.contains(.visible) == isSeen)
        expect(.train)

        // Others start and end while only the second screen shows them.
        for surprise in [Surprise.northernLights, .cat, nil] {
            try await move(to: beside)
            if let surprise { runtime.surprises.play(surprise, now: .now) } else { runtime.surprises.end() }
            tick()
            expect(surprise)
            try await move(to: screens[0].visibleFrame.origin)
            expect(surprise)
        }
    }

    /// The list of windows is slow to get. When a window moved meanwhile, its snow must be there in the first frame.
    @Test func overlayLooksForWindowsOnlyWhileItIsSeen() async throws {
        var looks = 0
        let desktop = DesktopReader(
            pointer: Snapshots.idleDesktop.pointer, isButtonPressed: { false },
            windows: {
                looks += 1
                return []
            }, reducesMotion: { false })
        let others = Set(NSApp.windows)
        let runtime = Snapshots.makeRuntime(desktop: desktop)
        let overlay = runtime.makeOverlay()
        let area = try #require(NSScreen.screens.first).visibleFrame
        // To macOS, a window beside every screen is as invisible as a covered one.
        let beside = HalfScreen(id: 1, area: area.offsetBy(dx: -100_000, dy: -100_000))
        overlay.update(isHidden: false, screens: [beside])
        let panel = try #require(NSApp.windows.first { !others.contains($0) })
        defer { panel.close() }
        for _ in 0..<3 {
            try await waitForVisibility()
            overlay.update(isHidden: false, screens: [beside])
        }
        #expect(!panel.occlusionState.contains(.visible))
        #expect(looks == 0)

        raise([panel])
        panel.setFrameOrigin(area.origin)
        try await waitForVisibility()
        // Nothing updated the overlay, as between two ticks.
        #expect((looks > 0) == panel.occlusionState.contains(.visible))
    }

    /// Shows the overlay on two halves of the screen, from left to right.
    private func showOnTwoScreens() throws -> (overlay: OverlayController, screens: [NSScreen], panels: [NSWindow]) {
        let others = Set(NSApp.windows)
        let overlay = runtime.makeOverlay()
        let area = try #require(NSScreen.screens.first).visibleFrame
        let (left, right) = area.divided(atDistance: area.width / 2, from: .minXEdge)
        let screens = [HalfScreen(id: 1, area: left), HalfScreen(id: 2, area: right)]
        overlay.update(isHidden: false, screens: screens)
        let panels = NSApp.windows.filter { !others.contains($0) }.sorted { $0.frame.minX < $1.frame.minX }
        raise(panels)
        return (overlay, screens, panels)
    }

    /// The night show of the user's own copy would cover the panels, and then the tests had nothing to measure.
    private func raise(_ panels: [NSWindow]) {
        for panel in panels { panel.level = NSWindow.Level(NSWindow.Level.screenSaver.rawValue + 1) }
    }

    /// Gives macOS time to report which windows are visible.
    private func waitForVisibility() async throws {
        // fixed-wait: the window server needs a moment before it reports a window as visible or covered, and never
        // reports a visible one behind a sleeping display.
        try await Task.sleep(for: .seconds(0.3))
    }

    /// The overlay listens to macOS as long as it lives, and that must not keep it alive.
    @Test func theOverlayGoesWithItsOwner() async throws {
        weak var gone: OverlayController?
        do {
            let overlay = runtime.makeOverlay()
            overlay.update(isHidden: false)
            try await waitForVisibility()
            gone = overlay
            #expect(gone != nil)
            overlay.update(isHidden: false, screens: [])
        }
        #expect(gone == nil)
    }

    /// The windows of two Spaces trade places within a moment.
    @Test(arguments: [true, false])
    func overlayIsFastWhileTheUserSwitchesSpaces(isSnowOn: Bool) async throws {
        runtime.snow.isOn = isSnowOn
        let others = Set(NSApp.windows)
        let overlay = runtime.makeOverlay()
        overlay.update(isHidden: false)
        let panels = NSApp.windows.filter { !others.contains($0) }
        defer { panels.forEach { $0.close() } }
        for _ in 0..<2 {
            // fixed-wait: the window server needs a moment before it reports the new window as visible, and never does
            // behind a sleeping display. The first frame makes snow.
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

/// A screen that shows half of the real one, because the Mac that runs the tests may have only one.
private nonisolated final class HalfScreen: NSScreen {
    private let id: CGDirectDisplayID
    private let area: CGRect

    init(id: CGDirectDisplayID, area: CGRect) {
        self.id = id
        self.area = area
        super.init()
    }

    override var frame: CGRect { area }
    override var visibleFrame: CGRect { area }
    override var deviceDescription: [NSDeviceDescriptionKey: Any] { [NSDeviceDescriptionKey("NSScreenNumber"): id] }
}
