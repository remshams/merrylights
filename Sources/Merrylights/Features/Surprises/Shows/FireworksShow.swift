import MerryCore
import SwiftUI

/// One rocket after the other, and three together at the end.
enum FireworksShow: SurpriseShow {
    static let stills = [
        (name: "fireworks", time: 3.0), (name: "fireworks-2", time: 7.0), (name: "fireworks-3", time: 12.4),
    ]
    static let isSky = true

    static let launches: [(time: Double, x: CGFloat, scale: Double)] = [
        (0, 0.3, 1), (1.5, 0.7, 1), (2.9, 0.47, 1.05), (4.2, 0.18, 0.95), (4.25, 0.82, 0.95), (5.7, 0.53, 1.1),
        (7, 0.32, 1), (8.2, 0.74, 1), (9.6, 0.2, 1), (9.65, 0.5, 1.25), (9.7, 0.8, 1),
    ]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.rocket, variant: 0, isLit: true, in: box) }

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        for (index, launch) in launches.enumerated() {
            let rocket = Fireworks.Rocket(x: launch.x, seed: set.seed + index, scale: launch.scale)
            Fireworks.add(rocket, age: set.time - launch.time, size: set.size, to: &batch)
        }
    }
}
