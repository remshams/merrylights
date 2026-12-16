import MerryCore
import SwiftUI

/// Draws falling and settled snow.
enum SnowArt {
    /// Far flakes are fainter. The faint blue rim keeps flakes visible on white windows.
    private static let shades = [0.55, 0.78, 0.95].map { opacity in
        (rim: Color(hex: 0x6C8FB8).opacity(opacity * 0.35).components, body: Color.white.opacity(opacity).components)
    }

    static func addFlakes(_ snow: Snowfall, to batch: inout SpriteBatch) {
        for flake in snow.flakes {
            let shade = shades[flake.depth < 0.25 ? 0 : (flake.depth < 0.6 ? 1 : 2)]
            batch.sprites.append(.disc(at: flake.position, radius: flake.radius + 0.5, color: shade.rim))
            batch.sprites.append(.disc(at: flake.position, radius: flake.radius, color: shade.body))
        }
    }

    static func addDrifts(_ snow: Snowfall, to batch: inout SpriteBatch) {
        for drift in snow.drifts where !drift.isEmpty {
            let (heights, ledge) = (drift.heights, drift.ledge)
            let step = (ledge.right - ledge.left) / CGFloat(heights.count - 1)
            let top = heights.max() ?? 0
            for (index, height) in heights.enumerated() {
                // Each column bends between the points halfway to its neighbors, which rounds the surface.
                let x = ledge.left + CGFloat(index) * step
                let left = index == 0 ? height : (heights[index - 1] + height) / 2
                let right = index == heights.count - 1 ? height : (heights[index + 1] + height) / 2
                batch.sprites.append(
                    .drift(
                        from: max(ledge.left, x - step / 2), to: min(ledge.right, x + step / 2), y: ledge.y,
                        heights: (left, height, right), top: top))
            }
        }
    }
}
