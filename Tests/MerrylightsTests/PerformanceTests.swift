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

    @Test(arguments: [(nil, 7.0), (Surprise.northernLights, 9.0)])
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
        let cost = try costOfFrame { time in
            scene.advance(size: Self.size, to: time, look: Self.look)
            return scene.sprites(size: Self.size, time: time, greeting: "Merry Christmas", look: Self.look)
        }
        #expect(cost.millionInstructions < 10)
        #expect(cost.drawCalls <= 6)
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
                    drawCalls = frame.count
                }
            }
        }
        play(0..<200)
        let cost = instructions { play(200..<240) } / 40
        return (cost / 1_000_000, drawCalls)
    }

    // MARK: The number of frames

    /// Each frame also costs time in the window server, however little changes.
    @Test func slowScenesKeepToTheCalmRate() {
        #expect(SpriteView.calmFrameRate <= 20)
        let scene = ScreenScene(sprites: runtime.sprites)
        #expect(scene.frameRate(for: nil) == SpriteView.calmFrameRate)
        #expect(scene.frameRate(for: .northernLights) == SpriteView.calmFrameRate)
        #expect(scene.frameRate(for: .sleigh) <= 30)
    }

    /// The upper limits also hold on a Mac whose display sleeps, where a view draws nothing at all.
    @Test(arguments: [(20, 22), (nil, 0)] as [(Float?, Int)])
    func viewDrawsNoMoreThanItsRate(rate: Float?, limit: Int) async throws {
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
        try await Task.sleep(for: .seconds(1))
        #expect(frames <= limit)
    }

    @Test func overlayStandsStillWhenNobodySeesIt() async throws {
        let others = Set(NSApp.windows)
        let overlay = OverlayController(
            garland: runtime.garland, snow: runtime.snow, surprises: runtime.surprises, season: runtime.season,
            sprites: runtime.sprites, look: { Self.look })
        func frameRates() -> [Float] {
            NSApp.windows.filter { !others.contains($0) }.flatMap { $0.contentView?.subviews ?? [] }
                .compactMap { ($0 as? SpriteView)?.frameRate }
        }
        overlay.update(isHidden: false, isUserActive: false)
        // The window server needs a moment before it reports the new window as visible.
        try await Task.sleep(for: .seconds(0.3))
        overlay.update(isHidden: false, isUserActive: false)
        #expect(frameRates().allSatisfy { $0 == SpriteView.calmFrameRate })

        overlay.update(isHidden: true, isUserActive: false)
        #expect(frameRates().isEmpty)

        runtime.garland.isOn = false
        runtime.snow.isOn = false
        overlay.update(isHidden: false, isUserActive: false)
        #expect(frameRates().isEmpty)
    }
}
