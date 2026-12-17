import MerryCore
import SwiftUI

/// Yeti: big footprints walk across, then a shy yeti peeks out and makes a snow angel.
enum YetiShow: SurpriseShow {
    static let stills = [(name: "yeti", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
