import Foundation
import Testing

@testable import MerryCore

@MainActor
struct DarkModeTests {
    private let preferences = InMemoryPreferences()
    private let garland: GarlandStore
    private let snow: SnowStore
    private let darkMode: DarkModeStore

    init() {
        garland = GarlandStore(
            preferences: preferences, pictures: FakePictures(), occasions: OccasionStore(preferences: preferences),
            now: .distantPast)
        snow = SnowStore(preferences: preferences)
        darkMode = DarkModeStore(preferences: preferences, garland: garland, snow: snow)
    }

    @Test func nothingFollowsDarkModeAtFirst() {
        darkMode.noticeAppearance(isDark: false)
        #expect(!darkMode.isFollowed)
        #expect(garland.isOn)
        #expect(snow.isOn)
    }

    @Test(arguments: [[], [.lights], [.snow], [.lights, .snow]] as [Set<DarkModeEffect>])
    func darkModeSwitchesOnlyTheChosenEffects(_ chosen: Set<DarkModeEffect>) {
        darkMode.isFollowed = true
        for effect in DarkModeEffect.allCases { darkMode[switches: effect] = chosen.contains(effect) }
        darkMode.noticeAppearance(isDark: false)
        #expect(garland.isOn != chosen.contains(.lights))
        #expect(snow.isOn != chosen.contains(.snow))
        garland.isOn = false
        snow.isOn = false
        darkMode.noticeAppearance(isDark: true)
        #expect(garland.isOn == chosen.contains(.lights))
        #expect(snow.isOn == chosen.contains(.snow))
    }

    @Test func aSwitchByHandHoldsUntilTheModeChanges() {
        darkMode.isFollowed = true
        darkMode.noticeAppearance(isDark: false)
        #expect(!garland.isOn)
        garland.isOn = true
        darkMode.noticeAppearance(isDark: false)
        #expect(garland.isOn)
        garland.isOn = false
        darkMode.noticeAppearance(isDark: true)
        #expect(garland.isOn)
    }

    @Test func followingAppliesTheModeOnce() {
        darkMode.noticeAppearance(isDark: false)
        darkMode.isFollowed = true
        #expect(!garland.isOn)
        garland.isOn = true
        darkMode.isFollowed = true
        #expect(garland.isOn)
    }

    @Test func choosingAnEffectAppliesTheModeToThatEffectOnly() {
        darkMode.noticeAppearance(isDark: false)
        darkMode.isFollowed = true
        garland.isOn = true
        darkMode[switches: .snow] = true
        #expect(!snow.isOn)
        #expect(garland.isOn)
    }

    @Test func choosingAnEffectWaitsWhileDarkModeIsNotFollowed() {
        darkMode.noticeAppearance(isDark: false)
        darkMode[switches: .snow] = true
        #expect(snow.isOn)
        darkMode.isFollowed = true
        #expect(!snow.isOn)
    }

    @Test func anEffectKeepsItsStateWhenItStopsFollowing() {
        darkMode.isFollowed = true
        darkMode[switches: .snow] = true
        darkMode.noticeAppearance(isDark: false)
        darkMode[switches: .snow] = false
        darkMode.isFollowed = false
        #expect(!snow.isOn)
        #expect(!garland.isOn)
        darkMode.noticeAppearance(isDark: true)
        #expect(!snow.isOn)
        #expect(!garland.isOn)
    }

    @Test func followingWaitsForTheFirstAppearance() {
        garland.isOn = false
        darkMode.isFollowed = true
        darkMode[switches: .snow] = true
        #expect(!garland.isOn)
        #expect(snow.isOn)
    }

    @Test func remembersTheChoice() {
        #expect(darkMode[switches: .lights])
        #expect(!darkMode[switches: .snow])
        darkMode.isFollowed = true
        darkMode[switches: .lights] = false
        darkMode[switches: .snow] = true
        let next = DarkModeStore(preferences: preferences, garland: garland, snow: snow)
        #expect(next.isFollowed)
        #expect(!next[switches: .lights])
        #expect(next[switches: .snow])
    }
}
