import AppKit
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
        private(set) lazy var view = SpriteView { [unowned self] _, _ in
            frames += 1
            return []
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

    // MARK: Windows

    private static let place = CGRect(x: 40, y: 40, width: 50, height: 50)
    private static let level = NSWindow.Level.screenSaver.rawValue + 1

    private func makeWindow(besides: Bool = false) -> NSWindow {
        let window = makePanel(Self.place.offsetBy(dx: besides ? 100 : 0, dy: 0), level: Self.level)
        player.view.frame = CGRect(origin: .zero, size: Self.place.size)
        window.orderFrontRegardless()
        return window
    }

    private func makeCover() -> NSWindow { makePanel(Self.place, level: Self.level + 1) }

    private func makePanel(_ frame: CGRect, level: Int) -> NSPanel {
        let panel = NSPanel(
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
