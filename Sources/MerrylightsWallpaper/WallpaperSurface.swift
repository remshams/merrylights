import AppKit
import IOSurface
import MerryCore

/// The night wallpaper of one desktop, in layers that macOS shows in its own windows.
///
/// It is a still picture that costs nothing until the screen is locked. Then the night show goes on from there.
final class WallpaperSurface {
    let context: CAContext
    /// True while the show plays.
    var isAlive = false {
        didSet { if isAlive != oldValue { isAlive ? play() : rest() } }
    }

    private let size: CGSize
    private let scale: CGFloat
    private let show = CAMetalLayer()
    private var still: CGImage?
    private let scene: NightShowScene
    private let picture = CALayer()
    private var look: NightWallpaperLook
    private var clock: Timer?

    /// Nil when macOS doesn't let it make layers for another process.
    init?(size: CGSize, scale: CGFloat, display: UInt32?, look: NightWallpaperLook) {
        guard let context = CAContext.remoteContext(options: display.map { ["displayId": $0] } ?? [:]),
            context.contextId != 0
        else { return nil }
        self.context = context
        self.size = size
        self.scale = scale
        self.look = look
        let sprites = CharmSprites(picture: CharmPictureFiles().picture)
        scene = NightShowScene(sprites: sprites, greetingPlace: .belowClock)
        picture.frame = CGRect(origin: .zero, size: size)
        picture.contentsScale = scale
        show.frame = picture.bounds
        show.contentsScale = scale
        show.device = SpriteRenderer.shared?.device
        show.pixelFormat = .bgra8Unorm
        show.colorspace = SpriteRenderer.colorSpace
        show.drawableSize = CGSize(width: size.width * scale, height: size.height * scale)
        show.isHidden = true
        picture.addSublayer(show)
        context.layer = picture
        wear(look)
    }

    /// Changes the still picture at once. The show takes the new look with its next frame.
    func wear(_ look: NightWallpaperLook) {
        self.look = look
        still = SpriteRenderer.shared?.image(
            of: scene.village(size: size, time: NightShowScene.greeted, greeting: look.greeting), size: size,
            scale: scale)
        changeLayers { picture.contents = still }
    }

    func close() {
        rest()
        context.invalidate()
    }

    func snapshot() -> IOSurface? {
        let (width, height) = (Int(size.width * scale), Int(size.height * scale))
        guard let still,
            let picture = IOSurface(properties: [
                .width: width, .height: height, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA,
            ])
        else { return nil }
        picture.lock(options: [], seed: nil)
        defer { picture.unlock(options: [], seed: nil) }
        CGContext(
            data: picture.baseAddress, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: picture.bytesPerRow, space: SpriteRenderer.colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )?.draw(still, in: CGRect(x: 0, y: 0, width: width, height: height))
        return picture
    }

    private func play() {
        let begin = Date.now.addingTimeInterval(-NightShowScene.greeted)
        let clock = Timer(timeInterval: 1 / Double(FrameRate.smooth.rawValue), repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.showFrame(at: Date.now.timeIntervalSince(begin)) }
        }
        self.clock = clock
        RunLoop.main.add(clock, forMode: .common)
        showFrame(at: NightShowScene.greeted)
        changeLayers { show.isHidden = false }
    }

    private func rest() {
        clock?.invalidate()
        clock = nil
        changeLayers { show.isHidden = true }
    }

    private func showFrame(at time: Double) {
        // Nobody sees the lock screen of a display that sleeps.
        guard CGDisplayIsAsleep(CGMainDisplayID()) == 0 else { return }
        let garland = GarlandLook(
            garland: look.garland, size: look.charmSize, isRetro: look.isRetro, twinkle: look.twinkle)
        scene.advance(size: size, to: time, look: garland, isSnowCalm: look.isSnowCalm)
        SpriteRenderer.shared?.draw(
            scene.sprites(size: size, time: time, greeting: look.greeting, look: garland), on: show, size: size)
    }

    private func changeLayers(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
        CATransaction.flush()
    }
}
