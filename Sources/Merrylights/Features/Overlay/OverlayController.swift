import AppKit
import MerryCore
import SwiftUI

/// Keeps one see-through window per screen that shows the decorations and lets every click through.
final class OverlayController {
    private struct Overlay {
        let panel: NSPanel
        let scene: ScreenScene
        let view: OverlayView
    }

    private let garland: GarlandStore
    private let snow: SnowStore
    private let surprises: SurpriseStore
    private let season: Season
    private let sprites: CharmSprites
    private let look: () -> GarlandLook
    private var lastLookForWindows = Date.distantPast
    /// The windows the garland makes room for, in points from the top left of the first screen. See `StepAside`.
    private var frontWindows: [CGRect] = []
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

    /// Matches the windows to the screens and settings. Runs at every tick, because macOS doesn't announce
    /// when the Dock moves or another app's window does. `isUserActive` is false when the last input is a while ago.
    func update(isHidden: Bool, isUserActive: Bool) {
        // The list of windows is the slowest thing to ask for. They move smoothly only while the user drags them.
        let wait = NSEvent.pressedMouseButtons != 0 ? 0.05 : isUserActive ? 0.3 : 3
        let now = Date.now
        let looksForWindows = abs(now.timeIntervalSince(lastLookForWindows)) > wait
        if looksForWindows { lastLookForWindows = now }
        var screens: [CGDirectDisplayID: NSScreen] = [:]
        for screen in NSScreen.screens { if let id = screen.displayID { screens[id] = screen } }
        for (id, overlay) in overlays where screens[id] == nil {
            overlay.panel.close()
            overlays[id] = nil
        }
        // All screens share one list. Behind the windows, snow on top of them would float in the air, and the
        // garland is out of the way already.
        let isInFront = garland.level == .aboveWindows
        lazy var windows = Desktop.windows()
        if looksForWindows {
            let isNeeded = !isHidden && isInFront && garland.stepsAside && season.shownGarland != nil
            frontWindows = isNeeded ? StepAside.frontWindows(of: windows.frontApp) : []
        }
        for (id, screen) in screens {
            let overlay = overlays[id] ?? makeOverlay()
            overlays[id] = overlay
            place(overlay, on: screen)
            let isShown = !isHidden && hasContent(overlay)
            show(overlay, isShown: isShown)
            if isShown, snow.isOn, looksForWindows {
                let area = screen.visibleFrame
                overlay.scene.setLedges(
                    SnowLedge.ledges(
                        of: snow.settles && isInFront ? windows.all : [], in: area.size, at: Desktop.topLeft(of: area)))
            }
        }
    }

    private func place(_ overlay: Overlay, on screen: NSScreen) {
        // Inside the menu bar and the Dock, so the figures stand on the Dock.
        let area = screen.visibleFrame
        if overlay.panel.frame != area { overlay.panel.setFrame(area, display: true) }
        let level = windowLevel
        if overlay.panel.level != level { overlay.panel.level = level }
    }

    private func hasContent(_ overlay: Overlay) -> Bool {
        garland.isOn || snow.isOn || surprises.performance != nil || !overlay.scene.isSnowClear
    }

    private func show(_ overlay: Overlay, isShown: Bool) {
        if isShown != overlay.panel.isVisible {
            if isShown { overlay.panel.orderFrontRegardless() } else { overlay.panel.orderOut(nil) }
        }
        let surprise = isShown ? surprises.performance?.surprise : nil
        overlay.view.surprise = surprise
        // Nobody sees the overlay behind a full-screen app or while the display sleeps.
        let isSeen = isShown && overlay.panel.occlusionState.contains(.visible)
        overlay.view.sprites.frameRate = isSeen ? overlay.scene.frameRate(for: surprise) : nil
    }

    private var windowLevel: NSWindow.Level {
        switch garland.level {
        case .aboveWindows: .floating
        // One above the desktop icons, as far back as a window can be without hiding behind them.
        case .onDesktop: NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        }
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
        let view = OverlayView(scene: scene) { [weak self, weak panel] in self?.decorations(in: panel?.frame ?? .zero) }
        panel.contentView = view
        return Overlay(panel: panel, scene: scene, view: view)
    }

    private func decorations(in area: CGRect) -> Decorations {
        let pointer = Desktop.pointer(in: area)
        let shownGarland = season.shownGarland
        var look = look()
        if let shownGarland { look.garland = shownGarland }
        look.pointer = garland.stepsAside ? pointer : nil
        // Behind the windows, the garland is out of the way of the toolbars and the text already.
        if garland.stepsAside, garland.level == .aboveWindows {
            let corner = Desktop.topLeft(of: area)
            look.frontWindows = frontWindows.map { $0.offsetBy(dx: -corner.x, dy: -corner.y) }
            look.secondsSinceKeyPress = Desktop.secondsSinceKeyPress
        }
        look.wind = snow.breeze
        let weather = snow.weather(at: Date.now.timeIntervalSinceReferenceDate, pointer: pointer)
        return Decorations(
            look: look, showsGarland: shownGarland != nil, weather: weather, squallCount: snow.squallCount,
            performance: surprises.performance)
    }
}

/// The snow and the garland, with a canvas for the surprise while one plays.
private final class OverlayView: NSView {
    let sprites: SpriteView
    var surprise: Surprise? {
        didSet { if surprise != oldValue { showSurprise() } }
    }

    private let scene: ScreenScene
    private let decorations: () -> Decorations?
    private var stage: NSView?

    init(scene: ScreenScene, decorations: @escaping () -> Decorations?) {
        self.scene = scene
        self.decorations = decorations
        sprites = SpriteView(frameRate: nil) { size, date in
            guard let decorations = decorations() else { return [] }
            scene.advance(decorations, size: size, to: date)
            return scene.sprites(decorations, size: size, date: date)
        }
        super.init(frame: .zero)
        sprites.autoresizingMask = [.width, .height]
        addSubview(sprites)
        setAccessibilityHidden(true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    private func showSurprise() {
        stage?.removeFromSuperview()
        stage = nil
        guard let surprise, !surprise.isSky else { return }
        let stage = NSHostingView(
            rootView: SurpriseView(scene: scene, decorations: decorations))
        stage.sizingOptions = []
        stage.frame = bounds
        stage.autoresizingMask = [.width, .height]
        addSubview(stage)
        self.stage = stage
    }
}

/// Most surprises move fast, so they get twice the frames of the garland.
private struct SurpriseView: View {
    let scene: ScreenScene
    let decorations: () -> Decorations?

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60)) { timeline in
            Canvas { context, size in
                guard let decorations = decorations() else { return }
                scene.drawSurprise(decorations, in: context, size: size, date: timeline.date)
            }
        }
        .ignoresSafeArea()
    }
}

extension NSScreen {
    fileprivate var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}
