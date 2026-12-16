import AppKit
import MerryCore
import Testing

@testable import Merrylights

/// Keeps the decorations cheap enough to run all day (ADR 0006).
///
/// The limits are for a Debug build, about a quarter above what a frame took when they were set. If a feature is worth
/// more, raise its limit in the same commit. `scripts/measure-usage.py` shows the cost on a real screen, including the
/// part that macOS's window server pays.
@Suite(.serialized) struct PerformanceTests {
    private static let size = CGSize(width: 1920, height: 1080)
    private static let start = Date(timeIntervalSinceReferenceDate: 829_000_000)
    private static let look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0.4)

    private let runtime = Snapshots.makeRuntime()

    // MARK: The cost of a frame

    @Test(arguments: [(nil, 6.1), (Surprise.northernLights, 7.8)])
    func overlayFrameIsCheap(surprise: Surprise?, limit: Double) throws {
        let scene = ScreenScene(sprites: runtime.sprites)
        let decorations = Decorations(
            look: Self.look, showsGarland: true, weather: Weather(amount: 0.45, wind: 20), squallCount: 0,
            performance: surprise.map { Performance(surprise: $0, start: Self.start) })
        let cost = try costOfFrame { time in
            let date = Self.start.addingTimeInterval(time)
            scene.advance(decorations, size: Self.size, to: date)
            return scene.sprites(decorations, size: Self.size, date: date)
        }
        #expect(cost.millionInstructions < limit)
        #expect(cost.drawCalls == 1)
    }

    @Test func nightShowFrameIsCheap() throws {
        let scene = NightShowScene(sprites: runtime.sprites)
        let cost = try costOfFrame { seconds in
            // Late enough that the sleigh flies past the moon.
            let time = seconds + 5
            scene.advance(size: Self.size, to: time, look: Self.look)
            return scene.sprites(size: Self.size, time: time, greeting: "Merry Christmas", look: Self.look)
        }
        #expect(cost.millionInstructions < 8)
        // One less means that a part was missing, for example the sleigh, and the cost is too low.
        #expect(cost.drawCalls == 6)
    }

    /// Plays a scene for ten seconds, until every picture is ready and snow falls, and then measures two more.
    private func costOfFrame(_ makeFrame: (Double) -> [SpriteBatch]) throws
        -> (millionInstructions: Double, drawCalls: Int)
    {
        let renderer = try #require(SpriteRenderer.shared)
        let layer = CAMetalLayer()
        layer.device = renderer.device
        layer.drawableSize = Self.size
        var drawCalls = 0
        func play(_ frames: Range<Int>) {
            for number in frames {
                autoreleasepool {
                    let frame = makeFrame(Double(number) / 20)
                    renderer.draw(frame, on: layer, size: Self.size)
                    drawCalls = frame.count { !$0.sprites.isEmpty }
                }
            }
        }
        play(0..<200)
        let cost = instructions { play(200..<240) } / 40
        #expect(cost > 0, "The Mac doesn't count instructions.")
        return (cost / 1_000_000, drawCalls)
    }

    // MARK: The number of frames

    /// Each frame also costs time in the window server, however little changes.
    @Test func backgroundScenesKeepToTheCalmRate() {
        #expect(FrameRate.calm.rawValue <= 7.5)
        #expect(frameRate(look: Self.look) == .calm)
        #expect(frameRate(look: Self.look, surprise: .northernLights) == .smooth)
    }

    @Test func lightsThatKeepTimeGetMoreFrames() {
        var look = Self.look
        look.twinkle = Twinkle(pattern: .chase, tempo: 1)
        #expect(frameRate(look: look) == .smooth)
        look.twinkle.pattern = .steady
        #expect(frameRate(look: look) == .calm)
        look.notes = []
        #expect(frameRate(look: look) == .smooth)
    }

    private func frameRate(look: GarlandLook, surprise: Surprise? = nil) -> FrameRate {
        let scene = ScreenScene(sprites: runtime.sprites)
        let decorations = Decorations(
            look: look, showsGarland: true, weather: Weather(amount: 0), squallCount: 0, performance: nil)
        scene.advance(decorations, size: Self.size, to: Self.start)
        return scene.frameRate(for: surprise)
    }

    /// Only a push may speed up the overlay. The breeze goes on all day.
    @Test func strongestBreezeKeepsTheCalmRate() {
        let scene = ScreenScene(sprites: runtime.sprites)
        runtime.snow.windiness = 1
        var look = Self.look
        look.wind = runtime.snow.breeze
        let decorations = Decorations(
            look: look, showsGarland: true, weather: Weather(amount: 0), squallCount: 0, performance: nil)
        var fastFrames = 0
        for number in 0..<4000 {
            scene.advance(decorations, size: Self.size, to: Self.start.addingTimeInterval(Double(number) / 20))
            // New charms swing for a few seconds until they settle in the wind.
            if number > 200, scene.frameRate(for: nil) != FrameRate.calm { fastFrames += 1 }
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
        #expect(scene.frameRate(for: nil) == .calm)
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
        overlay.update(isHidden: false, isUserActive: false)
        let panels = NSApp.windows.filter { !others.contains($0) }
        let views = panels.flatMap { $0.contentView?.subviews ?? [] }.compactMap { $0 as? SpriteView }
        #expect(!views.isEmpty)
        #expect(panels.filter(\.isVisible).count == panels.count)

        // The window server needs a moment before it reports the new window as visible.
        try await Task.sleep(for: .seconds(0.3))
        overlay.update(isHidden: false, isUserActive: false)
        // Behind a sleeping display or a full-screen app, no panel is visible and no view may draw.
        #expect(views.map(\.frameRate) == panels.map { $0.occlusionState.contains(.visible) ? .calm : nil })

        overlay.update(isHidden: true, isUserActive: false)
        #expect(panels.filter(\.isVisible).isEmpty)
        #expect(views.compactMap(\.frameRate).isEmpty)

        runtime.garland.isOn = false
        runtime.snow.isOn = false
        overlay.update(isHidden: false, isUserActive: false)
        #expect(panels.filter(\.isVisible).isEmpty)
        #expect(views.compactMap(\.frameRate).isEmpty)
    }
}
