import Metal
import SwiftUI

/// Images of the same size that sprites refer to by number.
final class SpriteSheet {
    let texture: any MTLTexture
    /// Shows hard pixels instead of smoothing them.
    let isPixelated: Bool

    /// Nil without images, or when one of them is missing.
    init?(_ images: [CGImage?], isPixelated: Bool = false) {
        let found = images.compactMap(\.self)
        guard let first = found.first, found.count == images.count else { return nil }
        let (width, height) = (first.width, first.height)
        let shape = MTLTextureDescriptor()
        shape.textureType = .type2DArray
        shape.pixelFormat = .bgra8Unorm
        shape.width = width
        shape.height = height
        shape.arrayLength = found.count
        guard let texture = SpriteRenderer.shared?.device.makeTexture(descriptor: shape),
            let context = CGContext.sprite(width: width, height: height), let data = context.data
        else { return nil }
        let frame = CGRect(x: 0, y: 0, width: width, height: height)
        for (slice, image) in found.enumerated() {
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
    /// A bitmap in the pixel format that sprites use, in new memory or in `data`.
    static func sprite(width: Int, height: Int, data: UnsafeMutableRawPointer? = nil, bytesPerRow: Int? = nil)
        -> CGContext?
    {
        CGContext(
            data: data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: bytesPerRow ?? width * 4,
            space: SpriteRenderer.colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
    }
}

extension Color {
    /// The color as plain numbers for a sprite. Looking it up is slow, so keep the result.
    var components: SIMD4<Float> {
        let color = resolve(in: EnvironmentValues())
        return SIMD4(color.red, color.green, color.blue, color.opacity)
    }
}

extension View {
    /// The view as an image with `scale` pixels per point.
    func cgImage(size: CGSize? = nil, scale: CGFloat = 2) -> CGImage? {
        let renderer = ImageRenderer(content: frame(width: size?.width, height: size?.height))
        renderer.scale = scale
        return renderer.cgImage
    }
}
