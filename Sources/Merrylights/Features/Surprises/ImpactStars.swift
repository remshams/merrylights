import MerryCore
import SwiftUI

extension GraphicsContext {
    /// The stars that fly off when something hits something `age` seconds ago. `reach` is how far they get.
    func impactStars(at point: CGPoint, age: Double, count: Int, reach: CGFloat) {
        let life = 0.8
        guard age > 0, age < life else { return }
        let size = 9 * (1 - age / life)
        let way = 14 + reach * (1 - exp(-age * 6))
        for index in 0..<count {
            let angle = Double(index) / Double(count) * 2 * .pi + scatter(index, 51)
            let distance = way * (0.6 + 0.5 * scatter(index, 52))
            let star = Path.star(
                point.x + cos(angle) * distance, point.y + sin(angle) * distance + 60 * age * age, outer: size,
                inner: size * 0.42)
            paint(star, index.isMultiple(of: 2) ? Paint.gold : Paint.snow, outline: min(1, size / 5))
        }
    }
}
