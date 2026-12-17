import CoreGraphics
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

@MainActor
struct SurpriseShowTests {
    /// Nothing else draws the shows, so a crash in one, such as an index out of range, would pass the other tests.
    @Test(arguments: Surprise.allCases)
    func everyShowDrawsAtEveryMomentWithoutCrashing(surprise: Surprise) {
        let size = CGSize(width: 1280, height: 720)
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: size, charmSize: 46)
        for seed in [0, 1] {
            for time in stride(from: 0.0, through: surprise.duration, by: 0.25) {
                let set = StageSet(size: size, time: time, surprise: surprise, seed: seed, garland: layout)
                let image = Canvas { context, _ in surprise.show.draw(set, context) }.cgImage(size: size, scale: 0.5)
                #expect(image != nil, "\(surprise) at \(time), seed \(seed)")
            }
        }
        let emblem = Canvas { context, _ in surprise.show.emblem(context) }.cgImage(size: CGSize(width: 64, height: 64))
        #expect(emblem != nil, "\(surprise) emblem")
    }
}
