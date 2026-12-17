import MerryCore
import SwiftUI

/// Present drone: a delivery drone wobbles in with a parcel and bumps into the garland.
enum DroneShow: SurpriseShow {
    static let stills = [(name: "drone", time: 6.0)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
}
