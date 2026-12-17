import MerryCore
import SwiftUI

/// Nussknacker parade: a nutcracker soldier marches in, cracks a walnut, and the shell bits fly into the garland.
enum NutcrackerShow: SurpriseShow {
    static let stills = [(name: "nutcracker", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
