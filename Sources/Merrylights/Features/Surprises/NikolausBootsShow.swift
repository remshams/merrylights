import MerryCore
import SwiftUI

/// Nikolaus boots: boots line up along the bottom. Nikolaus fills them with oranges, nuts and chocolate, and one boot gets a Rute.
enum NikolausBootsShow: SurpriseShow {
    static let stills = [(name: "nikolaus-boots", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
