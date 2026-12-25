import AppKit
import QuartzCore
import Testing

@testable import Merrylights

/// Whether a view draws, in real windows. They are above everything else, also the night show of the user's own copy, so
/// nothing but the test's own cover hides them. While the display sleeps, macOS shows no window and the tests have
/// nothing to measure.
@Suite(.serialized) struct SpriteViewTests {
    private let player = Player()

    private final class Player {
        var frames = 0
        private(set) var framesWhenSeen: Int?
        var picture: [SpriteBatch] = []
        private(set) lazy var view = SpriteView { [unowned self] _, _ in
            frames += 1
            return picture
        }

        func noticeSeen() { if framesWhenSeen == nil { framesWhenSeen = frames } }
    }

    @Test func aCoveredViewStandsStillUntilItIsSeenAgain() async throws {
        let (window, cover) = (makeWindow(), makeCover())
        defer { [window, cover].forEach { $0.close() } }
        window.contentView = player.view
        guard await isShown(window) else { return }
        try await expectFrames()

        cover.orderFrontRegardless()
        try #require(await isShown(window, false))
        try await expectNoFrames()

        // Only a part of it shows.
        cover.setFrameOrigin(CGPoint(x: Self.place.midX, y: Self.place.minY))
        try #require(await isShown(window))
        try await expectFrames()
    }

    /// Until then, the window shows the frame from before, or none in a new window.
    @Test func theFirstFrameDoesNotWaitForTheClock() async throws {
        let (window, cover) = (makeWindow(), makeCover())
        defer { [window, cover].forEach { $0.close() } }
        window.contentView = player.view
        guard await isShown(window) else { return }
        cover.orderFrontRegardless()
        try #require(await isShown(window, false))

        let before = player.frames
        let observer = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: nil
        ) { [player] _ in
            // The view listens for longer, so it hears of the change first. Any later, and on a busy Mac the clock's next
            // frame would count too.
            MainActor.assumeIsolated { player.noticeSeen() }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        cover.orderOut(nil)
        try #require(await isShown(window))
        try await expectFrames()
        #expect(player.framesWhenSeen == before + 1)
    }

    @Test func aViewWithoutARateStandsStillAlsoWhenItIsSeenAgain() async throws {
        let (window, cover) = (makeWindow(), makeCover())
        defer { [window, cover].forEach { $0.close() } }
        window.contentView = player.view
        guard await isShown(window) else { return }
        player.view.frameRate = nil
        cover.orderFrontRegardless()
        try #require(await isShown(window, false))
        cover.orderOut(nil)
        try #require(await isShown(window))
        try await expectNoFrames()

        // A rate that comes back while nobody sees the view waits until somebody does.
        cover.orderFrontRegardless()
        try #require(await isShown(window, false))
        player.view.frameRate = .smooth
        try await expectNoFrames()
        cover.orderOut(nil)
        try #require(await isShown(window))
        try await expectFrames()
    }

    @Test func aViewGoesByTheWindowItIsIn() async throws {
        let (window, cover, other) = (makeWindow(), makeCover(), makeWindow(besides: true))
        defer { [window, cover, other].forEach { $0.close() } }
        cover.orderFrontRegardless()
        guard await isShown(other) else { return }
        try #require(await isShown(window, false))

        window.contentView?.addSubview(player.view)
        try await expectNoFrames()
        other.contentView?.addSubview(player.view)
        try await expectFrames()
        // The old window doesn't matter any more.
        cover.orderOut(nil)
        try #require(await isShown(window))
        cover.orderFrontRegardless()
        try #require(await isShown(window, false))
        try await expectFrames()
    }

    // MARK: The same picture again

    private static let lamp = Sprite.disc(at: CGPoint(x: 25, y: 25), radius: 10, color: SIMD4(1, 0, 0, 1))

    /// What can happen to a view whose picture stays the same, and must bring it back to the layer.
    enum Mishap: CaseIterable {
        case cleared, resized, movedToAnotherScale, newLayer, movedToAnotherWindow, coveredForAWhile, stoodStill
    }

    @Test func theSamePictureGoesToTheScreenOnce() async throws {
        let window = makeWindow()
        defer { window.close() }
        guard try await showLamp(in: window) else { return }
        try await expectNoPictures()

        // The scene moved on meanwhile, and the first change shows in its first frame.
        player.picture[0].sprites.append(Self.lamp)
        let (frames, pictures) = (player.frames, CountingLayer.pictures)
        for _ in 0..<200 where player.frames == frames { try await Task.sleep(for: .seconds(0.01)) }
        #expect(CountingLayer.pictures == pictures + 1)
        try await expectNoPictures()
    }

    /// The images can change while the sprites that show them stay the same.
    @Test func otherImagesAreAnotherPicture() async throws {
        let window = makeWindow()
        defer { window.close() }
        guard try await showLamp(in: window) else { return }
        for _ in 0..<2 {
            let image = try #require(CGContext.sprite(width: 4, height: 4)?.makeImage())
            player.picture[0].sheet = try #require(SpriteSheet([image]))
            try await expectOnePicture()
        }
    }

    /// Without the picture, the layer would stay blank or stretched until something in the scene changes.
    @Test(arguments: Mishap.allCases) func aLayerThatMayHaveLostThePictureGetsItAgain(mishap: Mishap) async throws {
        let (window, cover, other) = (makeWindow(), makeCover(), makeWindow(besides: true))
        defer { [window, cover, other].forEach { $0.close() } }
        guard try await showLamp(in: window) else { return }
        try await expectNoPictures()

        let view = player.view
        switch mishap {
        case .cleared:
            view.clear()
        case .resized:
            window.setContentSize(CGSize(width: 60, height: 40))
            window.layoutIfNeeded()
        case .movedToAnotherScale:
            window.scale = 3
            view.viewDidChangeBackingProperties()
            #expect(view.layer?.contentsScale == 3)
        case .newLayer:
            let old = view.layer
            view.layer = nil
            view.wantsLayer = true
            try #require(view.layer !== old)
            try countPictures()
        case .movedToAnotherWindow:
            other.contentView = view
            try #require(await isShown(other))
        case .coveredForAWhile:
            cover.orderFrontRegardless()
            try #require(await isShown(window, false))
            try await expectNoFrames()
            cover.orderOut(nil)
        case .stoodStill:
            view.frameRate = nil
            view.frameRate = .smooth
        }
        try await expectOnePicture()
    }

    @Test func aPictureThatCouldNotBeDrawnIsTriedAgain() async throws {
        let window = makeWindow()
        defer { window.close() }
        guard try await showLamp(in: window) else { return }
        CountingLayer.isExhausted = true
        defer { CountingLayer.isExhausted = false }
        player.picture[0].sprites.append(Self.lamp)
        let frames = player.frames
        for _ in 0..<40 where player.frames < frames + 3 { try await Task.sleep(for: .seconds(0.05)) }
        try #require(player.frames >= frames + 3)
        CountingLayer.isExhausted = false
        try await expectOnePicture()
    }

    /// Hands out the layer's pictures and counts them.
    private nonisolated final class CountingLayer: CAMetalLayer {
        @MainActor static var pictures = 0
        /// As when the graphics chip has no picture left to draw on.
        @MainActor static var isExhausted = false

        override func nextDrawable() -> (any CAMetalDrawable)? {
            let isExhausted = MainActor.assumeIsolated { Self.isExhausted }
            guard !isExhausted, let drawable = super.nextDrawable() else { return nil }
            MainActor.assumeIsolated { Self.pictures += 1 }
            return drawable
        }
    }

    /// The view makes its own layer, so the test turns that one into a layer that counts.
    private func countPictures() throws {
        let layer = try #require(player.view.layer)
        object_setClass(layer, CountingLayer.self)
    }

    /// Shows a picture and waits until it stands still. False while the display sleeps.
    private func showLamp(in window: NSWindow) async throws -> Bool {
        player.picture = [SpriteBatch(sprites: [Self.lamp])]
        window.contentView = player.view
        try countPictures()
        guard await isShown(window) else { return false }
        try await expectFrames()
        return true
    }

    /// The scene moves on, but the layer keeps its picture. macOS may still report a change to any window of the app,
    /// also of an earlier test, and each report brings one picture more. So this waits until they are over.
    private func expectNoPictures(sourceLocation: SourceLocation = #_sourceLocation) async throws {
        for _ in 0..<8 {
            let (frames, pictures) = (player.frames, CountingLayer.pictures)
            try await Task.sleep(for: .seconds(0.4))
            if CountingLayer.pictures == pictures, player.frames > frames { return }
        }
        Issue.record("The view draws on.", sourceLocation: sourceLocation)
    }

    private func expectOnePicture(sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let before = CountingLayer.pictures
        for _ in 0..<40 where CountingLayer.pictures == before { try await Task.sleep(for: .seconds(0.05)) }
        #expect(CountingLayer.pictures > before, sourceLocation: sourceLocation)
        try await expectNoPictures(sourceLocation: sourceLocation)
    }

    // MARK: Windows

    private static let place = CGRect(x: 40, y: 40, width: 50, height: 50)
    private static let level = NSWindow.Level.screenSaver.rawValue + 1

    private final class TestPanel: NSPanel {
        var scale: CGFloat?
        override var backingScaleFactor: CGFloat { scale ?? super.backingScaleFactor }
    }

    private func makeWindow(besides: Bool = false) -> TestPanel {
        let window = makePanel(Self.place.offsetBy(dx: besides ? 100 : 0, dy: 0), level: Self.level)
        player.view.frame = CGRect(origin: .zero, size: Self.place.size)
        window.orderFrontRegardless()
        return window
    }

    private func makeCover() -> NSWindow { makePanel(Self.place, level: Self.level + 1) }

    private func makePanel(_ frame: CGRect, level: Int) -> TestPanel {
        let panel = TestPanel(
            contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.level = NSWindow.Level(level)
        panel.ignoresMouseEvents = true
        return panel
    }

    /// Waits until macOS reports the window as visible or not. It takes a moment.
    private func isShown(_ window: NSWindow, _ isShown: Bool = true) async -> Bool {
        for _ in 0..<100 where window.occlusionState.contains(.visible) != isShown {
            try? await Task.sleep(for: .seconds(0.05))
        }
        return window.occlusionState.contains(.visible) == isShown
    }

    private func expectFrames(sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let before = player.frames
        for _ in 0..<40 where player.frames < before + 2 { try await Task.sleep(for: .seconds(0.05)) }
        #expect(player.frames >= before + 2, sourceLocation: sourceLocation)
    }

    private func expectNoFrames(sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let before = player.frames
        try await Task.sleep(for: .seconds(0.4))
        #expect(player.frames == before, sourceLocation: sourceLocation)
    }
}
