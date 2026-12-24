import CoreGraphics
import Foundation
import Testing

@testable import Merrylights

struct StreakTests {
    /// The sparks of a burst fly up, turn and sink, so for a moment both ends of a trail are close together. Once, such
    /// a trail became a straight bar for a frame.
    @Test func aTrailThatTurnsAroundStaysOnItsCurve() throws {
        let thickness: CGFloat = 2
        let streak = Sprite.streak(
            from: CGPoint(x: 100, y: 100), through: CGPoint(x: 100, y: 60), to: CGPoint(x: 102, y: 100),
            thickness: thickness, color: SIMD4(1, 1, 1, 1), opacity: 1)
        let size = CGSize(width: 200, height: 200)
        let image = try #require(
            SpriteRenderer.shared?.image(of: [SpriteBatch(sprites: [streak])], size: size, scale: 1))
        let data = try #require(image.dataProvider?.data as Data?)
        let lit: [CGPoint] = (0..<image.height).flatMap { y in
            (0..<image.width).filter { data[y * image.bytesPerRow + $0 * 4 + 1] > 0 }.map { CGPoint(x: $0, y: y) }
        }
        #expect(lit.contains(CGPoint(x: 101, y: 60)))
        let curve = CGRect(x: 100, y: 60, width: 2, height: 40)
        let glow = thickness * Sprite.streakGlow + 1
        let reach = curve.insetBy(dx: -glow, dy: -glow)
        #expect(lit.allSatisfy { reach.contains($0) })
    }
}
