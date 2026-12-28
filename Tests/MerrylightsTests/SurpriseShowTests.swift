import AppKit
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
                let set = StageSet(
                    size: size, time: time, surprise: surprise, seed: seed, garland: garland, fortune: .snail,
                    newYear: 2027)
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

    /// From the performance to the shadow on the wall. A fortune that gets lost on the way shows the same one every time.
    @Test func everyFortuneCastsItsOwnShadow() throws {
        let runtime = Snapshots.makeRuntime()
        let scene = ScreenScene(sprites: runtime.sprites)
        let size = CGSize(width: 1280, height: 720)
        let start = Date(timeIntervalSinceReferenceDate: 829_000_000)
        /// The upper part of the screen, where nothing but the wall changes with the fortune.
        func wall(_ fortune: Fortune, at time: Double) throws -> Data {
            let decorations = Decorations(
                look: GarlandLook(garland: runtime.garland.garland, size: 46, wind: 0.4), showsGarland: false,
                weather: Weather(amount: 0, wind: 0), squallCount: 0,
                performance: Performance(surprise: .leadPouring, start: start, fortune: fortune))
            let date = start.addingTimeInterval(time)
            let canvas = Canvas { context, _ in
                scene.drawSurprise(decorations, in: context, size: size, date: date)
            }
            let image = try #require(canvas.cgImage(size: size, scale: 0.5))
            let upper = try #require(image.cropping(to: CGRect(x: 0, y: 0, width: image.width, height: 215)))
            return try #require(NSBitmapImageRep(cgImage: upper).representation(using: .png, properties: [:]))
        }
        // While it melts, when it is clear and while it lives.
        for time in [8.2, 9.1, 11.5, 14] {
            let shadows = try Fortune.allCases.map { try wall($0, at: time) }
            #expect(Set(shadows).count == Fortune.allCases.count, "at \(time)")
        }
    }

    private func hasPixels(_ image: CGImage) -> Bool {
        guard let data = image.dataProvider?.data as Data? else { return false }
        return data.contains { $0 != 0 }
    }
}
