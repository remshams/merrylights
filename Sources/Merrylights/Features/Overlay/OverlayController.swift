import AppKit
import MerryCore
import SwiftUI

/// Keeps one see-through window per screen that shows the decorations and lets every click through.
final class OverlayController {
    private struct Overlay {
        let panel: NSPanel
        let scene: ScreenScene
        let clock: OverlayClock
    }

    private let garland: GarlandStore
    private let snow: SnowStore
    private let surprises: SurpriseStore
    private let season: Season
    private let sprites: CharmSprites
    private let look: () -> GarlandLook
    private var looksForWindows = false
    private var overlays: [CGDirectDisplayID: Overlay] = [:]

    init(
        garland: GarlandStore, snow: SnowStore, surprises: SurpriseStore, season: Season, sprites: CharmSprites,
        look: @escaping () -> GarlandLook
    ) {
        self.garland = garland
        self.snow = snow
        self.surprises = surprises
        self.season = season
        self.sprites = sprites
        self.look = look
    }

    /// Matches the windows to the screens and settings. Runs several times a second, because macOS doesn't announce
    /// when the Dock moves or another app's window does.
    func update(isHidden: Bool) {
        // The list of windows is the slowest thing to ask for, so every second update does without it.
        looksForWindows.toggle()
        var screens: [CGDirectDisplayID: NSScreen] = [:]
        for screen in NSScreen.screens { if let id = screen.displayID { screens[id] = screen } }
        for (id, overlay) in overlays where screens[id] == nil {
            overlay.panel.close()
            overlays[id] = nil
        }
        for (id, screen) in screens {
            let overlay = overlays[id] ?? makeOverlay()
            overlays[id] = overlay
            // Inside the menu bar and the Dock, so the figures stand on the Dock.
            let area = screen.visibleFrame
            if overlay.panel.frame != area { overlay.panel.setFrame(area, display: true) }
            let level = windowLevel
            if overlay.panel.level != level { overlay.panel.level = level }

            let hasContent =
                garland.isOn || snow.isOn || surprises.performance != nil || !overlay.scene.isSnowClear
            let isShown = hasContent && !isHidden
            if overlay.clock.isRunning != isShown { overlay.clock.isRunning = isShown }
            if isShown != overlay.panel.isVisible {
                if isShown { overlay.panel.orderFrontRegardless() } else { overlay.panel.orderOut(nil) }
            }
            let isFast = surprises.performance.map { $0.surprise != .northernLights } ?? false
            if overlay.clock.isFast != isFast { overlay.clock.isFast = isFast }
            if isShown, snow.isOn, looksForWindows { overlay.scene.setLedges(ledges(in: area)) }
        }
    }

    private var windowLevel: NSWindow.Level {
        switch garland.level {
        case .aboveWindows: .floating
        // One above the desktop icons, as far back as a window can be without hiding behind them.
        case .onDesktop: NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        }
    }

    private func ledges(in area: CGRect) -> [SnowLedge] {
        // Behind the windows, snow on top of them would float in the air.
        guard snow.settles, garland.level == .aboveWindows else { return [] }
        return SnowLedge.ledges(of: Desktop.windows(in: area), in: area.size)
    }

    private func makeOverlay() -> Overlay {
        let panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        let scene = ScreenScene(sprites: sprites)
        let clock = OverlayClock()
        let view = OverlayView(scene: scene, clock: clock) { [weak self, weak panel] in
            self?.decorations(in: panel?.frame ?? .zero)
        }
        panel.contentView = NSHostingView(rootView: view)
        return Overlay(panel: panel, scene: scene, clock: clock)
    }

    private func decorations(in area: CGRect) -> Decorations {
        let pointer = Desktop.pointer(in: area)
        let shownGarland = season.shownGarland
        var look = look()
        if let shownGarland { look.garland = shownGarland }
        look.pointer = garland.stepsAside ? pointer : nil
        look.wind = snow.breeze
        let weather = snow.weather(at: Date.now.timeIntervalSinceReferenceDate, pointer: pointer)
        return Decorations(
            look: look, showsGarland: shownGarland != nil, weather: weather, squallCount: snow.squallCount,
            performance: surprises.performance)
    }
}

/// Tells an overlay's view how often to draw.
@Observable
final class OverlayClock {
    var isRunning = false
    /// Most surprises move fast and get twice the frames.
    var isFast = false
}

private struct OverlayView: View {
    let scene: ScreenScene
    let clock: OverlayClock
    let decorations: () -> Decorations?

    var body: some View {
        TimelineView(.animation(minimumInterval: clock.isFast ? 1.0 / 60 : 1.0 / 30, paused: !clock.isRunning)) {
            timeline in
            Canvas { context, size in
                guard let decorations = decorations() else { return }
                scene.advance(decorations, size: size, to: timeline.date)
                scene.draw(decorations, in: context, size: size, date: timeline.date)
            }
        }
        .accessibilityHidden(true)
    }
}

extension NSScreen {
    fileprivate var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}
