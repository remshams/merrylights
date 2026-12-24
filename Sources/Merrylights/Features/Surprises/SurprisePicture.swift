import SwiftUI

/// The pixels of what a show draws in front of the garland, read back to find its figures.
struct SurprisePicture {
    struct Pixel {
        /// In points from the top left of the stage.
        let place: CGPoint
        /// Red, green, blue and 1.
        let color: SIMD4<Float>
    }

    /// Smoke, shadows and the light around a candle are fainter than this and no part of a figure.
    private static let faintest: Float = 0.4

    /// One for each square of `spacing` points in `area` that a figure covers.
    let pixels: [Pixel]

    init(_ set: StageSet, area: CGRect, spacing: CGFloat) {
        let view = Canvas { context, _ in
            var stage = context
            stage.translateBy(x: -area.minX, y: -area.minY)
            set.surprise.show.draw(set, stage)
        }
        guard let image = view.cgImage(size: area.size, scale: 1 / spacing),
            let bitmap = CGContext.sprite(width: image.width, height: image.height), let data = bitmap.data
        else {
            pixels = []
            return
        }
        bitmap.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let bytesPerRow = bitmap.bytesPerRow
        var pixels: [Pixel] = []
        for row in 0..<image.height {
            for column in 0..<image.width {
                // Blue, green, red and alpha, with the alpha multiplied in.
                let bytes = data.load(fromByteOffset: row * bytesPerRow + column * 4, as: SIMD4<UInt8>.self)
                let alpha = Float(bytes.w) / 255
                guard alpha > Self.faintest else { continue }
                let place = CGPoint(
                    x: area.minX + (CGFloat(column) + 0.5) * spacing, y: area.minY + (CGFloat(row) + 0.5) * spacing)
                let color = SIMD4<Float>(Float(bytes.z), Float(bytes.y), Float(bytes.x), 0) / (255 * alpha)
                pixels.append(Pixel(place: place, color: SIMD4(color.x, color.y, color.z, 1)))
            }
        }
        self.pixels = pixels
    }

    /// How far beside a figure a click still counts, in points. Figures move, and people aim at where they were.
    static let tolerance: CGFloat = 10

    /// True when a figure is at `point` or right beside it.
    static func hasFigure(_ set: StageSet, at point: CGPoint) -> Bool {
        let area = CGRect.square(around: point, side: 2 * tolerance)
        return !SurprisePicture(set, area: area, spacing: 1).pixels.isEmpty
    }
}
