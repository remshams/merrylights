import AppKit
import QuartzCore

/// Frames per second. Each one costs time in the app and more in macOS's window server, however little changes, so use
/// the lowest rate that still looks smooth. All divide the 60 of a common screen, which keeps the steps even.
enum FrameRate: Float, CaseIterable {
    /// For falling snow, lights and charms in the breeze. Below this rate they visibly jump.
    case smooth = 20
    /// For swinging charms, storms, surprises and rockets of the night show that rise or burst.
    case lively = 30
    /// For snow on a window that moves, which would trail behind it at a lower rate, for snow that the pointer sweeps, and
    /// for a surprise that crumbles.
    case following = 60
}

/// Plays sprite batches at a frame rate that can change at any time. It stands still while nobody can see its window.
final class SpriteView: NSView {
    /// Nil to stand still.
    var frameRate: FrameRate? {
        didSet { if frameRate != oldValue { updateClock() } }
    }

    private let makeFrame: (CGSize, Date) -> [SpriteBatch]
    private var clock: CADisplayLink?
    /// What the layer shows. Showing the same again costs the window server as much as a new picture. Nil when the layer
    /// may show something else, and then the next frame is drawn in any case.
    private var shownFrame: [SpriteBatch]?

    /// `makeFrame` moves the scene to a point in time and returns what it looks like.
    init(frameRate: FrameRate? = .smooth, makeFrame: @escaping (CGSize, Date) -> [SpriteBatch]) {
        self.frameRate = frameRate
        self.makeFrame = makeFrame
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        // From any window, because the view can move to another one.
        NotificationCenter.default.addObserver(
            self, selector: #selector(noticeOcclusion), name: NSWindow.didChangeOcclusionStateNotification, object: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func makeBackingLayer() -> CALayer {
        shownFrame = nil
        let layer = CAMetalLayer()
        layer.device = SpriteRenderer.shared?.device
        layer.pixelFormat = .bgra8Unorm
        layer.colorspace = SpriteRenderer.colorSpace
        layer.isOpaque = false
        return layer
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        clock?.invalidate()
        clock = nil
        guard window != nil else { return }
        fitLayer()
        clock = displayLink(target: self, selector: #selector(showFrame))
        updateClock()
        clock?.add(to: .main, forMode: .common)
    }

    override func layout() {
        super.layout()
        fitLayer()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        fitLayer()
    }

    private func fitLayer() {
        shownFrame = nil
        guard let layer = layer as? CAMetalLayer, let window else { return }
        let scale = window.backingScaleFactor
        let pixels = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        layer.contentsScale = scale
        if layer.drawableSize != pixels { layer.drawableSize = pixels }
    }

    /// The layer still shows the frame from before the break, or nothing in a new window. The clock's next frame can be
    /// a few refreshes of the screen away, so the first one doesn't wait for it.
    @objc private func noticeOcclusion() {
        let stoodStill = clock?.isPaused == true
        updateClock()
        if stoodStill, clock?.isPaused == false { showFrame() }
    }

    private func updateClock() {
        shownFrame = nil
        if let frameRate {
            clock?.preferredFrameRateRange = CAFrameRateRange(
                minimum: frameRate.rawValue, maximum: frameRate.rawValue, preferred: frameRate.rawValue)
        }
        // macOS stops the clock of a closed or minimized window, but not of one behind other windows.
        let isSeen = window?.occlusionState.contains(.visible) ?? false
        clock?.isPaused = frameRate == nil || !isSeen
    }

    @objc private func showFrame() {
        guard let layer = layer as? CAMetalLayer, !bounds.isEmpty else { return }
        // The scene moves on also when nothing in the picture changes.
        let frame = makeFrame(bounds.size, .now)
        guard frame != shownFrame else { return }
        let isShown = SpriteRenderer.shared?.draw(frame, on: layer, size: bounds.size) ?? false
        shownFrame = isShown ? frame : nil
    }

    /// Takes the last frame off the layer. macOS keeps it while the window is hidden and would show it for a moment when
    /// the window comes back.
    func clear() {
        shownFrame = nil
        guard let layer = layer as? CAMetalLayer, !bounds.isEmpty else { return }
        SpriteRenderer.shared?.clear(layer)
    }

    /// Only snapshots call this. On a screen the layer shows the frames.
    override func draw(_ dirtyRect: NSRect) {
        guard let image = SpriteRenderer.shared?.image(of: makeFrame(bounds.size, .now), size: bounds.size, scale: 2)
        else { return }
        NSImage(cgImage: image, size: bounds.size).draw(in: bounds)
    }
}
