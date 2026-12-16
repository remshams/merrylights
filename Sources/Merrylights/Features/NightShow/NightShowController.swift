import AppKit
import MerryCore
import SwiftUI

/// Shows the night show on every screen while it runs.
final class NightShowController {
    private let store: NightShowStore
    private let makeLook: () -> GarlandLook
    private let sprites: CharmSprites
    private var panels: [NSPanel] = []

    init(store: NightShowStore, sprites: CharmSprites, look: @escaping () -> GarlandLook) {
        self.store = store
        self.sprites = sprites
        makeLook = look
    }

    /// Opens or closes the windows to match the store, and follows screens that come, go or change size.
    func update() {
        let frames = store.isRunning ? NSScreen.screens.map(\.frame) : []
        guard frames != panels.map(\.frame) else { return }
        let isStarting = panels.isEmpty
        for panel in panels { panel.close() }
        panels = frames.map(makePanel)
        for panel in panels {
            panel.alphaValue = isStarting ? 0 : 1
            panel.orderFrontRegardless()
            panel.animator().alphaValue = 1
        }
        // The show takes the keyboard, so the key that ends it doesn't type into a document.
        panels.first?.makeKey()
        if isStarting { NSCursor.setHiddenUntilMouseMoves(true) }
    }

    private func makePanel(frame: CGRect) -> NSPanel {
        // A panel that doesn't activate the app can still take the keyboard, and the app in front stays in front.
        let panel = NightShowPanel(
            contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.backgroundColor = .black
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.onInput = { [store] in store.noticeInput(now: .now) }
        panel.contentView = NSHostingView(
            rootView: NightShowView(scene: NightShowScene(sprites: sprites), store: store, look: makeLook))
        panel.setFrame(frame, display: true)
        return panel
    }
}

private final class NightShowPanel: NSPanel {
    var onInput: () -> Void = {}

    override var canBecomeKey: Bool { true }
    override func keyDown(with event: NSEvent) { onInput() }
    override func mouseDown(with event: NSEvent) { onInput() }
    override func rightMouseDown(with event: NSEvent) { onInput() }
}

struct NightShowView: View {
    let scene: NightShowScene
    let store: NightShowStore
    let look: () -> GarlandLook

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSince(store.startedAt ?? timeline.date)
                let look = look()
                scene.advance(size: size, to: time, look: look)
                scene.draw(in: context, size: size, time: time, greeting: store.greeting, look: look)
            }
        }
        .ignoresSafeArea()
        .accessibilityLabel(store.greeting)
    }
}
