import AppKit
import MerryCore
import SwiftUI

/// Shows the night show on every screen while it runs.
final class NightShowController {
    private let store: NightShowStore
    private let makeLook: () -> GarlandLook
    private let sprites: CharmSprites
    private var panels: [NSPanel] = []
    private var previousApp: NSRunningApplication?

    init(store: NightShowStore, sprites: CharmSprites, look: @escaping () -> GarlandLook) {
        self.store = store
        self.sprites = sprites
        makeLook = look
    }

    /// Opens or closes the windows to match the store.
    func update() {
        if store.isRunning, panels.isEmpty { open() }
        if !store.isRunning, !panels.isEmpty { close() }
    }

    private func open() {
        previousApp = NSWorkspace.shared.frontmostApplication
        for screen in NSScreen.screens {
            let panel = NightShowPanel(
                contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            panel.level = .screenSaver
            panel.backgroundColor = .black
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.onInput = { [store] in store.noticeInput(now: .now) }
            panel.contentView = NSHostingView(
                rootView: NightShowView(scene: NightShowScene(sprites: sprites), store: store, look: makeLook))
            panel.setFrame(screen.frame, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            panel.animator().alphaValue = 1
            panels.append(panel)
        }
        // The show takes the keyboard, so the key that ends it doesn't type into a document.
        NSApplication.shared.activate()
        panels.first?.makeKey()
        NSCursor.setHiddenUntilMouseMoves(true)
    }

    private func close() {
        for panel in panels { panel.close() }
        panels = []
        previousApp?.activate()
        previousApp = nil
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
