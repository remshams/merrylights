import Foundation
import Testing

@testable import MerryCore

@MainActor
struct PreferenceTests {
    private struct Old: Codable { var name = "old" }
    private struct New: Codable, Equatable {
        var name = "default"
        var size = 3
    }

    private let preferences = InMemoryPreferences()

    @Test func aNewFieldKeepsWhatWasSaved() {
        preferences.save(Old(name: "mine"), for: "key")
        #expect(preferences.load("key", fallback: New()) == New(name: "mine", size: 3))
    }

    @Test func damagedDataGivesTheFallback() {
        preferences.set(Data("nonsense".utf8), for: "key")
        #expect(preferences.load("key", fallback: New()) == New())
        preferences.set(Data(#"{"size": "big"}"#.utf8), for: "key")
        #expect(preferences.load("key", fallback: New()) == New())
    }

    @Test func singleValuesSurviveToo() {
        preferences.save(SurprisePace.rarely, for: "pace")
        #expect(preferences.load("pace", fallback: SurprisePace.sometimes) == .rarely)
    }
}
