import Metal
import SwiftUI

/// Small pictures that share a sheet, back to front. The graphics chip draws the whole list in one call, and a frame
/// is one or a few batches.
struct SpriteBatch {
    var sprites: [Sprite] = []
    /// The images that the sprites of the kind `.image` show.
    var sheet: SpriteSheet?
}

/// One rectangle with something in it. `SpriteShader` reads the same layout.
struct Sprite {
    enum Kind: UInt32 {
        case disc, image, glow, wire, drift, ray, sparkle
    }

    /// The middle and half of the size, in points from the top left of the screen.
    var center: SIMD2<Float>
    var half: SIMD2<Float>
    /// Cosine and sine of the rotation.
    var axis = SIMD2<Float>(1, 0)
    var data = SIMD2<Float>()
    var color = SIMD4<Float>()
    var kind: UInt32
    /// The number of an image on the sheet, or the second color of a ray.
    var slice: UInt32 = 0
    private var unused = SIMD2<Float>()

    private init(_ kind: Kind, center: SIMD2<Float>, half: SIMD2<Float>) {
        self.kind = kind.rawValue
        self.center = center
        self.half = half
    }

    static func disc(at center: CGPoint, radius: CGFloat, color: SIMD4<Float>) -> Sprite {
        // Half a point more leaves room for the soft edge.
        var sprite = Sprite(.disc, center: SIMD2(center), half: SIMD2(repeating: Float(radius) + 0.5))
        sprite.data.x = Float(radius)
        sprite.color = color
        return sprite
    }

    /// A picture from the batch's sheet.
    static func image(_ slice: Int, at center: CGPoint, side: CGFloat, angle: Double, opacity: Double) -> Sprite {
        var sprite = Sprite(.image, center: SIMD2(center), half: SIMD2(repeating: Float(side) / 2))
        sprite.axis = SIMD2(Float(cos(angle)), Float(sin(angle)))
        sprite.color.w = Float(opacity)
        sprite.slice = UInt32(slice)
        sprite.data.x = 1
        return sprite
    }

    /// A picture that fills `frame`. `shown` cuts off its right side, where 1 shows all of it.
    static func image(_ slice: Int, in frame: CGRect, opacity: Double = 1, shown: Double = 1) -> Sprite {
        var sprite = Sprite(
            .image, center: SIMD2(CGPoint(x: frame.midX, y: frame.midY)),
            half: SIMD2(Float(frame.width), Float(frame.height)) / 2)
        sprite.color.w = Float(opacity)
        sprite.slice = UInt32(slice)
        sprite.data.x = Float(shown)
        return sprite
    }

    /// Turns the sprite around a point that may lie outside its middle.
    func turned(by angle: Double, around point: CGPoint) -> Sprite {
        var sprite = self
        let (cosine, sine) = (Float(cos(angle)), Float(sin(angle)))
        let arm = center - SIMD2(point)
        sprite.center = SIMD2(point) + SIMD2(arm.x * cosine - arm.y * sine, arm.x * sine + arm.y * cosine)
        sprite.axis = SIMD2(cosine, sine)
        return sprite
    }

    /// A star with four long points.
    static func sparkle(at center: CGPoint, outer: CGFloat, inner: CGFloat, color: SIMD4<Float>) -> Sprite {
        var sprite = Sprite(.sparkle, center: SIMD2(center), half: SIMD2(repeating: Float(outer) + 0.5))
        sprite.data = SIMD2(Float(outer), Float(inner))
        sprite.color = color
        return sprite
    }

    /// A strip of northern lights that glows in `color` near its lower end and fades into `top`, as 0xRRGGBB.
    static func ray(in frame: CGRect, color: SIMD4<Float>, top: UInt32, strength: Double) -> Sprite {
        var sprite = Sprite(
            .ray, center: SIMD2(CGPoint(x: frame.midX, y: frame.midY)),
            half: SIMD2(Float(frame.width), Float(frame.height)) / 2)
        sprite.color = color
        sprite.color.w = Float(strength)
        sprite.slice = top
        return sprite
    }

    /// A soft round light that brightens what is behind it, like `GraphicsContext.glow`.
    static func glow(at center: CGPoint, radius: CGFloat, color: SIMD4<Float>, strength: Double) -> Sprite {
        var sprite = Sprite(.glow, center: SIMD2(center), half: SIMD2(repeating: Float(radius)))
        sprite.color = color
        sprite.color.w = Float(strength)
        return sprite
    }

    /// One straight piece of cable. `distance` is the length of the cable before it, which keeps the twist regular.
    static func wire(from start: CGPoint, to end: CGPoint, distance: CGFloat, isRetro: Bool) -> Sprite {
        let length = max(hypot(end.x - start.x, end.y - start.y), 0.001)
        let middle = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
        var sprite = Sprite(.wire, center: SIMD2(middle), half: SIMD2(Float(length) / 2, 2.6))
        sprite.axis = SIMD2(Float((end.x - start.x) / length), Float((end.y - start.y) / length))
        sprite.data = SIMD2(Float(distance + length / 2), isRetro ? 1 : 0)
        return sprite
    }

    /// A piece of settled snow on a ledge at `y`. Its surface bends from `heights.0` to `heights.2`, pulled toward
    /// `heights.1`. `top` is the highest snow on the ledge, where the shading starts.
    static func drift(
        from left: CGFloat, to right: CGFloat, y: CGFloat, heights: (CGFloat, CGFloat, CGFloat), top: CGFloat
    ) -> Sprite {
        let highest = max(heights.0, heights.1, heights.2) + 2
        let lowest: CGFloat = -2.5
        let center = CGPoint(x: (left + right) / 2, y: y - (highest + lowest) / 2)
        var sprite = Sprite(
            .drift, center: SIMD2(center), half: SIMD2(Float(right - left) / 2, Float(highest - lowest) / 2))
        sprite.data = SIMD2(Float(highest + lowest) / 2, Float(top))
        sprite.color = SIMD4(Float(heights.0), Float(heights.1), Float(heights.2), 0)
        return sprite
    }
}

/// Images of the same size that sprites refer to by number.
final class SpriteSheet {
    let texture: any MTLTexture
    /// Shows hard pixels instead of smoothing them.
    let isPixelated: Bool

    /// `width` and `height` are the size of every image in pixels.
    init?(_ images: [CGImage], width: Int, height: Int, isPixelated: Bool = false) {
        let shape = MTLTextureDescriptor()
        shape.textureType = .type2DArray
        shape.pixelFormat = .bgra8Unorm
        shape.width = width
        shape.height = height
        shape.arrayLength = images.count
        guard !images.isEmpty, width > 0, height > 0,
            let texture = SpriteRenderer.shared?.device.makeTexture(descriptor: shape),
            let context = CGContext.sprite(width: width, height: height), let data = context.data
        else { return nil }
        let frame = CGRect(x: 0, y: 0, width: width, height: height)
        for (slice, image) in images.enumerated() {
            context.clear(frame)
            context.draw(image, in: frame)
            texture.replace(
                region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, slice: slice, withBytes: data,
                bytesPerRow: context.bytesPerRow, bytesPerImage: 0)
        }
        self.texture = texture
        self.isPixelated = isPixelated
    }
}

extension CGContext {
    /// A bitmap in the pixel format that sprites use.
    static func sprite(width: Int, height: Int) -> CGContext? {
        CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: SpriteRenderer.colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
    }
}

extension SIMD2<Float> {
    fileprivate init(_ point: CGPoint) { self.init(Float(point.x), Float(point.y)) }
}

extension Color {
    /// The color as plain numbers for a sprite. Looking it up is slow, so keep the result.
    var components: SIMD4<Float> {
        let color = resolve(in: EnvironmentValues())
        return SIMD4(color.red, color.green, color.blue, color.opacity)
    }
}

extension View {
    /// The view as an image for a sprite sheet, with two pixels per point.
    func cgImage(size: CGSize? = nil) -> CGImage? {
        let renderer = ImageRenderer(content: frame(width: size?.width, height: size?.height))
        renderer.scale = 2
        return renderer.cgImage
    }
}
