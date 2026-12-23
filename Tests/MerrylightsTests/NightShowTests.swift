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

    /// The images of the greeting reveal themselves from left to right while the pen writes.
    @Test(arguments: ["Merry Christmas!", ""])
    func theNextGreetingWritesItselfWhenTheOccasionChanges(christmas: String) {
        let scene = NightShowScene(sprites: sprites)
        let size = CGSize(width: 1600, height: 900)
        let look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0)
        /// The sprites of the greeting: two images, and the glow and sparkle of the pen while it writes.
        func greeting(_ text: String, at time: Double) -> Int {
            let batches = scene.sprites(size: size, time: time, greeting: text, look: look)
            return batches[batches.count - 2].sprites.count
        }
        // The user may have emptied the Christmas greeting.
        let first = christmas.isEmpty ? 0 : 2
        #expect(greeting(christmas, at: 2) == 2 * first)
        #expect(greeting(christmas, at: 60) == first)
        #expect(greeting("Happy New Year!", at: 61) == 2)
        #expect(greeting("Happy New Year!", at: 63) == 4)
        #expect(greeting("Happy New Year!", at: 70) == 2)
    }
}
