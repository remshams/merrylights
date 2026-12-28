import CoreGraphics
import Foundation

@testable import Merrylights

/// Counts how often light in the sky flares up.
struct SkyFlashes {
    /// Nobody sees a smaller change. A part of the light of one common rocket at its brightest, and not of what the
    /// measured sky reaches, because then one huge burst would hide the flashes of all others.
    private static let visibleChange = 0.1
    /// Frames a second.
    private static let rate = 30
    private static let columns = 16
    private static let pixelsPerPart = 20

    /// The most flashes that start within a second, in the light of the whole sky.
    let inWholeSky: Int
    /// The same for the part of the sky with the most flashes.
    let inOnePart: Int

    /// Draws `frame` without a background, so what it measures is only the light of the sprites. Nil when the sky stays
    /// dark, because then there is nothing to measure.
    init?(duration: Double, size: CGSize, frame: (Double) -> SpriteBatch) {
        self.init(duration: duration, size: size) { time, scale in
            SpriteRenderer.shared?.image(of: [frame(time)], size: size, scale: scale)
        }
    }

    /// The same for light that isn't made of sprites. `picture` draws a moment at a scale, without a background.
    init?(duration: Double, size: CGSize, picture: (Double, CGFloat) -> CGImage?) {
        let times = (0..<Int(duration * Double(Self.rate))).map { Double($0) / Double(Self.rate) }
        let burst = stride(from: Fireworks.rise, to: Fireworks.life, by: 0.1)
        guard
            let sky = Self.light(at: times, size: size, picture: picture),
            let rocket = Self.light(
                at: Array(burst), size: size,
                picture: { age, scale in
                    var batch = SpriteBatch()
                    Fireworks.add(Fireworks.Rocket(x: 0.5, seed: 0, scale: 1), age: age, size: size, to: &batch)
                    return SpriteRenderer.shared?.image(of: [batch], size: size, scale: scale)
                }),
            sky.joined().contains(where: { $0 > 0 }),
            let rocketInAPart = rocket.joined().max(), let rocketInTheSky = rocket.map(Self.sum).max()
        else { return nil }
        inWholeSky = Self.most(in: sky.map(Self.sum), comparedWith: rocketInTheSky)
        inOnePart =
            sky[0].indices.map { part in
                Self.most(in: sky.map { $0[part] }, comparedWith: rocketInAPart)
            }.max() ?? 0
    }

    /// The most bursts that start within a second. Rockets that are launched within a tenth of a second burst together.
    /// The drawn light can't show this, because the next burst adds up with the last one while that still glows.
    static func mostBursts(of launches: [Double]) -> Int {
        var bursts: [Double] = []
        for launch in launches.sorted() where launch - (bursts.last ?? -.infinity) > 0.1 { bursts.append(launch) }
        return bursts.map { start in bursts.count { $0 >= start && $0 < start + 1 } }.max() ?? 0
    }

    private static func most(in light: [Double], comparedWith rocket: Double) -> Int {
        FlashCount.most(in: light, change: rocket * visibleChange, window: rate)
    }

    private static func sum(_ parts: [Double]) -> Double { parts.reduce(0, +) }

    /// The light in each part of the sky, for each time.
    private static func light(at times: [Double], size: CGSize, picture: (Double, CGFloat) -> CGImage?) -> [[Double]]? {
        let scale = CGFloat(columns * pixelsPerPart) / size.width
        var light: [[Double]] = []
        for time in times {
            guard
                let image = picture(time, scale),
                let parts = self.light(of: image)
            else { return nil }
            light.append(parts)
        }
        return light
    }

    private static func light(of image: CGImage) -> [Double]? {
        guard let data = image.dataProvider?.data as Data? else { return nil }
        let rows = (image.height + pixelsPerPart - 1) / pixelsPerPart
        var light = [Double](repeating: 0, count: columns * rows)
        // Sprites are blue first, and what SwiftUI draws is red first.
        let (first, third) = image.byteOrderInfo == .order32Little ? (0.07, 0.21) : (0.21, 0.07)
        let (width, height) = (min(image.width, columns * pixelsPerPart), image.height)
        // A Debug build iterates over a range, and reads from Data, so slowly that the sky would hold up the other tests
        // for minutes.
        data.withUnsafeBytes { bytes in
            var y = 0
            while y < height {
                var x = 0
                while x < width {
                    let pixel = y * image.bytesPerRow + x * 4
                    light[y / pixelsPerPart * columns + x / pixelsPerPart] +=
                        first * Double(bytes[pixel]) + 0.72 * Double(bytes[pixel + 1]) + third
                        * Double(bytes[pixel + 2])
                    x += 1
                }
                y += 1
            }
        }
        return light
    }
}
