import MerryCore
import SwiftUI

/// Penguin sled race: penguins belly-slide along the bottom, and one wipes out.
enum PenguinRaceShow: SurpriseShow {
    static let stills = [(name: "penguin-race", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
