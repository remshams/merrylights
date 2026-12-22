import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

/// What the graphics chip draws for the snow on a window.
struct SnowArtTests {
    private static let size = CGSize(width: 400, height: 300)
    private static let frame = CGRect(x: 60, y: 120, width: 280, height: 150)
    private static let scale = 4

    /// How opaque the snow is at a place, from 0 to 1.
    private struct Picture {
        let bytes: [UInt8]
        let width: Int

        func cover(_ x: CGFloat, _ y: CGFloat) -> Double {
            let column = Int(x * CGFloat(scale)), row = Int(y * CGFloat(scale))
            return Double(bytes[(row * width + column) * 4 + 3]) / 255
        }

        /// The height at which the snow starts in a column, seen from above.
        func surface(at x: CGFloat) -> CGFloat? {
            let step = 1 / CGFloat(scale)
            return stride(from: 0, to: size.height, by: step).first { cover(x, $0) > 0.5 }
        }
    }

    /// Lets it snow on the window for some minutes and draws only what settled there.
    private func picture() throws -> Picture {
        var snow = Snowfall(size: Self.size, seed: 3)
        snow.setLedges(SnowLedge.ledges(of: [DesktopWindow(id: 1, frame: Self.frame)], in: Self.size))
        for _ in 0..<(400 * 30) { snow.advance(by: 1.0 / 30, weather: Weather(amount: 1)) }
        var batch = SpriteBatch()
        SnowArt.addDrifts(snow, to: &batch)
        let image = try #require(
            SpriteRenderer.shared?.image(of: [batch], size: Self.size, scale: CGFloat(Self.scale)))
        let bytes = [UInt8](try #require(image.dataProvider?.data as Data?))
        return Picture(bytes: bytes, width: image.width)
    }

    /// Snow used to be a flat strip that stood out over the round corners.
    @Test func snowLiesOnTheRoundCornersOfAWindow() throws {
        let picture = try picture()
        let radius = SnowLedge.windowCorner
        for (middle, outward) in [(Self.frame.minX + radius, -1.0), (Self.frame.maxX - radius, 1)] {
            /// A place so many points outside the arc, at an angle from the top.
            func cover(_ angle: CGFloat, _ above: CGFloat) -> Double {
                picture.cover(
                    middle + outward * sin(angle) * (radius + above),
                    Self.frame.minY + radius - cos(angle) * (radius + above))
            }
            for angle in stride(from: 0.1, through: SnowLedge.steepestAngle - 0.25, by: 0.1) {
                #expect(cover(angle, 0.3) > 0.9, "Bare at \(angle)")
                #expect(cover(angle, -2.5) < 0.1, "Over the window at \(angle)")
            }
            #expect(cover(SnowLedge.steepestAngle + 0.1, 0.3) < 0.1)
        }
    }

    /// The snow around a corner and the columns beside it are different sprites.
    @Test func theSnowHasNoStepWhereTheCornerStarts() throws {
        let picture = try picture()
        for x in [Self.frame.minX + SnowLedge.windowCorner, Self.frame.maxX - SnowLedge.windowCorner] {
            let (before, after) = (
                try #require(picture.surface(at: x - 0.2)), try #require(picture.surface(at: x + 0.2))
            )
            #expect(before < Self.frame.minY - 2)
            #expect(abs(before - after) <= 1 / CGFloat(Self.scale), "\(before) and \(after)")
        }
    }
}
