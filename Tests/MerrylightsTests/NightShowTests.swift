import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

struct NightShowTests {
    private let sprites = Snapshots.makeRuntime().sprites

    /// The front of the show: its snow and the garland, which is the same in both shows.
    private func spritesInFront(isSnowCalm: Bool) throws -> Int {
        let scene = NightShowScene(sprites: sprites)
        let size = CGSize(width: 1600, height: 900)
        let look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0)
        for step in 0...600 {
            scene.advance(size: size, to: Double(step) / 10, look: look, isSnowCalm: isSnowCalm)
        }
        return try #require(scene.sprites(size: size, time: 60, greeting: "", look: look).last).sprites.count
    }

    @Test func calmSnowStaysCalmInTheShow() throws {
        #expect(try spritesInFront(isSnowCalm: true) < spritesInFront(isSnowCalm: false) - 100)
    }
}
