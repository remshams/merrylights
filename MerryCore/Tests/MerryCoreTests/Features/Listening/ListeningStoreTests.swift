import Foundation
import Testing

@testable import MerryCore

extension ListeningStore {
    /// An update, by default at a moment that doesn't matter.
    fileprivate func update(isNeeded: Bool = true, at seconds: Double = 0) {
        update(isNeeded: isNeeded, now: day(2026, 12, 16).addingTimeInterval(seconds))
    }
}

@MainActor
struct ListeningStoreTests {
    private let preferences = InMemoryPreferences()
    private let audio = FakeSystemAudio()

    private func makeStore() -> ListeningStore { ListeningStore(preferences: preferences, audio: audio) }

    /// A store that the user turned on and that heard a tone.
    private func makeListeningStore() -> ListeningStore {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: true)
        audio.play([0], at: 0)
        return store
    }

    @Test func macOSIsNotAskedBeforeTheUserTurnsItOn() {
        let store = makeStore()
        #expect(!store.isOn)
        store.update(isNeeded: true)
        #expect(audio.starts == 0)
        store.isOn = true
        store.update(isNeeded: true)
        #expect(audio.starts == 1)
        store.update(isNeeded: true)
        #expect(audio.starts == 1)
    }

    /// Otherwise the question would come later, when the user turns on the lights.
    @Test func macOSIsAskedAtOnceEvenWhenNothingNeedsTheTones() {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: false)
        #expect(audio.isListening)
        audio.play([0], at: 0)
        store.update(isNeeded: false)
        #expect(!audio.isListening)
        store.update(isNeeded: true)
        #expect(audio.isListening)
    }

    @Test func theSwitchIsRememberedOnceSomethingWasHeard() {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: true)
        #expect(!makeStore().isOn)
        audio.play([0], at: 0)
        #expect(makeStore().isOn)
        store.isOn = false
        #expect(!makeStore().isOn)
    }

    @Test func aLateToneDoesNotTurnItOnAgain() {
        let store = makeListeningStore()
        store.isOn = false
        audio.play([5], at: 1)
        #expect(!makeStore().isOn)
    }

    /// macOS would ask again, and that must not happen at launch.
    @Test func theSwitchIsOffAfterMacOSForgotThePermission() {
        _ = makeListeningStore()
        audio.stop()
        audio.permissionHolder = "an update"
        let store = makeStore()
        #expect(!store.isOn)
        store.update(isNeeded: true)
        #expect(!audio.isListening)
    }

    @Test func anAppWithoutAKnownPermissionStartsSwitchedOff() {
        audio.permissionHolder = ""
        #expect(!makeStore().isOn)
    }

    @Test func turningItOffStopsListening() {
        let store = makeListeningStore()
        #expect(audio.isListening)
        store.isOn = false
        store.update(isNeeded: true)
        #expect(!audio.isListening)
        #expect(store.notes(at: 0) == nil)
    }

    @Test func turningItOffAndOnBetweenTwoUpdatesDoesNotKeepItOpen() {
        let store = makeListeningStore()
        store.isOn = false
        store.isOn = true
        audio.otherApps.arePlaying = false
        store.update(at: 10)
        store.update(at: 10 + ListeningStore.patience)
        #expect(!audio.isListening)
    }

    /// Core Audio can fail for a moment, for example without an output device.
    @Test func aFailureShowsUntilSomethingIsHeard() {
        let store = makeListeningStore()
        audio.fail()
        #expect(store.hasFailed)
        #expect(store.isOn)
        #expect(makeStore().isOn)
        audio.play([5], at: 2)
        #expect(!store.hasFailed)
    }

    @Test func turningItOffAndOnTriesAgainAfterAFailure() {
        let store = makeListeningStore()
        audio.fail()
        store.isOn = false
        #expect(!store.hasFailed)
        store.update(isNeeded: true)
        store.isOn = true
        store.update(isNeeded: true)
        #expect(audio.starts == 2)
    }

    /// The tap would hear the music box as well, and let the Mac sleep during a carol.
    @Test func macOSIsAskedDuringACarolAndThenTheMusicBoxIsLeftAlone() {
        let store = makeStore()
        var isMusicBoxPlaying = true
        store.isMusicBoxPlaying = { isMusicBoxPlaying }
        store.isOn = true
        store.update(isNeeded: false)
        #expect(audio.isListening)
        store.update(isNeeded: false)
        #expect(!audio.isListening)
        isMusicBoxPlaying = false
        store.update(isNeeded: false)
        #expect(audio.isListening)
        audio.play([5], at: 1)
        #expect(makeStore().isOn)
    }

    /// The tap runs during a carol until the next update stops it, also when the carol starts after the switch.
    @Test func theMusicBoxDoesNotProveThePermission() {
        for startsFirst in [true, false] {
            let store = makeStore()
            var isMusicBoxPlaying = startsFirst
            store.isMusicBoxPlaying = { isMusicBoxPlaying }
            store.isOn = true
            store.update(isNeeded: true)
            isMusicBoxPlaying = true
            audio.play([5], at: 0)
            #expect(!makeStore().isOn)
            #expect(store.notes(at: 0) == nil)
            isMusicBoxPlaying = false
            store.update(isNeeded: true)
            audio.play([5], at: 1)
            #expect(makeStore().isOn)
            store.isOn = false
            store.update(isNeeded: true)
        }
    }

    @Test func turningItOnAgainAsksAgainDuringACarol() {
        let store = makeStore()
        store.isMusicBoxPlaying = { true }
        for _ in 0..<2 {
            store.isOn = true
            store.update(isNeeded: false)
            store.update(isNeeded: false)
            store.isOn = false
            store.update(isNeeded: false)
        }
        #expect(audio.starts == 2)
    }

    /// macOS shows an indicator while the tap runs.
    @Test func itListensOnlyWhileAnotherAppPlays() {
        _ = makeListeningStore()
        audio.stop()
        audio.otherApps.arePlaying = false
        let store = makeStore()
        store.update(at: 0)
        #expect(!audio.isListening)
        audio.otherApps.arePlaying = true
        store.update(at: ListeningStore.checkInterval)
        #expect(audio.isListening)
    }

    /// The indicator would flicker between two songs.
    @Test func aShortPauseDoesNotStopIt() {
        let store = makeListeningStore()
        audio.otherApps.arePlaying = false
        store.update(at: 10)
        #expect(audio.isListening)
        store.update(at: 10 + ListeningStore.patience - 0.1)
        #expect(audio.isListening)
        audio.otherApps.arePlaying = true
        store.update(at: 10 + ListeningStore.patience + 1)
        audio.otherApps.arePlaying = false
        store.update(at: 20)
        #expect(audio.isListening)
        store.update(at: 20 + ListeningStore.patience)
        #expect(!audio.isListening)
    }

    /// Reports come after the update that asked for them. Between slow updates, a pause must not look longer than it is.
    @Test func aShortPauseBetweenSlowUpdatesDoesNotStopIt() {
        let store = makeListeningStore()
        audio.otherApps.arePlaying = false
        store.update(at: 10)
        audio.otherApps.arePlaying = true
        audio.delaysReports = true
        store.update(at: 10 + Season.awayBeat)
        #expect(audio.isListening)
        audio.report()
        #expect(audio.isListening)
        #expect(audio.starts == 1)
    }

    @Test func aCallStopsItAtOnce() {
        let store = makeListeningStore()
        audio.otherApps.useMicrophone = true
        store.update(at: 1)
        #expect(!audio.isListening)
        audio.otherApps.useMicrophone = false
        store.update(at: 2)
        #expect(audio.isListening)
    }

    /// macOS itself may tap the sound for hours, and the lights would never sing along.
    @Test func onlyARecordingFromAnInputDeviceUsesTheMicrophone() {
        #expect(!OtherApps.usesMicrophone(isRecording: true, inputDevices: 0))
        #expect(OtherApps.usesMicrophone(isRecording: true, inputDevices: 1))
        #expect(OtherApps.usesMicrophone(isRecording: true, inputDevices: nil))
        #expect(!OtherApps.usesMicrophone(isRecording: false, inputDevices: 1))
    }

    /// The tap hears the apps before macOS mutes them, and the lights would dance to silence.
    @Test func mutingTheMacStopsItAtOnce() {
        let store = makeListeningStore()
        audio.otherApps.isMacMuted = true
        store.update(at: 1)
        #expect(!audio.isListening)
        audio.otherApps.isMacMuted = false
        store.update(at: 2)
        #expect(audio.isListening)
    }

    /// Otherwise nothing would happen when the user turns the switch on.
    @Test(arguments: [
        OtherApps(arePlaying: false, useMicrophone: false, isMacMuted: false),
        OtherApps(arePlaying: true, useMicrophone: true, isMacMuted: false),
    ])
    func macOSIsAskedAtOnceAndThenTheTapWaitsForMusic(otherApps: OtherApps) {
        audio.otherApps = otherApps
        audio.delaysReports = true
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: false, at: 0)
        #expect(audio.isListening)
        audio.report()
        #expect(!audio.isListening)
        audio.delaysReports = false
        audio.otherApps = OtherApps(arePlaying: true, useMicrophone: false, isMacMuted: false)
        store.update(isNeeded: false, at: ListeningStore.checkInterval)
        #expect(audio.isListening)
        audio.play([0], at: 0)
        #expect(makeStore().isOn)
    }

    /// The tap closes in silence while the question is still on the screen.
    @Test func theAnswerCountsAlsoAfterTheTapClosed() {
        audio.otherApps.arePlaying = false
        let store = makeStore()
        var answers = 0
        store.onAnswer = { answers += 1 }
        store.isOn = true
        store.update(at: 0)
        store.update(at: ListeningStore.checkInterval)
        #expect(!audio.isListening)
        #expect(answers == 0)
        audio.answer()
        #expect(answers == 1)
    }

    /// The window would come to the front whenever another app starts to play.
    @Test func startingAgainForMusicIsNoAnswer() {
        let store = makeListeningStore()
        store.onAnswer = { Issue.record("Nobody was asked") }
        store.update(isNeeded: false, at: 1)
        store.update(at: 2)
        #expect(audio.starts == 2)
        audio.answer()
    }

    @Test func theOtherAppsAreCheckedOnlyNowAndThen() {
        let store = makeStore()
        store.update(at: 0)
        #expect(audio.checks == 0)
        store.isOn = true
        store.update(at: 0)
        store.update(at: ListeningStore.checkInterval - 0.1)
        #expect(audio.checks == 1)
        store.update(at: ListeningStore.checkInterval)
        #expect(audio.checks == 2)
        audio.play([0], at: 0)
        store.update(isNeeded: false, at: 10)
        #expect(audio.checks == 2)
        // The lights don't wait when they are back.
        store.update(at: 10)
        #expect(audio.checks == 3)
    }

    /// macOS may take minutes to report, while the user thinks about the permission.
    @Test func onlyOneCheckWaits() {
        let store = makeStore()
        audio.delaysReports = true
        store.isOn = true
        store.update(at: 0)
        store.update(at: 10)
        #expect(audio.checks == 1)
        audio.report()
        store.update(at: 10)
        #expect(audio.checks == 2)
    }

    @Test func aReportThatComesTooLateCountsForNothing() {
        let store = makeListeningStore()
        audio.delaysReports = true
        store.update(at: 1)
        store.update(isNeeded: false, at: 2)
        audio.report()
        #expect(!audio.isListening)
        store.update(at: 1000)
        #expect(!audio.isListening)
        audio.report()
        #expect(audio.isListening)
    }

    @Test func musicFromBeforeTheLightsWereOffCountsForNothing() {
        let store = makeListeningStore()
        store.update(isNeeded: false, at: 1)
        audio.delaysReports = true
        store.update(at: 1000)
        #expect(!audio.isListening)
    }

    /// The music box may start and stop between two updates, while a report is on its way.
    @Test func musicFromBeforeACarolCountsForNothing() {
        let store = makeListeningStore()
        var isMusicBoxPlaying = false
        store.isMusicBoxPlaying = { isMusicBoxPlaying }
        audio.delaysReports = true
        store.update(at: 1)
        isMusicBoxPlaying = true
        audio.report()
        #expect(!audio.isListening)
        isMusicBoxPlaying = false
        store.update(at: 2)
        #expect(!audio.isListening)
        audio.report()
        #expect(audio.isListening)
    }

    @Test func aClockThatWasSetBackDoesNotStopTheChecks() {
        let store = makeListeningStore()
        audio.otherApps.arePlaying = false
        store.update(at: -1000)
        store.update(at: -2000)
        #expect(!audio.isListening)
        // The clock reaches the time when the music stopped once more.
        store.update(at: -1000)
        #expect(!audio.isListening)
    }

    @Test func aToneGlowsAndIsForgotten() throws {
        let store = makeListeningStore()
        audio.play([9], at: 2)
        audio.play([4], at: 4)
        let notes = try #require(store.notes(at: 4)).sorted { $0.pitch < $1.pitch }
        #expect(notes.map(\.pitch) == [4, 9])
        #expect(notes.map(\.age) == [0, 2])
        #expect(store.notes(at: 2 + ToneLights.fade)?.map(\.pitch).contains(9) == true)
        #expect(store.notes(at: 2 + ToneLights.fade + 0.1)?.map(\.pitch) == [4])
    }

    /// The lights twinkle again when the notes are nil.
    @Test func theMusicIsOverAfterAWhileWithoutTones() {
        let store = makeStore()
        #expect(store.notes(at: 0) == nil)
        store.isOn = true
        store.update(isNeeded: true)
        audio.play([9], at: 10)
        #expect(store.notes(at: 10 + ListeningStore.patience - 0.1) != nil)
        #expect(store.notes(at: 10 + ListeningStore.patience) == nil)
    }

    @Test func aToneThatRepeatsTooFastDoesNotFlash() {
        let store = makeListeningStore()
        audio.play([5], at: 1)
        audio.play([5], at: 1 + ToneLights.shortestRepeat - 0.1)
        #expect(store.notes(at: 1.5)?.first { $0.pitch == 5 }?.age == 0.5)
    }

    @Test func aToneThatRepeatsSlowlyEnoughFlashesEachTime() {
        let store = makeListeningStore()
        for time in [1, 1 + ToneLights.shortestRepeat] {
            audio.play([5], at: time)
            #expect(store.notes(at: time)?.first { $0.pitch == 5 }?.age == 0)
        }
    }
}
