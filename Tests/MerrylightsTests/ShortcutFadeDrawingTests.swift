import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

@MainActor
struct ShortcutFadeDrawingTests {
    private let size = CGSize(width: 800, height: 500)
    private let charms = Snapshots.makeRuntime().sprites

    /// How much of the garland covers the screen after `frames` frames at `FrameRate.smooth`, as the sum of its alpha.
    private func cover(of scene: GarlandScene, after frames: Int, isFaded: Bool) throws -> Double {
        var look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, twinkle: Twinkle(pattern: .steady))
        look.isFaded = isFaded
        let step = 1 / Double(FrameRate.smooth.rawValue)
        for _ in 0..<frames { scene.advance(by: step, time: 0, look: look, size: size) }
        var batch = SpriteBatch()
        scene.add(to: &batch, look: look)
        let renderer = try #require(SpriteRenderer.shared)
        let image = try #require(renderer.image(of: [batch], size: size, scale: 1))
        return try alpha(of: image)
    }

    private func alpha(of image: CGImage) throws -> Double {
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try #require(
            CGContext(
                data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return stride(from: 3, to: pixels.count, by: 4).reduce(0) { $0 + Double(pixels[$1]) }
    }

    @Test func holdingTheShortcutFadesEveryCharmAndLettingGoBringsThemBack() throws {
        let scene = GarlandScene(sprites: charms)
        // The garland has hung for a while, so the lights that come back aren't their second flash in a moment.
        let shown = try cover(of: scene, after: Int(FrameRate.smooth.rawValue), isFaded: false)
        let frames = Int((ShortcutFade.duration * Double(FrameRate.smooth.rawValue)).rounded(.up))
        let faded = try cover(of: scene, after: frames, isFaded: true)
        // The cable stays, so the cover can't drop to the faintest charm.
        #expect(faded < shown * 0.5)
        #expect(faded > 0)
        let back = try cover(of: scene, after: frames, isFaded: false)
        #expect(abs(back - shown) < shown * 0.01)
    }

    /// `SpriteView` doesn't draw the same picture again, so a garland that is gone costs the window server nothing.
    @Test func aGarlandThatIsGoneStaysTheSamePictureUntilItComesBack() {
        let scene = GarlandScene(sprites: charms)
        var look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0.4)
        look.fadedOpacity = 0
        var time = 0.0
        func nextPicture() -> SpriteBatch {
            let step = 1 / Double(FrameRate.smooth.rawValue)
            time += step
            scene.advance(by: step, time: time, look: look, size: size)
            var batch = SpriteBatch()
            scene.add(to: &batch, look: look)
            return batch
        }
        for _ in 0..<Int(FrameRate.smooth.rawValue) { _ = nextPicture() }
        let shown = nextPicture()
        #expect(nextPicture() != shown)
        look.isFaded = true
        for _ in 0..<Int(FrameRate.smooth.rawValue) { _ = nextPicture() }
        let gone = nextPicture()
        // The cable stays.
        #expect(!gone.sprites.isEmpty)
        for _ in 0..<100 { #expect(nextPicture() == gone) }
        look.isFaded = false
        #expect(nextPicture() != gone)
    }
}
