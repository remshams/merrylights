import Foundation
import Testing

@testable import MerryCore

@MainActor
struct NightWallpaperLookTests {
    /// The extension shows this look until it has the user's.
    @Test func startsAsTheAppDoes() {
        let preferences = InMemoryPreferences()
        let garland = GarlandStore(preferences: preferences, pictures: FakePictures())
        let look = NightWallpaperLook()
        #expect(look.garland == garland.garland)
        #expect(look.charmSize == garland.size)
        #expect(look.isRetro == garland.isRetro)
        #expect(look.greeting == NightShowStore(preferences: preferences, now: .now).greeting)
        #expect(look.twinkle == TwinkleStore(preferences: preferences).twinkle)
        #expect(look.isSnowCalm == SnowStore(preferences: preferences).isCalm)
    }

    /// The app and the extension are two processes, so nothing may get lost on the way.
    @Test func everyLookSurvivesTheWayToTheExtension() {
        forAll(seed: 32, edges: [NightWallpaperLook(), NightWallpaperLook(greeting: "", garland: Garland())]) {
            random in
            func charms(_ random: inout SeededRandom) -> [Charm] {
                (0..<random.int(0...5)).map { _ in
                    let bytes = (0..<16).map { _ in UInt8(random.int(0...255)) }
                    let id = NSUUID(uuidBytes: bytes) as UUID
                    return random.bool(0.2) ? .custom(id) : .builtIn(random.pick(CharmKind.allCases))
                }
            }
            return NightWallpaperLook(
                greeting: random.pick(["Frohe Weihnachten", "🎄 \"Ho\\ho\"", "", "メリー\nクリスマス"]),
                garland: Garland(
                    top: charms(&random), right: charms(&random), bottom: charms(&random), left: charms(&random),
                    corners: random.bool() ? [.topLeft: .builtIn(.bell)] : [:]),
                charmSize: random.double(GarlandStore.sizes), isRetro: random.bool(),
                twinkle: Twinkle(pattern: random.pick(TwinklePattern.allCases), tempo: random.double(0...1)),
                isSnowCalm: random.bool())
        } holds: { look in
            (try? JSONDecoder().decode(NightWallpaperLook.self, from: JSONEncoder().encode(look))) == look
        }
    }
}
