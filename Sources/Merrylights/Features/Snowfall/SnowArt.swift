import MerryCore
import SwiftUI

/// Draws falling and settled snow.
enum SnowArt {
    static func drawFlakes(_ snow: Snowfall, in context: GraphicsContext) {
        // One path per depth keeps hundreds of flakes to a few fills.
        var layers = [Path(), Path(), Path()]
        var rims = [Path(), Path(), Path()]
        for flake in snow.flakes {
            let layer = flake.depth < 0.25 ? 0 : (flake.depth < 0.6 ? 1 : 2)
            layers[layer].addPath(.circle(flake.position.x, flake.position.y, flake.radius))
            rims[layer].addPath(.circle(flake.position.x, flake.position.y, flake.radius + 0.5))
        }
        for (index, opacity) in [0.55, 0.78, 0.95].enumerated() {
            // The faint blue rim keeps flakes visible on white windows. Filling it costs far less than stroking.
            context.fill(rims[index], with: .color(Color(hex: 0x6C8FB8).opacity(opacity * 0.35)))
            context.fill(layers[index], with: .color(.white.opacity(opacity)))
        }
    }

    static func drawDrifts(_ snow: Snowfall, in context: GraphicsContext) {
        for drift in snow.drifts where !drift.isEmpty {
            let surface = drift.surface
            guard let first = surface.first, let last = surface.last else { continue }
            let top = surface.map(\.y).min() ?? drift.ledge.y
            let shape = Path { path in
                path.move(to: CGPoint(x: first.x, y: drift.ledge.y + 1.5))
                path.addLine(to: first)
                for index in 1..<surface.count {
                    let middle = CGPoint(
                        x: (surface[index - 1].x + surface[index].x) / 2,
                        y: (surface[index - 1].y + surface[index].y) / 2)
                    path.addQuadCurve(to: middle, control: surface[index - 1])
                }
                path.addLine(to: last)
                path.addLine(to: CGPoint(x: last.x, y: drift.ledge.y + 1.5))
                path.closeSubpath()
            }
            // The rim, as a copy a little higher. A stroke costs more.
            context.fill(
                shape.offsetBy(dx: 0, dy: -0.8), with: .color(Color(hex: 0x7C9CC2).opacity(0.5)))
            context.fill(
                shape,
                with: .linearGradient(
                    Gradient(colors: [.white, Color(hex: 0xE4EFFA), Color(hex: 0xC4D9EE)]),
                    startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: drift.ledge.y + 1.5)))
        }
    }
}
