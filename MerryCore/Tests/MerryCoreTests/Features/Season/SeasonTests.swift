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
        preferences: InMemoryPreferences(), files: FakeSongFiles(), player: FakePlayer(), seed: 1)
    private let season: Season

    init() {
        surprises = SurpriseStore(preferences: InMemoryPreferences(), now: start, seed: 1)
        nightShow = NightShowStore(preferences: InMemoryPreferences(), now: start)
        season = Season(garland: garland, snow: snow, surprises: surprises, nightShow: nightShow, jukebox: jukebox)
    }

    @discardableResult
    private func tick(
        after seconds: Double, idle: Double = 0, pointerX: CGFloat = 0, isPointerAtGround: Bool = false,
        reducesMotion: Bool = false
    ) -> Double {
        let surroundings = Surroundings(
            idleSeconds: idle, pointerX: pointerX, isPointerAtGround: isPointerAtGround,
            reducesMotion: reducesMotion)
        return season.tick(now: start.addingTimeInterval(seconds), surroundings)
    }

    @discardableResult
    private func checkNightShow(after seconds: Double, idle: Double, isDisplayInUse: Bool = false) -> Double? {
        nightShow.startWhenIdle(
            now: start.addingTimeInterval(seconds), idleSeconds: idle, isDisplayInUse: isDisplayInUse)
    }

    @Test func theShowBringsItsMusicAndTakesItAway() {
        jukebox.playsInNightShow = true
        checkNightShow(after: 600, idle: 600)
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

    @Test func aSongPausedBeforeTheShowWaitsAgainAfterIt() {
        jukebox.playsInNightShow = true
        jukebox.play(.carol(.joyToTheWorld))
        jukebox.pause()
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        #expect(jukebox.isPlaying)
        tick(after: 5, idle: 0)
        #expect(!nightShow.isRunning)
        #expect(!jukebox.isPlaying)
        #expect(jukebox.current == .carol(.joyToTheWorld))
        #expect(!season.letsMediaKeyPlay(now: start.addingTimeInterval(5)))
    }

    @Test func musicPausedDuringTheShowStaysSilent() {
        jukebox.playsInNightShow = true
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        jukebox.pause()
        tick(after: 2, idle: 2)
        #expect(nightShow.isRunning)
        #expect(!jukebox.isPlaying)
    }

    @Test func theMediaKeyThatEndsTheShowDoesNotBringItsMusicBack() {
        func letsMediaKey(after seconds: Double) -> Bool {
            season.letsMediaKeyPlay(now: start.addingTimeInterval(seconds))
        }
        #expect(letsMediaKey(after: 0))
        jukebox.playsInNightShow = true
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        #expect(letsMediaKey(after: 1))
        tick(after: 5, idle: 0)
        #expect(!letsMediaKey(after: 5))
        #expect(letsMediaKey(after: 5 + Season.mediaKeyDelay))
        // Music that the user started right after the show obeys at once.
        jukebox.start()
        #expect(letsMediaKey(after: 5))
    }

    @Test func theShowIsSilentUntilTheUserWantsMusic() {
        checkNightShow(after: 600, idle: 600)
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
        snow.isOn = false
        shake(from: 1)
        #expect(snow.squallCount == 0)
        snow.isOn = true
        shake(from: 10)
        #expect(snow.squallCount >= 1)
    }

    /// Down there, the user sweeps the snow. Without snow on the ground, there is nothing to sweep.
    @Test func shakingThePointerAtTheGroundSweepsInstead() {
        shake(from: 1, isPointerAtGround: true)
        #expect(snow.squallCount == 0)
        snow.settles = false
        shake(from: 10, isPointerAtGround: true)
        #expect(snow.squallCount >= 1)
    }

    private func shake(from seconds: Double, isPointerAtGround: Bool = false) {
        for step in 0..<16 {
            tick(
                after: seconds + Double(step) / 15, pointerX: step.isMultiple(of: 2) ? 100 : 400,
                isPointerAtGround: isPointerAtGround)
        }
    }

    // MARK: Input

    @Test func inputEndsTheShowHoweverLateTheCheckComes() {
        tick(after: 599, idle: 599)
        checkNightShow(after: 600, idle: 600)
        tick(after: 700, idle: 700)
        tick(after: 701, idle: 700)
        #expect(nightShow.isRunning)
        // The user touched the Mac 40 seconds ago.
        tick(after: 750, idle: 40)
        #expect(!nightShow.isRunning)
    }

    @Test func theClickThatStartsTheShowDoesNotEndIt() {
        tick(after: 100, idle: 100)
        nightShow.start(now: start.addingTimeInterval(101))
        tick(after: 101.1, idle: 0.1)
        tick(after: 103, idle: 2)
        #expect(nightShow.isRunning)
    }

    @Test func checksOftenOnlyWhileSomethingHappens() {
        #expect(tick(after: 0, idle: 0.9) == Season.beat)
        #expect(tick(after: 1, idle: 1) == Season.restingBeat)
        #expect(tick(after: 2, idle: 119.9) == Season.restingBeat)
        #expect(tick(after: 3, idle: 120) == Season.awayBeat)
        surprises.play(.cat, now: start.addingTimeInterval(4))
        #expect(tick(after: 4, idle: 121) == Season.beat)
        #expect(Season.beat < Season.restingBeat && Season.restingBeat < Season.awayBeat)
    }

    @Test func theEndOfTheShowIsNoticedQuickly() {
        checkNightShow(after: 600, idle: 600)
        #expect(tick(after: 600, idle: 600) == Season.restingBeat)
    }

    @Test func aSurpriseBehindTheShowNeedsNoFastChecks() {
        surprises.play(.cat, now: start)
        nightShow.start(now: start)
        #expect(tick(after: 5000, idle: 5000) == Season.restingBeat)
    }

    // The Mac corrects its clock now and then, also backward.

    @Test func inputEndsTheShowAfterTheClockSteppedBack() {
        tick(after: 0, idle: 20)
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
        #expect(checkNightShow(after: -90_000, idle: 700) == 600)
        checkNightShow(after: -90_000 + 600, idle: 600)
        #expect(nightShow.isRunning)
    }

    @Test func aSurpriseThatNeedsLightsBringsThem() {
        garland.isOn = false
        tick(after: 0)
        #expect(season.shownGarland(at: 0) == nil)
        surprises.play(.burnedOutBulb, now: start)
        tick(after: 1)
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
        surprises.play(.train, now: start)
        #expect(season.shownGarland(at: 0) == nil)
        garland.isOn = true
        let bareTop = Garland(left: [.builtIn(.bell)])
        garland.garland = bareTop
        #expect(season.shownGarland(at: 0) == bareTop)
        surprises.play(.cat, now: start)
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
    }

    @Test func theFadePreviewShowsTheGarlandWhileTheLightsAreOff() {
        garland.apply(.bakery)
        garland.isOn = false
        garland.setFadedOpacity(0.5, at: 10)
        #expect(season.shownGarland(at: 10) == GarlandPreset.bakery.garland)
        #expect(season.shownGarland(at: 10 + GarlandStore.fadePreview) == nil)
        #expect(!garland.isOn)
    }

    /// `Season` brings the lights only for surprises that say they need them, so the pickle, the drone and the nutcracker must
    /// say so.
    @Test func theChristmasPickleTheDroneAndTheNutcrackerNeedTheLightsAndTheSleighDoesNot() {
        #expect(Surprise.christmasPickle.needsGarland)
        #expect(Surprise.drone.needsGarland)
        #expect(Surprise.nutcracker.needsGarland)
        #expect(!Surprise.sleigh.needsGarland)
        garland.isOn = false
        tick(after: 0)
        surprises.play(.christmasPickle, now: start)
        tick(after: 1)
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
    }

    @Test func turningTheLightsOffEndsAShowThatNeedsThem() {
        surprises.play(.cat, now: start)
        tick(after: 1)
        garland.isOn = false
        tick(after: 2)
        #expect(surprises.performance == nil)
        #expect(season.shownGarland(at: 0) == nil)
    }
}
