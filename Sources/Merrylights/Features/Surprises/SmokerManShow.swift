import MerryCore
import SwiftUI

/// Räuchermännchen: an Erzgebirge incense smoker stands at the bottom edge and puffs smoke rings that drift up and nudge the lights.
enum SmokerManShow: SurpriseShow {
    static let stills = [(name: "smoker-man", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
