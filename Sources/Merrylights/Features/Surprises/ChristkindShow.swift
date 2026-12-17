import MerryCore
import SwiftUI

/// Christkind: a golden angel glides across and rings the Bescherung bell, leaving sparkles behind.
enum ChristkindShow: SurpriseShow {
    static let stills = [(name: "christkind", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
