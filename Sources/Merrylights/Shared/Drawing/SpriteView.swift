import AppKit
import QuartzCore

/// Plays sprite batches at a frame rate that can change at any time.
final class SpriteView: NSView {
    /// For snow, fading lights and everything else that moves slowly. Views that share a rate also share the moment they
    /// draw, so macOS puts the screen together once for all of them.
    static let calmFrameRate: Float = 20

    /// Frames per second, or nil to stand still. Every frame costs, so ask for no more than the motion needs.
    var frameRate: Float? {
        didSet { if frameRate != oldValue { updateClock() } }
    }

    private let makeFrame: (CGSize, Date) -> [SpriteBatch]
    private var clock: CADisplayLink?

    /// `makeFrame` moves the scene to a point in time and returns what it looks like.
    init(frameRate: Float? = calmFrameRate, makeFrame: @escaping (CGSize, Date) -> [SpriteBatch]) {
        self.frameRate = frameRate
        self.makeFrame = makeFrame
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func makeBackingLayer() -> CALayer {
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
        guard let layer = layer as? CAMetalLayer, let window else { return }
        let scale = window.backingScaleFactor
        let pixels = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        layer.contentsScale = scale
        if layer.drawableSize != pixels { layer.drawableSize = pixels }
    }

    private func updateClock() {
        if let frameRate {
            clock?.preferredFrameRateRange = CAFrameRateRange(
                minimum: frameRate, maximum: frameRate, preferred: frameRate)
        }
        clock?.isPaused = frameRate == nil
    }

    @objc private func showFrame() {
        guard let layer = layer as? CAMetalLayer, !bounds.isEmpty else { return }
        SpriteRenderer.shared?.draw(makeFrame(bounds.size, .now), on: layer, size: bounds.size)
    }

    /// Only snapshots call this. On a screen the layer shows the frames.
    override func draw(_ dirtyRect: NSRect) {
        guard let image = SpriteRenderer.shared?.image(of: makeFrame(bounds.size, .now), size: bounds.size, scale: 2)
        else { return }
        NSImage(cgImage: image, size: bounds.size).draw(in: bounds)
    }
}
