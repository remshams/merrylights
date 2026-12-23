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
        return try #require(scene.sprites(size: size, time: 60, village: .christmas, greeting: "", look: look).last)
            .sprites.count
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
            let batches = scene.sprites(size: size, time: time, village: .christmas, greeting: text, look: look)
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

    /// The still picture and the lights change, and Santa stays at home.
    @Test func aRunningShowChangesItsVillage() throws {
        let scene = NightShowScene(sprites: sprites)
        let size = CGSize(width: 320, height: 180)
        let look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0)
        /// The sleigh is in front of the moon at this time.
        func show(_ village: Village) -> (backdrop: SpriteSheet?, sleigh: Int, lights: Int) {
            let batches = scene.sprites(size: size, time: 24.5, village: village, greeting: "", look: look)
            return (batches[0].sheet, batches[2].sprites.count, batches[3].sprites.count)
        }
        let christmas = show(.christmas)
        let newYear = show(.newYear(year: 2027))
        #expect(christmas.sleigh == 1)
        #expect(newYear.sleigh == 0)
        #expect(try #require(christmas.backdrop) !== #require(newYear.backdrop))
        #expect(christmas.lights != newYear.lights)
        // The next year is another picture, and the same one is drawn only once.
        let next = show(.newYear(year: 2028))
        #expect(try #require(next.backdrop) !== #require(newYear.backdrop))
        #expect(show(.newYear(year: 2028)).backdrop === next.backdrop)
    }

    /// The page and the panel keep their picture on the screen when the occasion changes.
    @Test func aPictureChangesItsVillage() throws {
        let player = VillagePicture.Player(village: .christmas)
        let size = CGSize(width: 320, height: 150)
        let christmas = try #require(player.frame(size: size, at: .now)[0].sheet)
        player.village = .newYear(year: 2027)
        #expect(try #require(player.frame(size: size, at: .now)[0].sheet) !== christmas)
    }

    /// Every digit has bulbs that light up, so the year works in any year.
    @Test(arguments: 0...9) func everyDigitHasLights(digit: Int) {
        var batch = SpriteBatch()
        NewYearSquare.addLights(year: digit, to: &batch, foot: .zero, unit: 1, time: 0)
        #expect(batch.sprites.count > 8)
    }
}
