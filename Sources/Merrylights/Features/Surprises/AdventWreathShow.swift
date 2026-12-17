import MerryCore
import SwiftUI

/// Adventskranz: a wreath with four candles, one lit for each Advent Sunday so far (`set.adventSundays`).
enum AdventWreathShow: SurpriseShow {
    static let stills = [(name: "advent-wreath", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
