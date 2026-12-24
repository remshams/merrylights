import MerryCore
import SwiftUI

/// The figures of a stopped show as flakes, which start in the figures' colors, turn white, fall and melt.
struct Crumble {
    private struct Flake {
        let start: CGPoint
        let color: SIMD4<Float>
        /// Seconds until it comes loose.
        let delay: Double
        /// Points per second.
        let drift: Double
        /// Points per second, gained in each second.
        let pull: Double
    }

    /// Points between two flakes.
    private static let spacing: CGFloat = 5
    /// More would cost too much for the largest figures. They get fewer and bigger flakes.
    static let mostFlakes = 4000
    private static let smallestRadius: CGFloat = 2.9
    /// The last flake comes loose after this many seconds.
    private static let latest = 0.12
    /// Seconds until a loose flake is white, and until it starts to melt.
    private static let white = 0.2
    private static let melts = 0.3

    private let flakes: [Flake]
    private let radius: CGFloat

    init(_ set: StageSet) {
        let area = CGRect(origin: .zero, size: set.size)
        let pixels = SurprisePicture(set, area: area, spacing: Self.spacing).pixels
        let step = max(1, (pixels.count + Self.mostFlakes - 1) / Self.mostFlakes)
        radius = Self.smallestRadius * CGFloat(step).squareRoot()
        flakes = stride(from: 0, to: pixels.count, by: step).map { index in
            Flake(
                start: pixels[index].place, color: pixels[index].color, delay: scatter(index, 1) * Self.latest,
                drift: (scatter(index, 2) - 0.5) * 46, pull: 140 + scatter(index, 3) * 180)
        }
    }

    /// Adds the flakes `age` seconds after the stop.
    func add(to batch: inout SpriteBatch, age: Double) {
        for flake in flakes {
            let loose = max(0, age - flake.delay)
            let shown = 1 - StageSet.ease(Self.melts, Performance.farewell - Self.latest, at: loose)
            guard shown > 0 else { continue }
            let place = CGPoint(
                x: flake.start.x + flake.drift * loose, y: flake.start.y + flake.pull * loose * loose / 2)
            let size = radius * (1 - 0.4 * StageSet.progress(0, Performance.farewell, at: loose))
            let whiteness = StageSet.ease(0, Self.white, at: loose)
            if whiteness > 0 { batch.sprites.append(.flake(at: place, radius: size, opacity: shown)) }
            if whiteness < 1 {
                var color = flake.color
                color.w = Float(shown * (1 - whiteness))
                batch.sprites.append(.disc(at: place, radius: size, color: color))
            }
        }
    }
}
