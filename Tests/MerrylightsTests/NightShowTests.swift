import CoreGraphics
import Foundation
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

    /// Where a greeting changes the picture, as a share of the screen.
    private func inkOfGreeting(_ text: String, at place: GreetingPlace, size: CGSize) throws -> CGRect {
        let renderer = try #require(SpriteRenderer.shared)
        func pixels(_ greeting: String) throws -> [UInt8] {
            let scene = NightShowScene(sprites: sprites, greetingPlace: place)
            let village = scene.village(size: size, time: NightShowScene.greeted, greeting: greeting)
            let image = try #require(renderer.image(of: village, size: size, scale: 1))
            return Array(try #require(image.dataProvider?.data as Data?))
        }
        let (plain, greeted) = (try pixels(""), try pixels(text))
        let (width, height) = (Int(size.width), Int(size.height))
        try #require(plain.count == greeted.count && plain.count % height == 0)
        let row = plain.count / height
        var ink = CGRect.null
        for y in 0..<height {
            for x in 0..<width {
                // The glow around the letters is faint and may reach further.
                let index = y * row + x * 4
                let isInk = (0..<3).contains { abs(Int(plain[index + $0]) - Int(greeted[index + $0])) > 100 }
                if isInk { ink = ink.union(CGRect(x: x, y: y, width: 1, height: 1)) }
            }
        }
        #expect(!ink.isNull, "No greeting in the picture")
        return CGRect(
            x: ink.minX / size.width, y: ink.minY / size.height, width: ink.width / size.width,
            height: ink.height / size.height)
    }

    /// The lock screen has its clock in the upper third, and the church and the tree stand left and right.
    @Test(arguments: [CGSize(width: 1470, height: 956), CGSize(width: 1920, height: 1080)])
    func theWallpaperGreetsBelowTheClock(size: CGSize) throws {
        let free = CGRect(x: 0.34, y: 0.33, width: 0.35, height: 0.12)
        for text in [NightShowStore.defaultGreeting, "Ho!", "A very merry Christmas to everyone at home"] {
            let ink = try inkOfGreeting(text, at: .belowClock, size: size)
            #expect(free.contains(ink), "\(text) is at \(ink)")
        }
        // The same measure finds the greeting of the night show where the clock would be.
        #expect(try inkOfGreeting(NightShowStore.defaultGreeting, at: .sky, size: size).minY < 0.3)
    }
}
