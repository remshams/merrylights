import Foundation
import Testing

@testable import MerryCore

@MainActor
struct SeasonTests {
    private let start = day(2026, 12, 16)
    private let occasions = OccasionStore(preferences: InMemoryPreferences(), calendar: utc)
    private let garland: GarlandStore
    private let snow = SnowStore(preferences: InMemoryPreferences())
    private let surprises: SurpriseStore
    private let nightShow: NightShowStore
    private let player = FakePlayer()
    private let jukebox: JukeboxStore
    private let twinkle = TwinkleStore(preferences: InMemoryPreferences())
    private let audio = FakeSystemAudio()
    private let listening: ListeningStore
    private let season: Season

    init() {
        jukebox = JukeboxStore(
            preferences: InMemoryPreferences(), files: FakeSongFiles(), player: player, occasions: occasions, seed: 1,
            now: { day(2026, 12, 16) })
        garland = GarlandStore(
            preferences: InMemoryPreferences(), pictures: FakePictures(), occasions: occasions, now: start,
            calendar: utc)
        surprises = SurpriseStore(preferences: InMemoryPreferences(), occasions: occasions, now: start, seed: 1)
        nightShow = NightShowStore(preferences: InMemoryPreferences(), occasions: occasions, now: start)
        listening = ListeningStore(preferences: InMemoryPreferences(), audio: audio)
        season = Season(
            garland: garland, snow: snow, surprises: surprises, nightShow: nightShow, jukebox: jukebox,
            twinkle: twinkle, listening: listening)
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

    /// Turns the switch on and lets the first tone prove the permission.
    private func startListening() {
        listening.isOn = true
        tick(after: 0)
        audio.play([0], at: 0)
    }

    @Test func nothingListensUntilTheUserAsksForIt() {
        tick(after: 0)
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        #expect(audio.starts == 0)
    }

    @Test func otherAppsAreHeardOnlyWhileLightsSingAlongWithThem() {
        startListening()
        tick(after: 1)
        #expect(audio.isListening)
        garland.isOn = false
        tick(after: 2)
        #expect(!audio.isListening)
        nightShow.start(now: start)
        tick(after: 3, idle: 3)
        #expect(audio.isListening)
        nightShow.stop()
        garland.isOn = true
        twinkle.twinkle.pattern = .chase
        tick(after: 4)
        #expect(!audio.isListening)
        twinkle.twinkle.pattern = .singAlong
        tick(after: 5)
        #expect(audio.isListening)
        garland.isOn = false
        tick(after: 5.5)
        #expect(!audio.isListening)
        surprises.play(.cat, now: start.addingTimeInterval(6))
        tick(after: 6)
        #expect(audio.isListening)
        jukebox.start()
        tick(after: 7)
        #expect(!audio.isListening)
    }

    @Test func theAppAsksDuringACarolButThenLeavesTheMusicBoxAlone() {
        jukebox.start()
        listening.isOn = true
        tick(after: 0)
        #expect(audio.isListening)
        tick(after: 1)
        #expect(!audio.isListening)
    }

    @Test func theMusicBoxGoesBeforeOtherApps() {
        #expect(season.soundingNotes(at: 0) == nil)
        startListening()
        #expect(season.soundingNotes(at: 0)?.isEmpty == true)
        audio.play([3], at: Season.settling)
        #expect(season.soundingNotes(at: Season.settling)?.map(\.pitch) == [3])
        jukebox.play(.carol(.joyToTheWorld))
        player.begin()
        #expect(season.soundingNotes(at: 2)?.isEmpty == true)
        player.position = 2 * Season.settling
        let expected = jukebox.soundingNotes?.filter { $0.age <= Season.settling }.map(\.pitch)
        #expect(expected?.isEmpty == false)
        #expect(season.soundingNotes(at: 2 + 2 * Season.settling)?.map(\.pitch) == expected)
    }

    @Test func theLightsRestBeforeTheyTwinkleAgain() {
        jukebox.play(.carol(.joyToTheWorld))
        player.begin()
        #expect(season.soundingNotes(at: 5) != nil)
        jukebox.pause()
        #expect(season.soundingNotes(at: 10)?.isEmpty == true)
        #expect(season.soundingNotes(at: 10 + Season.settling - 0.1)?.isEmpty == true)
        #expect(season.soundingNotes(at: 10 + Season.settling) == nil)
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
        jukebox.play(.carol(.silentNight))
        jukebox.play(.carol(.joyToTheWorld))
        jukebox.seek(to: 20)
        jukebox.pause()
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        #expect(jukebox.isPlaying)
        #expect(jukebox.current == .carol(.joyToTheWorld))
        // The show outlasts the song.
        player.finish()
        player.begin()
        tick(after: 5, idle: 0)
        #expect(!nightShow.isRunning)
        #expect(player.position == nil)
        let expected = JukeboxStore.Bookmark(
            song: .carol(.joyToTheWorld), seconds: 20, played: [.carol(.silentNight), .carol(.joyToTheWorld)])
        #expect(jukebox.bookmark == expected)
        #expect(jukebox.nowPlaying?.isSounding == false)
    }

    /// The show must not go on with a paused song that rests, but the user gets it back.
    @Test(arguments: [false, true])
    func theNightShowLeavesRestingSongsAlone(isAnySongLeft: Bool) {
        occasions.choice = .newYear
        jukebox.playsInNightShow = true
        if !isAnySongLeft { for song in jukebox.songs(of: .newYear) { jukebox.setEnabled(song, false) } }
        jukebox.play(.carol(.silentNight))
        jukebox.seek(to: 20)
        jukebox.pause()
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        #expect(jukebox.current == (isAnySongLeft ? .carol(.auldLangSyne) : nil))
        #expect(jukebox.isPlaying == isAnySongLeft)
        tick(after: 5, idle: 0)
        #expect(!jukebox.isPlaying)
        #expect(jukebox.bookmark?.song == .carol(.silentNight))
        #expect(jukebox.bookmark?.seconds == 20)
    }

    @Test func theNightShowGoesOnWithAChristmasSongThatTheUserKeeps() {
        occasions.choice = .newYear
        jukebox.playsInNightShow = true
        jukebox.keepsChristmas = true
        jukebox.play(.carol(.silentNight))
        jukebox.pause()
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        #expect(jukebox.isPlaying)
        #expect(jukebox.current == .carol(.silentNight))
    }

    @Test func mediaKeysPassOverRestingSongs() {
        occasions.choice = .newYear
        season.obey(.play, now: start)
        #expect(jukebox.current == .carol(.auldLangSyne))
        season.obey(.previous, now: start)
        #expect(jukebox.current == jukebox.songs(of: .newYear).last)
        season.obey(.next, now: start)
        #expect(jukebox.current == .carol(.auldLangSyne))
    }

    @Test(arguments: [false, true])
    func musicPausedDuringTheShowStaysSilent(startedByUser: Bool) {
        jukebox.playsInNightShow = true
        if startedByUser { jukebox.start() }
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        season.obey(.pause, now: start.addingTimeInterval(1))
        tick(after: 2, idle: 2)
        #expect(nightShow.isRunning)
        #expect(!jukebox.isPlaying)
    }

    @Test(arguments: [false, true], [MediaCommand.play, .toggle, .next, .previous])
    func theMediaKeyThatEndsTheShowDoesNotBringItsMusicBack(hadPausedSong: Bool, command: MediaCommand) {
        func press(after seconds: Double) { season.obey(command, now: start.addingTimeInterval(seconds)) }
        jukebox.playsInNightShow = true
        if hadPausedSong {
            jukebox.start()
            jukebox.pause()
        }
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        tick(after: 5, idle: 0)
        press(after: 5)
        #expect(!jukebox.isPlaying)
        press(after: 5 + Season.mediaKeyDelay)
        // Without a paused song, there is none to go back from.
        #expect(jukebox.isPlaying == (hadPausedSong || command != .previous))
    }

    @Test func mediaKeysWorkAfterTheClockWasSetBack() {
        jukebox.playsInNightShow = true
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        tick(after: 5, idle: 0)
        season.obey(.play, now: start.addingTimeInterval(-600))
        #expect(jukebox.isPlaying)
    }

    @Test func theMusicBoxObeysMediaCommands() {
        season.obey(.play, now: start)
        #expect(jukebox.current == .carol(.jingleBells))
        season.obey(.play, now: start)
        #expect(player.played.count == 1)
        season.obey(.toggle, now: start)
        #expect(!jukebox.isPlaying)
        season.obey(.seek(12), now: start)
        #expect(jukebox.nowPlaying?.elapsed == 12)
        season.obey(.toggle, now: start)
        #expect(jukebox.isPlaying)
        season.obey(.next, now: start)
        #expect(jukebox.current == .carol(.silentNight))
        season.obey(.previous, now: start)
        #expect(jukebox.current == .carol(.jingleBells))
        season.obey(.pause, now: start)
        season.obey(.pause, now: start)
        #expect(!jukebox.isPlaying)
    }

    /// The user can skip a song right after the show when they already started the music again.
    @Test func playingMusicObeysRightAfterTheShow() {
        jukebox.playsInNightShow = true
        nightShow.start(now: start)
        tick(after: 1, idle: 1)
        tick(after: 5, idle: 0)
        jukebox.play(.carol(.jingleBells))
        season.obey(.next, now: start.addingTimeInterval(5))
        #expect(jukebox.current == .carol(.silentNight))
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
        #expect(!season.borrowsGarland)
        surprises.play(.cat, now: start)
        #expect(season.borrowsGarland)
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
    }

    /// The bulb needs a string of lights, and these are off.
    @Test func aSurpriseBringsTheStringOfTheOccasion() {
        garland.isOn = false
        occasions.choice = .newYear
        surprises.play(.burnedOutBulb, now: start)
        #expect(season.shownGarland(at: 0) == GarlandPreset.standard(for: .newYear).garland)
        occasions.choice = .christmas
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
    }

    @Test func aTickAfterMidnightHangsTheGarlandOfTheNextOccasion() {
        let newYear = day(2026, 12, 27, hour: 0).timeIntervalSince(start)
        let christmas = day(2027, 1, 2, hour: 0).timeIntervalSince(start)
        tick(after: newYear - 1)
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
        tick(after: newYear)
        #expect(season.shownGarland(at: 0) == GarlandPreset.standard(for: .newYear).garland)
        tick(after: christmas - 1)
        #expect(season.shownGarland(at: 0) == GarlandPreset.standard(for: .newYear).garland)
        // The night show runs over midnight.
        nightShow.start(now: start.addingTimeInterval(christmas - 1))
        tick(after: christmas, idle: 100)
        #expect(season.shownGarland(at: 0) == GarlandPreset.classic.garland)
    }

    @Test func theGarlandOfAnotherOccasionHangsDarkThenLightsUpThenFlashes() throws {
        #expect(season.takeover(at: 0) == nil)
        occasions.choice = .newYear
        let lit = 10 + Season.takeoverDark
        #expect(season.takeover(at: 10) == LightSignal(0))
        #expect(season.takeover(at: lit - 0.01) == LightSignal(0))
        let halfway = try #require(season.takeover(at: lit + Season.takeoverFade / 2)).brightness
        #expect(abs(halfway - 0.5) < 1e-9)
        #expect(season.takeover(at: lit + Season.takeoverFade + 0.01) == LightSignal(1))
        #expect(season.takeover(at: lit + Season.takeoverLit - 0.01) == LightSignal(1))
        #expect(season.takeover(at: lit + Season.takeoverLit + 0.01) == nil)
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

    @Test func theFadeShortcutFadesTheGarlandAndStopsASurprise() {
        surprises.play(.train, now: start)
        season.pressFadeShortcut(at: 5, now: start.addingTimeInterval(3))
        #expect(garland.isFaded(at: 5))
        #expect(surprises.performance?.stoppedAt == start.addingTimeInterval(3))
    }

    // MARK: Midnight

    /// Seconds from the start of the tests to New Year's midnight.
    private var midnight: Double { day(2027, 1, 1, hour: 0).timeIntervalSince(start) }
    private var hasFireworks: Bool { surprises.performance?.surprise == .fireworks }

    @Test func midnightLightsTheFireworks() {
        // Whatever the deck would deal first could be the fireworks.
        surprises.play(.train, now: start.addingTimeInterval(midnight - 1))
        tick(after: midnight - 0.1, idle: 500)
        #expect(!hasFireworks)
        tick(after: midnight, idle: 500)
        #expect(hasFireworks)
        #expect(surprises.performance?.start == start.addingTimeInterval(midnight))
    }

    /// A tick comes only now and then while nobody uses the Mac.
    @Test func midnightWaitsForALateTick() {
        #expect(SurpriseStore.midnightPatience > 2 * Season.awayBeat)
    }

    /// Whatever held the fireworks back may end a moment later, but then midnight is over.
    @Test func midnightIsQuietWithReducedMotion() {
        tick(after: midnight, reducesMotion: true)
        tick(after: midnight + 1)
        #expect(!hasFireworks)
    }

    @Test func midnightIsQuietWhileTheLightsAreOff() {
        garland.isOn = false
        tick(after: midnight)
        garland.isOn = true
        tick(after: midnight + 1)
        #expect(!hasFireworks)
    }

    /// The show has rockets of its own.
    @Test func midnightStartsNothingBehindTheNightShow() {
        // The first surprise is long due, and the deck could deal the fireworks.
        surprises.play(.cat, now: start.addingTimeInterval(midnight - 60))
        nightShow.start(now: start.addingTimeInterval(midnight - 60))
        tick(after: midnight, idle: 100)
        #expect(nightShow.isRunning)
        nightShow.stop()
        tick(after: midnight + 1, idle: 101)
        #expect(!hasFireworks)
    }
}
