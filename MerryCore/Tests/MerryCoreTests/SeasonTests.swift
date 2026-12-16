import Foundation
import Testing

@testable import MerryCore

@MainActor
struct SeasonTests {
    private let start = day(2026, 12, 16)
    private let garland = GarlandStore(preferences: InMemoryPreferences(), pictures: FakePictures())
    private let snow = SnowStore(preferences: InMemoryPreferences())
    private let surprises: SurpriseStore
    private let nightShow: NightShowStore
    private let jukebox = JukeboxStore(
        preferences: InMemoryPreferences(), files: FakeSongFiles(), player: FakePlayer())
    private let season: Season

    init() {
        surprises = SurpriseStore(preferences: InMemoryPreferences(), now: start, seed: 1)
        nightShow = NightShowStore(preferences: InMemoryPreferences(), now: start)
        season = Season(garland: garland, snow: snow, surprises: surprises, nightShow: nightShow, jukebox: jukebox)
    }

    private func tick(
        after seconds: Double, idle: Double = 0, pointerX: CGFloat = 0, reducesMotion: Bool = false
    ) {
        let surroundings = Surroundings(idleSeconds: idle, pointerX: pointerX, reducesMotion: reducesMotion)
        season.tick(now: start.addingTimeInterval(seconds), surroundings, isDisplayInUse: false)
    }

    @Test func theShowBringsItsMusicAndTakesItAway() {
        jukebox.playsInNightShow = true
        tick(after: 600, idle: 600)
        #expect(nightShow.isRunning)
        #expect(jukebox.isPlaying)
        tick(after: 605, idle: 605)
        #expect(nightShow.isRunning)
        tick(after: 610, idle: 0.1)
        #expect(!nightShow.isRunning)
        #expect(!jukebox.isPlaying)
    }

    @Test func musicTheUserStartedOutlivesTheShow() {
        jukebox.start()
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        tick(after: 5, idle: 0)
        #expect(!nightShow.isRunning)
        #expect(jukebox.isPlaying)
    }

    @Test func theShowIsSilentUntilTheUserWantsMusic() {
        tick(after: 600, idle: 600)
        #expect(nightShow.isRunning)
        #expect(!jukebox.isPlaying)
    }

    @Test func surprisesWaitForLightsAndMotion() {
        garland.isOn = false
        tick(after: 60)
        #expect(surprises.performance == nil)
        garland.isOn = true
        tick(after: 5000, reducesMotion: true)
        tick(after: 10000, reducesMotion: true)
        #expect(surprises.performance == nil)
    }

    @Test func aSurpriseComesByItself() {
        tick(after: 44)
        #expect(surprises.performance == nil)
        tick(after: 46)
        #expect(surprises.performance != nil)
    }

    @Test func shakingThePointerStartsABlizzardOnlyWhileItSnows() {
        func shake(from seconds: Double) {
            for step in 0..<16 {
                tick(after: seconds + Double(step) / 15, pointerX: step.isMultiple(of: 2) ? 100 : 400)
            }
        }
        snow.isOn = false
        shake(from: 1)
        #expect(snow.squallCount == 0)
        snow.isOn = true
        shake(from: 10)
        #expect(snow.squallCount >= 1)
    }

    // The Mac corrects its clock now and then, also backward.

    @Test func inputEndsTheShowAfterTheClockSteppedBack() {
        nightShow.start(now: start)
        tick(after: -3600, idle: 0)
        #expect(!nightShow.isRunning)
    }

    @Test func surprisesGoOnAfterTheClockSteppedBack() {
        surprises.play(.cat, now: start)
        tick(after: -3600)
        #expect(surprises.performance == nil)
        // The next one is due within the longest wait of the new time.
        tick(after: -3600)
        tick(after: -90_000)
        tick(after: -90_000 + 1201)
        #expect(surprises.performance != nil)
    }

    @Test func theIdleShowStartsAfterTheClockSteppedBack() {
        tick(after: -90_000)
        tick(after: -90_000 + 600, idle: 600)
        #expect(nightShow.isRunning)
    }

    @Test func aSurpriseThatNeedsLightsBringsThem() {
        garland.isOn = false
        tick(after: 0)
        #expect(season.shownGarland == nil)
        surprises.play(.burnedOutBulb, now: start)
        tick(after: 1)
        #expect(season.shownGarland == GarlandPreset.classic.garland)
        surprises.play(.train, now: start)
        #expect(season.shownGarland == nil)
        garland.isOn = true
        let bareTop = Garland(left: [.builtIn(.bell)])
        garland.garland = bareTop
        #expect(season.shownGarland == bareTop)
        surprises.play(.cat, now: start)
        #expect(season.shownGarland == GarlandPreset.classic.garland)
    }

    @Test func turningTheLightsOffEndsAShowThatNeedsThem() {
        surprises.play(.cat, now: start)
        tick(after: 1)
        garland.isOn = false
        tick(after: 2)
        #expect(surprises.performance == nil)
        #expect(season.shownGarland == nil)
    }
}
