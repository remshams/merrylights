import CoreGraphics
import Foundation
import Testing

@testable import MerryCore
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
        return try #require(
            scene.sprites(size: size, time: 60, village: .christmas, rockets: [], greeting: "", look: look).last
        )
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
            let batches = scene.sprites(
                size: size, time: time, village: .christmas, rockets: [], greeting: text, look: look)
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
            let batches = scene.sprites(size: size, time: 24.5, village: village, rockets: [], greeting: "", look: look)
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

    /// Counts all rockets together (ADR 0005), for a minute around each change of the pace and for the whole big show.
    /// The numbers are seconds from midnight.
    @Test(arguments: RocketTimetable.phases.dropFirst().map(\.start) + Array(stride(from: 60, to: 600, by: 60)))
    func theRocketsFlashAtMostTwiceASecond(second: Int) throws {
        // A little overlap with the minute before.
        let start = Double(second) - 5
        let size = CGSize(width: 1600, height: 900)
        let flashes = try #require(
            SkyFlashes(duration: 66, size: size) { time in
                NightShowScene.fireworks(RocketTimetable.rockets(at: start + time, life: Fireworks.life), size: size)
            })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }

    /// On New Year's Eve and the night after it, also when a small show opens the night show.
    @Test(arguments: [nil, -7000.3, 4000.8]) func theTimetableKeepsTheBurstsApart(opening: Double?) {
        let hours = 9.0 * 3600
        let launches = RocketTimetable.rockets(at: hours / 3, life: hours, opening: opening).map { -$0.age }
        #expect(launches.count > 3000)
        #expect(SkyFlashes.mostBursts(of: launches) <= 2)
    }

    /// Sparks that sink need no more frames than the snow.
    @Test func onlyARocketThatRisesOrBurstsIsFast() {
        func rate(_ ages: Double...) -> FrameRate {
            NightShowScene.frameRate(for: ages.map { NightRocket(age: $0, x: 0.5, number: 0, scale: 1) })
        }
        #expect(rate() == .smooth)
        #expect(rate(0) == .lively)
        #expect(rate(Fireworks.sinking - 0.01) == .lively)
        #expect(rate(Fireworks.sinking) == .smooth)
        #expect(rate(Fireworks.sinking + 1, Fireworks.rise) == .lively)
    }

    /// A rocket starts behind the hills, so the land is drawn again in front of it.
    @Test func rocketsAreBetweenTheSkyAndTheLand() throws {
        let scene = NightShowScene(sprites: sprites)
        let size = CGSize(width: 320, height: 180)
        let look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, wind: 0)
        func show(_ rockets: [NightRocket]) -> [SpriteBatch] {
            scene.sprites(
                size: size, time: 60, village: .christmas, rockets: rockets, greeting: "", look: look)
        }
        // One has just been launched, and the other bursts.
        let rockets = [(0.25, 0), (3.5, 1)].map { NightRocket(age: $0, x: 0.5, number: $1, scale: 1) }
        let (without, with) = (show([]), show(rockets))
        #expect(with.count == without.count + 2)
        #expect(with[0].sheet === without[0].sheet)
        #expect(with[1].sprites.count > 100)
        let land = try #require(with[2].sheet)
        #expect(land !== with[0].sheet)
        #expect(show(rockets)[2].sheet === land)
        // The rockets change the sky, and the village looks the same as without them.
        let renderer = try #require(SpriteRenderer.shared)
        func rows(_ batches: [SpriteBatch]) throws -> [Data] {
            let image = try #require(renderer.image(of: batches, size: size, scale: 1))
            let data = try #require(image.dataProvider?.data as Data?)
            return (0..<image.height).map {
                data.subdata(in: $0 * image.bytesPerRow..<$0 * image.bytesPerRow + image.width * 4)
            }
        }
        let dark = try rows([without[0]])
        /// Whether two pictures show the same between two rows.
        func isSame(_ picture: [Data], in part: Range<Int>) -> Bool {
            zip(dark[part], picture[part]).allSatisfy { zip($0, $1).allSatisfy { abs(Int($0) - Int($1)) <= 2 } }
        }
        let (sky, village) = (0..<60, 130..<180)
        let lit = try rows(Array(with[0...2]))
        #expect(!isSame(lit, in: sky))
        #expect(isSame(lit, in: village))
        let withoutLand = try rows(Array(with[0...1]))
        #expect(!isSame(withoutLand, in: village))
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
