import MerryCore
import SwiftUI

/// Foam or smoke. Its bubbles melt into one shape with one outline.
struct Cloud {
    typealias Bubble = (x: CGFloat, y: CGFloat, radius: CGFloat)

    static let foam = Cloud(shade: Color(hex: 0xF2D9A0), body: Color(hex: 0xFFF7E2), shine: .white)
    static let smoke = Cloud(shade: Color(hex: 0xB4BFD0), body: Color(hex: 0xDEE5EF), shine: Paint.snow, thins: true)
    static let fire = Cloud(
        shade: Color(hex: 0xF0651E), body: Color(hex: 0xFFAE2B), shine: Color(hex: 0xFFE9A8), thins: true)
    static let soot = Cloud(
        shade: Color(hex: 0x37323A), body: Color(hex: 0x57505C), shine: Color(hex: 0x665E6C), thins: true)

    let shade: Color
    let body: Color
    let shine: Color
    /// Small bubbles have a thinner outline, so what shrinks away doesn't end as black dots.
    var thins = false

    func draw(_ bubbles: [Bubble], in context: GraphicsContext) {
        /// Every bubble as one path, so each color is a single fill however many bubbles there are.
        func fill(_ color: Color, _ circle: (Bubble) -> Path) {
            var path = Path()
            for bubble in bubbles where bubble.radius > 0.5 { path.addPath(circle(bubble)) }
            context.fill(path, with: .color(color))
        }
        fill(Paint.ink) { .circle($0.x, $0.y, $0.radius + (thins ? min(1.7, $0.radius * 0.16) : 1.7)) }
        fill(shade) { .circle($0.x, $0.y, $0.radius) }
        fill(body) { .circle($0.x - $0.radius * 0.12, $0.y - $0.radius * 0.16, $0.radius * 0.84) }
        fill(shine) { .circle($0.x - $0.radius * 0.34, $0.y - $0.radius * 0.38, $0.radius * 0.24) }
    }

    /// A cloud that shoots out of a point, `age` seconds ago, and shrinks away. `angles` is where it goes in radians.
    func puff(
        from center: CGPoint, age: Double, life: Double, count: Int, reach: CGFloat, size: CGFloat, salt: Int,
        angles: ClosedRange<Double> = 0...(2 * .pi), in context: GraphicsContext
    ) {
        guard age > 0, age < life else { return }
        let out = 1 - exp(-age * 7)
        let bubbles = (0..<count).map { index -> Bubble in
            let own = life * (0.75 + 0.25 * scatter(index, salt + 1))
            let angle = angles.lowerBound + (angles.upperBound - angles.lowerBound) * scatter(index, salt)
            let way = reach * scatter(index, salt + 2) * out
            let left = max(0, 1 - pow(age / own, 2.2))
            return (
                center.x + cos(angle) * way, center.y + sin(angle) * way - 34 * age * age,
                size * (0.6 + 0.6 * scatter(index, salt + 3)) * (0.35 + 0.65 * out) * left
            )
        }
        draw(bubbles, in: context)
    }
}
