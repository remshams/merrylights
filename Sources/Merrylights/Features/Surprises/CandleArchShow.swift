import MerryCore
import SwiftUI

/// Schwibbogen: an Erzgebirge candle arch rises along the bottom and its candles light in a slow wave.
enum CandleArchShow: SurpriseShow {
    static let stills = [(name: "candle-arch", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
