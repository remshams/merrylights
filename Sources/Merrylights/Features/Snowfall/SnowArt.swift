import MerryCore
import SwiftUI

/// Draws falling and settled snow.
enum SnowArt {
    /// Far flakes are fainter.
    private static let opacities = [0.55, 0.78, 0.95]

    /// Snow that is lower than this doesn't show.
    private static let barely: CGFloat = 0.5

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
                addCorners(of: drift, in: open, top: top, to: &batch)
                // The snow around the corners bends, so the columns leave it out.
                let lower = max(open.lowerBound, ledge.left + ledge.corner)
                let upper = min(open.upperBound, ledge.right - ledge.corner)
                guard lower < upper else { continue }
                let first = Int((lower - ledge.left) / step)
                let last = min(heights.count - 1, Int((upper - ledge.left) / step) + 1)
                for index in first...last {
                    let bend = Bend(of: heights, at: index)
                    let start = ledge.left + (CGFloat(index) - 0.5) * step
                    let end = start + step
                    let (from, to) = (max(lower, start), min(upper, end))
                    // A bare column would leave a thin line.
                    guard from < to, max(bend.left, bend.middle, bend.right) > barely else { continue }
                    // Nearly every column shows as a whole, and this runs in every frame.
                    let isCut = from > start || to < end
                    let part =
                        isCut ? bend.part(from: (from - start) / step, to: (to - start) / step) : bend
                    batch.sprites.append(
                        .drift(
                            from: from + lead.dx, to: to + lead.dx, y: ledge.y + lead.dy,
                            heights: (part.left, part.middle, part.right), top: top))
                }
            }
        }
    }

    /// Adds the snow around the round corners of a window, as far as they show in `open`.
    private static func addCorners(
        of drift: SnowDrift, in open: ClosedRange<CGFloat>, top: CGFloat, to batch: inout SpriteBatch
    ) {
        let (ledge, lead) = (drift.ledge, drift.lead)
        guard ledge.corner > 0 else { return }
        for (side, inward) in [(ledge.left, CGFloat(1)), (ledge.right, -1)] {
            let heights = SIMD4<Float>(
                (0...3).map { Float(height(of: drift, at: side + inward * ledge.corner * CGFloat($0) / 3)) })
            let highest = CGFloat(heights.max())
            // Deep snow bulges out past the side of the window, unless another window covers the corner.
            let bulge = open.contains(side) ? highest + Sprite.driftRim : 0
            let (middle, outer) = (side + inward * ledge.corner, side - inward * bulge)
            let from = max(min(outer, middle), open.lowerBound - bulge)
            let to = min(max(outer, middle), open.upperBound + bulge)
            guard from < to, highest > barely else { continue }
            batch.sprites.append(
                .driftCorner(
                    around: CGPoint(x: middle + lead.dx, y: ledge.y + ledge.corner + lead.dy), radius: ledge.corner,
                    steepest: SnowLedge.steepestAngle, reach: (from + lead.dx)...(to + lead.dx), heights: heights,
                    top: top))
        }
    }

    /// How high the surface that the columns draw is at `x`.
    private static func height(of drift: SnowDrift, at x: CGFloat) -> CGFloat {
        let place = (x - drift.ledge.left) / drift.step
        let index = min(drift.heights.count - 1, max(0, Int(place.rounded())))
        let across = place - CGFloat(index) + 0.5
        return Bend(of: drift.heights, at: index).part(from: across, to: across).left
    }

    /// The surface of one column. It bends between the points halfway to the neighbors, pulled toward the column's own
    /// height.
    private struct Bend {
        var left, middle, right: CGFloat

        init(of heights: [CGFloat], at index: Int) {
            middle = heights[index]
            left = index == 0 ? middle : (heights[index - 1] + middle) / 2
            right = index == heights.count - 1 ? middle : (heights[index + 1] + middle) / 2
        }

        /// The same surface between two places, where 0 is the left end of the column and 1 the right one.
        func part(from start: CGFloat, to end: CGFloat) -> Bend {
            func pull(_ first: CGFloat, _ second: CGFloat) -> CGFloat {
                let (before, after) = (left + (middle - left) * first, middle + (right - middle) * first)
                return before + (after - before) * second
            }
            var part = self
            (part.left, part.middle, part.right) = (pull(start, start), pull(start, end), pull(end, end))
            return part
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
