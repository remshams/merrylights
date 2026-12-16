import MerryCore
import SwiftUI

/// Renders charms to images once and keeps them, so a frame only places them.
final class CharmSprites {
    struct Key: Hashable {
        let charm: Charm
        let variant: Int
        let isLit: Bool
        let size: Int
        let isRetro: Bool
    }

    /// The icon size of the 1995 app.
    private static let retroPixels = 32
    private static let mostImages = 400

    private let picture: (UUID) -> CGImage?
    private var images: [Key: CGImage] = [:]

    /// `picture` loads a charm the user added.
    init(picture: @escaping @MainActor (UUID) -> CGImage?) { self.picture = picture }

    /// The width in pixels of the images for charms of a size.
    static func pixels(size: CGFloat, isRetro: Bool) -> Int {
        Int((isRetro ? CGFloat(retroPixels) : size.rounded() * 2) * CharmSprite.room)
    }

    func image(for charm: Charm, variant: Int, isLit: Bool, size: CGFloat, isRetro: Bool) -> CGImage? {
        var variant = variant
        if case .builtIn(let kind) = charm { variant %= kind.variantCount } else { variant = 0 }
        let key = Key(charm: charm, variant: variant, isLit: isLit, size: Int(size.rounded()), isRetro: isRetro)
        if let image = images[key] { return image }
        guard let image = render(key) else { return nil }
        if images.count >= Self.mostImages { images.removeAll() }
        images[key] = image
        return image
    }

    private func render(_ key: Key) -> CGImage? {
        // A quarter of extra room keeps outlines that reach past the 64 by 64 box.
        let side = CGFloat(key.isRetro ? Self.retroPixels : key.size)
        let full = side * CharmSprite.room
        let canvas = Canvas { context, _ in
            context.picture(at: CGPoint(x: full / 2, y: full / 2), size: side) { box in
                switch key.charm {
                case .builtIn(let kind):
                    CharmArt.draw(kind, variant: key.variant, isLit: key.isLit, in: box)
                case .custom(let id):
                    guard let picture = self.picture(id) else { return }
                    let scale = 62 / CGFloat(max(picture.width, picture.height, 1))
                    let fitted = CGSize(width: CGFloat(picture.width) * scale, height: CGFloat(picture.height) * scale)
                    let frame = CGRect(
                        x: 32 - fitted.width / 2, y: 32 - fitted.height / 2, width: fitted.width, height: fitted.height)
                    box.draw(Image(decorative: picture, scale: 1), in: frame)
                }
            }
        }
        let renderer = ImageRenderer(content: canvas.frame(width: full, height: full))
        renderer.scale = key.isRetro ? 1 : 2
        guard let image = renderer.cgImage else { return nil }
        return key.isRetro ? RetroPalette.reduce(image) ?? image : image
    }
}

enum CharmSprite {
    /// The image is this much larger than the charm's box.
    static let room: CGFloat = 1.25
}

/// Reduces a picture to the 216 colors every Mac of 1995 could show, with hard edges.
enum RetroPalette {
    static func reduce(_ image: CGImage) -> CGImage? {
        let (width, height) = (image.width, image.height)
        guard
            let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let data = context.data
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let pixels = data.bindMemory(to: UInt8.self, capacity: width * height * 4)
        for pixel in 0..<width * height {
            let offset = pixel * 4
            let alpha = Int(pixels[offset + 3])
            guard alpha > 110 else {
                for channel in 0..<4 { pixels[offset + channel] = 0 }
                continue
            }
            for channel in 0..<3 {
                let full = min(255, Int(pixels[offset + channel]) * 255 / alpha)
                pixels[offset + channel] = UInt8((full + 25) / 51 * 51)
            }
            pixels[offset + 3] = 255
        }
        return context.makeImage()
    }
}
