import MerryCore
import SwiftUI

/// Weihnachtsgurke: a pickle sneaks into the garland and hides.
enum ChristmasPickleShow: SurpriseShow {
    static let stills = [(name: "christmas-pickle", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
