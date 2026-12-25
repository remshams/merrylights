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
    private let desktop: DesktopReader
    private let look: () -> GarlandLook
    private var windowLooks = WindowLooks()
    private var overlays: [CGDirectDisplayID: Overlay] = [:]
    private lazy var stopper = SurpriseStopper(
        isOnSurprise: { [weak self] in self?.isPointerOnSurprise ?? false },
        stop: { [surprises] in surprises.stop(now: .now) })

    init(
        garland: GarlandStore, snow: SnowStore, surprises: SurpriseStore, season: Season, sprites: CharmSprites,
        desktop: DesktopReader, look: @escaping () -> GarlandLook
    ) {
        self.garland = garland
        self.snow = snow
        self.surprises = surprises
        self.season = season
        self.sprites = sprites
        self.desktop = desktop
        self.look = look
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(noticeSpaceSwitch), name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(noticeOcclusion), name: NSWindow.didChangeOcclusionStateNotification, object: nil)
    }

    /// macOS reports a window as visible only a moment after it shows. The next tick may be seconds away.
    @objc private func noticeOcclusion(_ notification: Notification) {
        guard let panel = notification.object as? NSPanel,
            let overlay = overlays.values.first(where: { $0.panel === panel })
        else { return }
        // Nobody looked for windows while the overlay was hidden, and the first frame needs their places.
        if isSeen(overlay), snow.isOn, snow.settles {
            setLedges(of: snowyWindows, for: overlay.scene, on: panel.frame)
        }
        updateDrawing(of: overlay)
    }

    /// macOS announces another Space just before its list of windows loses those of the old one.
    @objc private func noticeSpaceSwitch() {
        guard snow.isOn, snow.settles else { return }
        for overlay in overlays.values { overlay.scene.noticeSpaceSwitch() }
    }

    /// Matches the windows to the screens and settings. Runs at every tick, because macOS doesn't announce
    /// when the Dock moves or another app's window does.
    func update(isHidden: Bool, screens connected: [NSScreen] = NSScreen.screens) {
        // The list of windows is the slowest thing to ask for. While one moves, `followWindows` asks more often.
        let seenSurprise = overlays.values.contains(where: isSeen) ? surprises.performance?.start : nil
        let looksForWindows = windowLooks.isDue(at: .now, seenSurprise: seenSurprise)
        var screens: [CGDirectDisplayID: NSScreen] = [:]
        for screen in connected { if let id = screen.displayID { screens[id] = screen } }
        for (id, overlay) in overlays where screens[id] == nil {
            overlay.view.sprites.frameRate = nil
            overlay.panel.close()
            overlays[id] = nil
        }
        // All screens share one list.
        lazy var windows = snowyWindows
        for (id, screen) in screens {
            let overlay = overlays[id] ?? makeOverlay()
            overlays[id] = overlay
            place(overlay, on: screen)
            show(overlay, isShown: !isHidden && hasContent(overlay))
            // Snow that no longer settles melts where it lies.
            if isSeen(overlay), snow.isOn, snow.settles, looksForWindows {
                setLedges(of: windows, for: overlay.scene, on: screen.visibleFrame)
            }
        }
        // Escape belongs to the other apps while nobody sees the surprise.
        if isHidden || !surprises.canStop {
            stopper.isListening = false
        } else if looksForWindows {
            stopper.isListening = overlays.values.contains(where: showsSurprise)
        }
    }

    /// Nobody sees the overlay behind a full-screen app or while the display sleeps.
    private func isSeen(_ overlay: Overlay) -> Bool {
        overlay.panel.isVisible && overlay.panel.occlusionState.contains(.visible)
    }

    private func showsSurprise(_ overlay: Overlay) -> Bool {
        let area = overlay.panel.frame
        return isSeen(overlay)
            && overlay.scene.showsSurprise(
                decorations(pointer: nil, pointerOnScreen: nil, at: .now), behind: windows(before: area),
                size: area.size, date: .now)
    }

    private var isPointerOnSurprise: Bool {
        let pointer = desktop.pointer()
        return overlays.values.contains { overlay in
            let area = overlay.panel.frame
            guard isSeen(overlay), let point = Desktop.point(pointer, in: area) else { return false }
            return overlay.scene.hasFigure(
                decorations(pointer: nil, pointerOnScreen: nil, at: .now), at: point, behind: windows(before: area),
                size: area.size, date: .now)
        }
    }

    /// The windows in front of the decorations, in points from the top left of the overlay with this frame.
    func windows(before area: CGRect) -> [CGRect] {
        guard garland.level == .onDesktop else { return [] }
        let corner = Desktop.topLeft(of: area)
        return desktop.windows().map { $0.frame.offsetBy(dx: -corner.x, dy: -corner.y) }
    }

    /// Behind the windows, snow on top of them would float in the air.
    private var snowyWindows: [DesktopWindow] {
        garland.level == .aboveWindows ? desktop.windows() : []
    }

    private func setLedges(of windows: [DesktopWindow], for scene: ScreenScene, on area: CGRect) {
        scene.setLedges(SnowLedge.ledges(of: windows, in: area.size, at: Desktop.topLeft(of: area)))
    }

    /// Runs at every frame. A pressed button may be the start of a drag.
    private func followWindows(_ scene: ScreenScene, on area: CGRect) {
        guard snow.isOn, snow.settles, scene.followsWindow || desktop.isButtonPressed() else { return }
        setLedges(of: snowyWindows, for: scene, on: area)
    }

    private func place(_ overlay: Overlay, on screen: NSScreen) {
        // Inside the menu bar and the Dock, so the figures stand on the Dock.
        let area = screen.visibleFrame
        if overlay.panel.frame != area { overlay.panel.setFrame(area, display: true) }
        let level = windowLevel
        if overlay.panel.level != level { overlay.panel.level = level }
    }

    private func hasContent(_ overlay: Overlay) -> Bool {
        season.shownGarland(at: UptimeClock.now) != nil || snow.isOn || surprises.performance != nil
            || !overlay.scene.isSnowClear
    }

    private func show(_ overlay: Overlay, isShown: Bool) {
        if isShown != overlay.panel.isVisible {
            if isShown {
                overlay.panel.orderFrontRegardless()
            } else {
                overlay.view.sprites.clear()
                overlay.panel.orderOut(nil)
            }
        }
        updateDrawing(of: overlay)
    }

    /// Draws only what somebody sees. Without this, SwiftUI goes on with the canvas of a surprise behind a full-screen
    /// app.
    private func updateDrawing(of overlay: Overlay) {
        let isSeen = isSeen(overlay)
        let surprise = isSeen ? surprises.performance?.surprise : nil
        overlay.view.surprise = surprise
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
        let view = OverlayView(scene: scene) { [weak self, weak panel] in
            if let panel { self?.followWindows(scene, on: panel.frame) }
        } decorations: { [weak self, weak panel] in
            guard let self else { return nil }
            let area = panel?.frame ?? .zero
            let pointer = desktop.pointer()
            return decorations(
                pointer: Desktop.point(pointer, in: area),
                pointerOnScreen: Desktop.point(pointer, in: area, on: panel?.screen?.frame), at: .now)
        }
        panel.contentView = view
        return Overlay(panel: panel, scene: scene, view: view)
    }

    /// What the overlay draws, from the settings in the stores. `pointer` is in points from the top left of the overlay,
    /// and nil outside it. `pointerOnScreen` is too, but also there over the Dock and the menu bar. Only the snow needs
    /// it.
    func decorations(pointer: CGPoint?, pointerOnScreen: CGPoint?, at date: Date) -> Decorations {
        // The look comes first. When the fade preview ends in between, the garland goes while its look is still faded.
        var look = look()
        let shownGarland = season.shownGarland(at: UptimeClock.now)
        if let shownGarland { look.garland = shownGarland }
        look.pointer = garland.stepsAside ? pointer : nil
        look.wind = snow.breeze
        // A garland that only came along with a surprise goes away with it.
        if season.borrowsGarland, surprises.performance?.stoppedAt != nil {
            look.isFaded = true
            look.fadedOpacity = 0
        }
        let weather = snow.weather(at: date.timeIntervalSinceReferenceDate, pointer: pointerOnScreen)
        return Decorations(
            look: look, showsGarland: shownGarland != nil, weather: weather, squallCount: snow.squallCount,
            performance: surprises.performance, reducesMotion: desktop.reducesMotion())
    }
}

/// Decides which ticks look for windows.
struct WindowLooks {
    /// Seconds between two looks. Snow has to go along when a Space slides away, also when the user only read before.
    static let interval = 0.2

    private var last = Date.distantPast
    private var lastSurprise: Date?

    /// `seenSurprise` is the start of the surprise that plays on a visible overlay. One that comes into view, also after
    /// it was hidden, can't wait for the interval, because until the look an Escape goes to the app in front.
    mutating func isDue(at now: Date, seenSurprise: Date?) -> Bool {
        let isNew = seenSurprise != nil && seenSurprise != lastSurprise
        lastSurprise = seenSurprise
        guard isNew || abs(now.timeIntervalSince(last)) > Self.interval else { return false }
        last = now
        return true
    }
}

/// The snow and the garland, with a canvas for the surprise while one plays.
private final class OverlayView: NSView {
    private(set) lazy var sprites = SpriteView(frameRate: nil) { [unowned self] size, date in frame(size, date) }
    var surprise: Surprise? {
        didSet { if surprise != oldValue { showSurprise() } }
    }

    private let scene: ScreenScene
    private let followWindows: () -> Void
    private let decorations: () -> Decorations?
    private var stage: NSView?

    init(scene: ScreenScene, followWindows: @escaping () -> Void, decorations: @escaping () -> Decorations?) {
        self.scene = scene
        self.followWindows = followWindows
        self.decorations = decorations
        super.init(frame: .zero)
        sprites.autoresizingMask = [.width, .height]
        addSubview(sprites)
        setAccessibilityHidden(true)
    }

    private func frame(_ size: CGSize, _ date: Date) -> [SpriteBatch] {
        guard let decorations = decorations() else { return [] }
        followWindows()
        scene.advance(decorations, size: size, to: date)
        // The controller's next update is too late for a window that just started to move, or a sweep.
        if scene.isFast { sprites.frameRate = scene.frameRate(for: surprise) }
        return scene.sprites(decorations, size: size, date: date)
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
