import MerryCore
import SwiftUI

/// Draws falling and settled snow.
enum SnowArt {
    /// Far flakes are fainter.
    private static let opacities = [0.55, 0.78, 0.95]

    static func addFlakes(_ snow: Snowfall, to batch: inout SpriteBatch) {
        for flake in snow.flakes {
            let opacity = opacities[flake.depth < 0.25 ? 0 : (flake.depth < 0.6 ? 1 : 2)]
            batch.sprites.append(.flake(at: flake.position, radius: flake.radius, opacity: opacity))
        }
    }

    static func addDrifts(_ snow: Snowfall, to batch: inout SpriteBatch) {
        for drift in snow.shownDrifts where !drift.isEmpty {
            let (heights, ledge, step, lead) = (drift.heights, drift.ledge, drift.step, drift.lead)
            let top = heights.max() ?? 0
            for open in ledge.open {
                let first = Int((open.lowerBound - ledge.left) / step)
                let last = min(heights.count - 1, Int((open.upperBound - ledge.left) / step) + 1)
                for index in first...last {
                    let height = heights[index]
                    // Each column bends between the points halfway to its neighbors, which rounds the surface.
                    let x = ledge.left + CGFloat(index) * step
                    let left = index == 0 ? height : (heights[index - 1] + height) / 2
                    let right = index == heights.count - 1 ? height : (heights[index + 1] + height) / 2
                    let (from, to) = (max(open.lowerBound, x - step / 2), min(open.upperBound, x + step / 2))
                    // A bare column would leave a thin line.
                    guard from < to, max(left, height, right) > 0.5 else { continue }
                    batch.sprites.append(
                        .drift(
                            from: from + lead.dx, to: to + lead.dx, y: ledge.y + lead.dy,
                            heights: (left, height, right), top: top))
                }
            }
        }
    }

    // MARK: Crumbs

    private static let white = SIMD4<Float>(1, 1, 1, 1)
    /// Not quite white, so it shows on white windows.
    private static let grain = SIMD4<Float>(0.9, 0.945, 0.985, 1)
    private static let shade = SIMD4<Float>(0.77, 0.86, 0.95, 1)
    private static let rim = SIMD4<Float>(0.486, 0.612, 0.761, 0.6)

    static func addCrumbs(_ snow: Snowfall, to batch: inout SpriteBatch) {
        for crumb in snow.crumbs {
            let opacity = min(1, crumb.left * 2.5)
            switch crumb.kind {
            case .dust, .splinter:
                batch.sprites.append(
                    .disc(at: crumb.position, radius: crumb.radius + 0.6, color: rim.faded(to: opacity)))
                batch.sprites.append(.disc(at: crumb.position, radius: crumb.radius, color: grain.faded(to: opacity)))
            case .mist:
                // It spreads while it fades.
                batch.sprites.append(
                    .glow(
                        at: crumb.position, radius: crumb.radius * (2 - crumb.left), color: white,
                        strength: crumb.left * 0.2))
            case .lump: addLump(crumb, to: &batch)
            case .flake:
                let lead = snow.lead(of: crumb)
                let spot = CGPoint(x: crumb.position.x + lead.dx, y: crumb.position.y + lead.dy)
                batch.sprites.append(.flake(at: spot, radius: crumb.radius, opacity: opacity))
            }
        }
    }

    /// A few balls that stick together. The rims of all come first, then the shade and the side in the light, so the
    /// balls look like one piece.
    private static func addLump(_ crumb: SnowCrumb, to batch: inout SpriteBatch) {
        let balls = (0..<6).map { index -> (spot: CGPoint, radius: CGFloat) in
            guard index > 0 else { return (crumb.position, crumb.radius * 0.72) }
            let angle = crumb.angle + Double(index) * .pi * 2 / 5
            let reach = crumb.radius * (0.42 + 0.25 * scatter(index, crumb.seed))
            return (
                CGPoint(x: crumb.position.x + cos(angle) * reach, y: crumb.position.y + sin(angle) * reach),
                crumb.radius * (0.36 + 0.24 * scatter(index, crumb.seed + 1))
            )
        }
        for ball in balls { batch.sprites.append(.disc(at: ball.spot, radius: ball.radius + 0.8, color: rim)) }
        for ball in balls { batch.sprites.append(.disc(at: ball.spot, radius: ball.radius, color: shade)) }
        for ball in balls {
            let light = CGPoint(x: ball.spot.x - ball.radius * 0.2, y: ball.spot.y - ball.radius * 0.3)
            batch.sprites.append(.disc(at: light, radius: ball.radius * 0.62, color: white))
        }
    }
}

extension SIMD4<Float> {
    fileprivate func faded(to opacity: Double) -> Self {
        var color = self
        color.w *= Float(opacity)
        return color
    }
}
