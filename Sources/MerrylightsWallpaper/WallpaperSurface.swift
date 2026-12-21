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

    private var size: CGSize
    private var scale: CGFloat
    private let display: CGDirectDisplayID
    private let show = SpriteRenderer.makeLayer()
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
        self.display = display ?? CGMainDisplayID()
        self.look = look
        let sprites = CharmSprites(picture: CharmPictureFiles().picture)
        scene = NightShowScene(sprites: sprites, greetingPlace: .belowClock)
        show.isHidden = true
        picture.addSublayer(show)
        context.layer = picture
        layOut()
    }

    /// Follows a display that changes its resolution.
    func fit(_ size: CGSize, scale: CGFloat) {
        guard size != self.size || scale != self.scale else { return }
        self.size = size
        self.scale = scale
        layOut()
    }

    /// The show takes the new look with its next frame. The still picture shows only the greeting.
    func wear(_ look: NightWallpaperLook) {
        let isSamePicture = look.greeting == self.look.greeting
        self.look = look
        if !isSamePicture { paintStill() }
    }

    private func layOut() {
        changeLayers {
            picture.frame = CGRect(origin: .zero, size: size)
            picture.contentsScale = scale
            show.frame = picture.bounds
            show.contentsScale = scale
            show.drawableSize = CGSize(width: size.width * scale, height: size.height * scale)
        }
        paintStill()
    }

    private func paintStill() {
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
        CGContext.sprite(
            width: width, height: height, data: picture.baseAddress, bytesPerRow: picture.bytesPerRow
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
        // Nobody sees the lock screen of a display that sleeps, so look again only now and then.
        guard CGDisplayIsAsleep(display) == 0 else {
            clock?.fireDate = Date(timeIntervalSinceNow: 1)
            return
        }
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
