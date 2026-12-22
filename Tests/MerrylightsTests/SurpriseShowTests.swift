import CoreGraphics
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

@MainActor
struct SurpriseShowTests {
    /// Nothing else runs the shows frame by frame, so a crash in one, such as an index out of range, would pass the
    /// other tests. A show can play without the garland, for example from the surprises page with the lights off.
    @Test(arguments: Surprise.allCases)
    func everyShowDrawsAtEveryMomentWithoutCrashing(surprise: Surprise) {
        var isSeen = false
        let size = CGSize(width: 1280, height: 720)
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: size, charmSize: 46)
        for (seed, garland) in [(0, layout), (1, layout), (0, nil)] {
            for time in stride(from: 0.0, through: surprise.duration, by: 0.25) {
                let set = StageSet(size: size, time: time, surprise: surprise, seed: seed, garland: garland)
                var batch = SpriteBatch()
                surprise.show.addSky(set, to: &batch)
                _ = surprise.show.effects(set)
                let image = Canvas { context, _ in surprise.show.draw(set, context) }.cgImage(size: size, scale: 0.5)
                #expect(image != nil, "\(surprise) at \(time), seed \(seed)")
                isSeen = isSeen || !batch.sprites.isEmpty || image.map(hasPixels) == true
            }
        }
        #expect(isSeen, "\(surprise) shows nothing.")
        let emblem = Canvas { context, _ in surprise.show.emblem(context) }.cgImage(size: CGSize(width: 64, height: 64))
        #expect(emblem != nil, "\(surprise) emblem")
    }

    private func hasPixels(_ image: CGImage) -> Bool {
        guard let data = image.dataProvider?.data as Data? else { return false }
        return data.contains { $0 != 0 }
    }
}
