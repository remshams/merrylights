import AppKit
import MerryCore
import SwiftUI

/// Shows the night show on every screen while it runs.
final class NightShowController {
    private let store: NightShowStore
    private let snow: SnowStore
    private let makeLook: () -> GarlandLook
    private let sprites: CharmSprites
    private var panels: [NSPanel] = []

    init(store: NightShowStore, snow: SnowStore, sprites: CharmSprites, look: @escaping () -> GarlandLook) {
        self.store = store
        self.snow = snow
        self.sprites = sprites
        makeLook = look
    }

    /// Opens or closes the windows to match the store, and follows screens that come, go or change size.
    func update() {
        matchPanels()
        guard !panels.isEmpty else { return }
        let rate = NightShowScene.frameRate(for: store.rockets(at: .now))
        for panel in panels {
            // The greeting changes when New Year begins or ends during the show.
            panel.contentView?.setAccessibilityLabel(store[greetingOn: .now])
            (panel.contentView as? SpriteView)?.frameRate = rate
        }
        // The show takes the keyboard, so the key that ends it doesn't type into a document. macOS can refuse that or
        // give the keyboard to another app later, so the show asks until it has it.
        if !panels.contains(where: \.isKeyWindow) { panels.first?.makeKey() }
    }

    private func matchPanels() {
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
        let scene = NightShowScene(sprites: sprites)
        let view = SpriteView { [store, snow, makeLook] size, date in
            let look = makeLook()
            let time = date.timeIntervalSince(store.startedAt ?? date)
            scene.advance(size: size, to: time, date: date, look: look, isSnowCalm: snow.isCalm)
            return scene.sprites(
                size: size, time: time, village: store.village(on: date), churchClock: ChurchClock(at: date),
                rockets: store.rockets(at: date), greeting: store[greetingOn: date], look: look)
        }
        view.setAccessibilityElement(true)
        view.setAccessibilityRole(.image)
        panel.contentView = view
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
