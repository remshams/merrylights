import MerryCore
import SwiftUI

/// Weihnachtspyramide: a candle pyramid rises. The candle heat slowly gets the propeller going and the tiers start to turn.
enum CandlePyramidShow: SurpriseShow {
    static let stills = [(name: "candle-pyramid", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
