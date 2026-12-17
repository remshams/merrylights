import MerryCore
import SwiftUI

/// Stuck in the chimney: the menu bar is the chimney. Santa's boots kick down from the top edge until he pops free.
enum ChimneyShow: SurpriseShow {
    static let stills = [(name: "stuck-in-chimney", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
